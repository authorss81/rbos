#include <stdint.h>

#include "drivers_selftest.h"
#include "gdt.h"
#include "idt.h"
#include "io.h"
#include "mem.h"
#include "mem_selftest.h"
#include "sched_selftest.h"
#include "serial.h"

extern void boot_halt(void);

#define MULTIBOOT2_BOOT_MAGIC 0x36D76289u

void kernel_poweroff(void)
{
    /* QEMU's default ACPI PM1a control port (i440fx and q35). */
    outw(0x604, 0x2000);
    /* Older QEMU/SeaBIOS fallbacks. */
    outw(0xB004, 0x2000);
    outw(0x4004, 0x2000);

    for (;;) {
        __asm__ volatile("cli; hlt");
    }
}

void kernel_main(uint32_t magic, uint32_t multiboot_info)
{
    serial_init();

    serial_puts("RBOS_L1_SERIAL_OK\n");
    serial_puts("RBOS_L1_MULTIBOOT_MAGIC=");
    serial_write_hex(magic);
    serial_puts(" INFO=");
    serial_write_hex(multiboot_info);
    serial_puts("\n");

    gdt_init();
    serial_puts("RBOS_L1_GDT_OK\n");

    idt_init();
    serial_puts("RBOS_L1_IDT_INIT_OK\n");

    /* Deliberate software breakpoint proves the IDT is live. */
    __asm__ volatile("int $3" : : : "memory");
    serial_puts("RBOS_L1_IDT_RETURN_OK\n");

    serial_puts("RBOS_L1_BOOT_OK\n");

    if (magic != MULTIBOOT2_BOOT_MAGIC) {
        serial_puts("RBOS_L1_WARN_BAD_MAGIC\n");
        serial_flush();
        kernel_poweroff();
        boot_halt();
    }

    if (mem_init(magic, (uintptr_t)multiboot_info) != 0) {
        serial_puts("RBOS_L2_INIT_FAIL\n");
        serial_flush();
        kernel_poweroff();
        boot_halt();
    }

    if (mem_selftest() != 0) {
        serial_puts("RBOS_L2_SELFTEST_FAIL\n");
        serial_flush();
        kernel_poweroff();
        boot_halt();
    }

    serial_puts("RBOS_L2_BOOT_OK\n");
    serial_flush();

    drivers_selftest();

    sched_demo_start();

    kernel_poweroff();
    boot_halt();
}
