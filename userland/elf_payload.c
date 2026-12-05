#include <stdint.h>

#define COM1_DATA 0x3F8
#define ELF_PAYLOAD_MAGIC 0x52424F53u
#define ELF_DATA_MAGIC 0x1122334455667788ULL
#define ELF_BSS_MAGIC 0xA5A5A5A5A5A5A5A5ULL

volatile uint64_t elf_payload_data = ELF_DATA_MAGIC;
volatile uint64_t elf_payload_bss;

static inline void outb(uint16_t port, uint8_t value)
{
    __asm__ volatile("outb %0, %1" : : "a"(value), "Nd"(port));
}

static void write_text(const char *text)
{
    while (*text != '\0') {
        outb(COM1_DATA, (uint8_t)*text);
        ++text;
    }
}

int _start(void)
{
    write_text("RBOS_L4_ELF_PAYLOAD_OK\n");

    if (elf_payload_data != ELF_DATA_MAGIC) {
        return -1;
    }
    if (elf_payload_bss != 0) {
        return -2;
    }

    elf_payload_bss = ELF_BSS_MAGIC;
    if (elf_payload_bss != ELF_BSS_MAGIC) {
        return -3;
    }

    return (int)ELF_PAYLOAD_MAGIC;
}
