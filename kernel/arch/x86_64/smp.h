#ifndef RBOS_X86_64_SMP_H
#define RBOS_X86_64_SMP_H

#include <stdint.h>

#define SMP_MAX_CPUS 16
#define SMP_IPI_VECTOR 0x50
#define SMP_SPURIOUS_VECTOR 0xFF
#define SMP_AP_STACK_BYTES 16384

struct smp_cpu {
    uint32_t index;
    uint32_t apic_id;
    uint32_t actual_apic_id;
    uint32_t enabled;
    uint32_t bsp;
    uint32_t online;
    uint32_t failed;
    uint32_t apic_version;
    volatile uint64_t ipi_count;
};

int smp_init(void);
uint32_t smp_cpu_count(void);
uint32_t smp_online_cpus(void);
const struct smp_cpu *smp_get_cpu(uint32_t index);
void smp_handle_ipi(void);
void smp_ap_entry(uint64_t index);

#endif
