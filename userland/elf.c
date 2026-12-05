#include "elf.h"

#include "memutil.h"
#include "pmm.h"
#include "vmm.h"

#define ELF_MAGIC_0 0x7Fu
#define ELF_MAGIC_1 'E'
#define ELF_MAGIC_2 'L'
#define ELF_MAGIC_3 'F'

#define ELFCLASS64 2u
#define ELFDATA2LSB 1u
#define EV_CURRENT 1u
#define ET_EXEC 2u
#define EM_X86_64 62u
#define PT_LOAD 1u

#define ELF64_MAX_PROGRAM_HEADERS 32u

struct elf64_ehdr {
    uint8_t e_ident[16];
    uint16_t e_type;
    uint16_t e_machine;
    uint32_t e_version;
    uint64_t e_entry;
    uint64_t e_phoff;
    uint64_t e_shoff;
    uint32_t e_flags;
    uint16_t e_ehsize;
    uint16_t e_phentsize;
    uint16_t e_phnum;
    uint16_t e_shentsize;
    uint16_t e_shnum;
    uint16_t e_shstrndx;
} __attribute__((packed));

struct elf64_phdr {
    uint32_t p_type;
    uint32_t p_flags;
    uint64_t p_offset;
    uint64_t p_vaddr;
    uint64_t p_paddr;
    uint64_t p_filesz;
    uint64_t p_memsz;
    uint64_t p_align;
} __attribute__((packed));

static uint64_t align_down_page(uint64_t value)
{
    return value & ~(uint64_t)(VMM_PAGE_SIZE - 1u);
}

static uint64_t align_up_page(uint64_t value)
{
    return (value + VMM_PAGE_SIZE - 1u) & ~(uint64_t)(VMM_PAGE_SIZE - 1u);
}

static int range_ok(uint64_t offset, uint64_t length, uint32_t image_length)
{
    if (offset > image_length) {
        return 0;
    }
    if (length > (uint64_t)image_length - offset) {
        return 0;
    }
    return 1;
}

int elf64_parse(const void *image, uint32_t length, struct elf64_image *out)
{
    const uint8_t *bytes = (const uint8_t *)image;
    const struct elf64_ehdr *header;
    uint64_t base = ~0ULL;
    uint64_t end = 0;
    uint16_t loads = 0;

    if (image == 0 || out == 0) {
        return -1;
    }

    memset(out, 0, sizeof(*out));

    if (length < sizeof(struct elf64_ehdr)) {
        return -2;
    }

    if (bytes[0] != ELF_MAGIC_0 || bytes[1] != ELF_MAGIC_1 ||
        bytes[2] != ELF_MAGIC_2 || bytes[3] != ELF_MAGIC_3) {
        return -3;
    }
    if (bytes[4] != ELFCLASS64 || bytes[5] != ELFDATA2LSB ||
        bytes[6] != EV_CURRENT) {
        return -4;
    }

    header = (const struct elf64_ehdr *)image;
    if (header->e_type != ET_EXEC || header->e_machine != EM_X86_64 ||
        header->e_version != EV_CURRENT) {
        return -5;
    }
    if (header->e_ehsize != sizeof(struct elf64_ehdr)) {
        return -6;
    }
    if (header->e_phentsize != sizeof(struct elf64_phdr)) {
        return -7;
    }
    if (header->e_phnum == 0 || header->e_phnum > ELF64_MAX_PROGRAM_HEADERS) {
        return -8;
    }
    if (!range_ok(header->e_phoff,
                  (uint64_t)header->e_phnum * sizeof(struct elf64_phdr),
                  length)) {
        return -9;
    }

    for (uint16_t index = 0; index < header->e_phnum; ++index) {
        const struct elf64_phdr *phdr =
            (const struct elf64_phdr *)(bytes + header->e_phoff +
                                        (uint64_t)index *
                                            sizeof(struct elf64_phdr));
        struct elf64_segment *segment;
        uint64_t segment_start;
        uint64_t segment_end;

        if (phdr->p_type != PT_LOAD) {
            continue;
        }
        if (loads >= ELF64_MAX_LOAD_SEGMENTS) {
            return -10;
        }
        if (phdr->p_filesz > phdr->p_memsz) {
            return -11;
        }
        if (!range_ok(phdr->p_offset, phdr->p_filesz, length)) {
            return -12;
        }
        if (phdr->p_memsz == 0) {
            continue;
        }
        if (phdr->p_vaddr > ~0ULL - phdr->p_memsz) {
            return -13;
        }
        if (phdr->p_align > 1 &&
            (phdr->p_align & (phdr->p_align - 1u)) != 0) {
            return -14;
        }
        if (phdr->p_align > 1 &&
            ((phdr->p_vaddr - phdr->p_offset) & (phdr->p_align - 1u)) != 0) {
            return -15;
        }

        segment = &out->loads[loads];
        segment->offset = phdr->p_offset;
        segment->vaddr = phdr->p_vaddr;
        segment->filesz = phdr->p_filesz;
        segment->memsz = phdr->p_memsz;
        segment->align = phdr->p_align;
        segment->flags = phdr->p_flags;

        segment_start = align_down_page(phdr->p_vaddr);
        segment_end = align_up_page(phdr->p_vaddr + phdr->p_memsz);

        if (segment_start < base) {
            base = segment_start;
        }
        if (segment_end > end) {
            end = segment_end;
        }
        ++loads;
    }

    if (loads == 0) {
        return -16;
    }
    if (end <= base) {
        return -17;
    }
    if ((end - base) / VMM_PAGE_SIZE > ELF64_MAX_IMAGE_PAGES) {
        return -18;
    }
    if (header->e_entry < base || header->e_entry >= end) {
        return -19;
    }

    out->entry = header->e_entry;
    out->base = base;
    out->end = end;
    out->size = end - base;
    out->type = header->e_type;
    out->machine = header->e_machine;
    out->segments = loads;

    return 0;
}

static void release_mapped_pages(struct elf64_process *process)
{
    for (uint32_t index = 0; index < process->pages; ++index) {
        uint64_t virt = process->base + (uint64_t)index * VMM_PAGE_SIZE;
        uint64_t phys = 0;

        if (vmm_translate(virt, &phys) != 0) {
            (void)pmm_free_frame(phys & ~(VMM_PAGE_SIZE - 1u));
        }
        (void)vmm_unmap_page(virt);
    }

    process->pages = 0;
}

int elf64_load_process(const void *image, uint32_t length,
                       const struct elf64_image *parsed,
                       struct elf64_process *out)
{
    const uint8_t *bytes = (const uint8_t *)image;
    uint32_t pages;

    if (image == 0 || parsed == 0 || out == 0) {
        return -1;
    }
    if (parsed->size == 0 || (parsed->size % VMM_PAGE_SIZE) != 0) {
        return -2;
    }

    memset(out, 0, sizeof(*out));
    out->entry = parsed->entry;
    out->base = parsed->base;
    out->size = parsed->size;

    pages = (uint32_t)(parsed->size / VMM_PAGE_SIZE);
    if (pages == 0 || pages > ELF64_MAX_IMAGE_PAGES) {
        return -3;
    }

    for (uint32_t index = 0; index < pages; ++index) {
        uint64_t virt = parsed->base + (uint64_t)index * VMM_PAGE_SIZE;
        uint64_t phys = pmm_alloc_frame();

        if (phys == 0) {
            release_mapped_pages(out);
            return -4;
        }

        memset((void *)(uintptr_t)phys, 0, VMM_PAGE_SIZE);
        if (vmm_map_page(virt, phys, VMM_FLAG_WRITABLE | VMM_FLAG_USER) != 0) {
            (void)pmm_free_frame(phys);
            release_mapped_pages(out);
            return -5;
        }
        out->pages = index + 1u;
    }

    for (uint16_t index = 0; index < parsed->segments; ++index) {
        const struct elf64_segment *segment = &parsed->loads[index];

        if (segment->filesz == 0) {
            continue;
        }
        if (!range_ok(segment->offset, segment->filesz, length)) {
            release_mapped_pages(out);
            return -6;
        }
        memcpy((void *)(uintptr_t)segment->vaddr,
               bytes + segment->offset, (size_t)segment->filesz);
    }

    return 0;
}

int elf64_unload_process(struct elf64_process *process)
{
    if (process == 0) {
        return -1;
    }
    if (process->pages > ELF64_MAX_IMAGE_PAGES) {
        return -2;
    }

    release_mapped_pages(process);
    memset(process, 0, sizeof(*process));
    return 0;
}
