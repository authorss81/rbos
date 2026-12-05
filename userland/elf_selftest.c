#include "elf_selftest.h"

#include "elf.h"
#include "memutil.h"
#include "serial.h"
#include "ulib.h"
#include "vfs.h"

#define ELF_PAYLOAD_PATH "/initrd/bin/hello.elf"
#define ELF_PAYLOAD_CAPACITY 16384u
#define ELF_PAYLOAD_MAGIC 0x52424F53u

typedef int (*elf_entry_fn)(void);

static uint8_t elf_payload_image[ELF_PAYLOAD_CAPACITY];

static int elf_fail(const char *stage)
{
    serial_puts("RBOS_L4_ELF_FAIL ");
    serial_puts(stage);
    serial_puts("\n");
    serial_flush();
    return -1;
}

static int elf_reject_probe(const uint8_t *image, uint32_t length)
{
    struct elf64_image ignored;

    return elf64_parse(image, length, &ignored) != 0;
}

int elf_selftest(void)
{
    struct elf64_image parsed;
    struct elf64_process process;
    uint8_t corrupted[64];
    uint32_t length = 0;
    uint32_t rejects = 0;
    int result;

    if (vfs_read_file(ul_vfs(), ELF_PAYLOAD_PATH, elf_payload_image,
                      sizeof(elf_payload_image), &length) != 0) {
        return elf_fail("read");
    }
    if (length == 0) {
        return elf_fail("empty");
    }

    if (elf64_parse(elf_payload_image, length, &parsed) != 0) {
        return elf_fail("parse");
    }

    serial_puts("RBOS_L4_ELF_PARSE_OK ENTRY=");
    serial_write_hex(parsed.entry);
    serial_puts(" SEGMENTS=");
    serial_write_hex((uint64_t)parsed.segments);
    serial_puts(" BASE=");
    serial_write_hex(parsed.base);
    serial_puts(" SIZE=");
    serial_write_hex(parsed.size);
    serial_puts("\n");

    if (elf_reject_probe(elf_payload_image, 8)) {
        ++rejects;
    }
    memcpy(corrupted, elf_payload_image, sizeof(corrupted));
    corrupted[0] = 0;
    if (elf_reject_probe(corrupted, sizeof(corrupted))) {
        ++rejects;
    }
    if (rejects != 2) {
        return elf_fail("reject");
    }
    serial_puts("RBOS_L4_ELF_REJECT_OK COUNT=");
    serial_write_hex((uint64_t)rejects);
    serial_puts("\n");

    if (elf64_load_process(elf_payload_image, length, &parsed, &process) != 0) {
        return elf_fail("load");
    }
    serial_puts("RBOS_L4_ELF_LOAD_OK PAGES=");
    serial_write_hex((uint64_t)process.pages);
    serial_puts("\n");

    result = ((elf_entry_fn)(uintptr_t)process.entry)();

    serial_puts("RBOS_L4_ELF_EXEC_OK RET=");
    serial_write_hex((uint64_t)(uint32_t)result);
    serial_puts("\n");

    if ((uint32_t)result != ELF_PAYLOAD_MAGIC) {
        (void)elf64_unload_process(&process);
        return elf_fail("return");
    }

    if (elf64_unload_process(&process) != 0) {
        return elf_fail("unload");
    }

    serial_puts("RBOS_L4_ELF_OK\n");
    serial_flush();
    return 0;
}
