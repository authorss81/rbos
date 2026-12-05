#ifndef RBOS_USERLAND_ELF_H
#define RBOS_USERLAND_ELF_H

#include <stdint.h>

#define ELF64_MAX_LOAD_SEGMENTS 16
#define ELF64_MAX_IMAGE_PAGES 1024

struct elf64_segment {
    uint64_t offset;
    uint64_t vaddr;
    uint64_t filesz;
    uint64_t memsz;
    uint64_t align;
    uint32_t flags;
};

struct elf64_image {
    uint64_t entry;
    uint64_t base;
    uint64_t end;
    uint64_t size;
    uint16_t type;
    uint16_t machine;
    uint16_t segments;
    struct elf64_segment loads[ELF64_MAX_LOAD_SEGMENTS];
};

struct elf64_process {
    uint64_t entry;
    uint64_t base;
    uint64_t size;
    uint32_t pages;
};

int elf64_parse(const void *image, uint32_t length, struct elf64_image *out);
int elf64_load_process(const void *image, uint32_t length,
                       const struct elf64_image *parsed,
                       struct elf64_process *out);
int elf64_unload_process(struct elf64_process *process);

#endif
