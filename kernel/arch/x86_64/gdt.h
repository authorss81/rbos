#ifndef RBOS_X86_64_GDT_H
#define RBOS_X86_64_GDT_H

#include <stdint.h>

#define GDT_NULL_SELECTOR 0x00
#define GDT_KERNEL_CODE_SELECTOR 0x08
#define GDT_KERNEL_DATA_SELECTOR 0x10
#define GDT_USER_DATA_SELECTOR 0x18
#define GDT_USER_CODE_SELECTOR 0x20
#define GDT_TSS_SELECTOR 0x28

#define GDT_RING3_SELECTOR(selector) ((uint16_t)((selector) | 0x03))

struct gdt_entry {
    uint16_t limit_low;
    uint16_t base_low;
    uint8_t base_middle;
    uint8_t access;
    uint8_t granularity;
    uint8_t base_high;
} __attribute__((packed));

struct gdt_pointer {
    uint16_t limit;
    uint64_t base;
} __attribute__((packed));

void gdt_init(void);
void gdt_ap_load(void);
int gdt_selftest(void);
int gdt_ring3_demand_test(uint64_t data_virt);

#endif
