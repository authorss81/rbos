#include "smp.h"
#include "acpi.h"
#include "gdt.h"
#include "idt.h"
#include "io.h"
#include "memutil.h"
#include "serial.h"
#include "vmm.h"

#define MADT_SIGNATURE "APIC"
#define MADT_HEADER_LENGTH 44u
#define MADT_ENTRY_LAPIC 0u
#define MADT_ENTRY_IOAPIC 1u
#define MADT_ENTRY_LAPIC_OVERRIDE 5u
#define MADT_ENTRY_X2APIC 9u
#define MADT_ENTRY_ENABLED 0x1u

#define MSR_IA32_APIC_BASE 0x1BULL
#define APIC_BASE_ENABLE (1ULL << 11)
#define APIC_BASE_ADDR_MASK 0x000FFFFFFFFFF000ULL
#define APIC_DEFAULT_BASE 0xFEE00000ULL

#define APIC_REG_ID 0x20u
#define APIC_REG_VERSION 0x30u
#define APIC_REG_TPR 0x80u
#define APIC_REG_EOI 0xB0u
#define APIC_REG_SVR 0xF0u
#define APIC_REG_ICR_LOW 0x300u
#define APIC_REG_ICR_HIGH 0x310u
#define APIC_SVR_ENABLE 0x100u
#define APIC_DELIVERY_STATUS (1u << 12)
#define APIC_ICR_INIT 0x00004500u
#define APIC_ICR_SIPI 0x00004600u
#define APIC_ICR_FIXED 0x00004000u

#define SMP_TRAMP_BASE 0x8000ULL
#define SMP_TRAMP_DATA 0x7000ULL
#define SMP_TRAMP_VECTOR 0x08u
#define SMP_TRAMP_MAX_BYTES (0x9F000ULL - SMP_TRAMP_BASE)

#define PIT_BASE_HZ 1193182ULL
#define PIT_CHANNEL2 0x42
#define PIT_COMMAND 0x43
#define PIT_SPEAKER_PORT 0x61

extern uint8_t smp_trampoline_start[];
extern uint8_t smp_trampoline_end[];

static struct smp_cpu cpus[SMP_MAX_CPUS];
static volatile uint32_t ap_started[SMP_MAX_CPUS];
static uint8_t ap_stacks[SMP_MAX_CPUS][SMP_AP_STACK_BYTES]
    __attribute__((aligned(16)));
static uint32_t cpu_count;
static uint64_t lapic_base = APIC_DEFAULT_BASE;
static uint32_t bsp_apic_id;
static volatile uint32_t online_count;
static int smp_ready;

static __attribute__((noinline)) uint8_t read_u8(uint64_t address)
{
    return *(const volatile uint8_t *)(uintptr_t)address;
}

static __attribute__((noinline)) uint32_t read_u32(uint64_t address)
{
    return *(const volatile uint32_t *)(uintptr_t)address;
}

static __attribute__((noinline)) uint64_t read_u64(uint64_t address)
{
    uint64_t low = read_u32(address);
    uint64_t high = read_u32(address + 4u);

    return low | (high << 32);
}

static inline uint64_t rdmsr(uint32_t msr)
{
    uint32_t low;
    uint32_t high;

    __asm__ volatile("rdmsr" : "=a"(low), "=d"(high) : "c"(msr) : "memory");
    return ((uint64_t)high << 32) | low;
}

static inline void wrmsr(uint32_t msr, uint64_t value)
{
    uint32_t low = (uint32_t)(value & 0xFFFFFFFFULL);
    uint32_t high = (uint32_t)(value >> 32);

    __asm__ volatile("wrmsr" : : "a"(low), "d"(high), "c"(msr) : "memory");
}

static uint32_t lapic_read(uint64_t base, uint32_t offset)
{
    return *(volatile uint32_t *)(uintptr_t)(base + offset);
}

static void lapic_write(uint64_t base, uint32_t offset, uint32_t value)
{
    *(volatile uint32_t *)(uintptr_t)(base + offset) = value;
}

static void smp_delay_us(uint32_t microseconds)
{
    uint64_t ticks;
    uint8_t value;

    if (microseconds == 0) {
        return;
    }
    if (microseconds > 50000u) {
        microseconds = 50000u;
    }

    ticks = (PIT_BASE_HZ * (uint64_t)microseconds) / 1000000ULL;
    if (ticks == 0) {
        ticks = 1;
    }
    if (ticks > 0xFFFF) {
        ticks = 0xFFFF;
    }

    value = inb(PIT_SPEAKER_PORT);
    outb(PIT_SPEAKER_PORT, (uint8_t)(value & ~0x03u));

    outb(PIT_COMMAND, 0xB0);
    outb(PIT_CHANNEL2, (uint8_t)(ticks & 0xFF));
    outb(PIT_CHANNEL2, (uint8_t)((ticks >> 8) & 0xFF));

    value = inb(PIT_SPEAKER_PORT);
    outb(PIT_SPEAKER_PORT, (uint8_t)((value & ~0x02u) | 0x01u));

    for (uint32_t spin = 0; spin < 10000000u; ++spin) {
        if ((inb(PIT_SPEAKER_PORT) & 0x20u) != 0) {
            break;
        }
        __asm__ volatile("pause" : : : "memory");
    }

    value = inb(PIT_SPEAKER_PORT);
    outb(PIT_SPEAKER_PORT, (uint8_t)(value & ~0x01u));
}

static int apic_base_enable(uint64_t *base_out)
{
    uint64_t value = rdmsr((uint32_t)MSR_IA32_APIC_BASE);
    uint64_t base;

    if ((value & APIC_BASE_ENABLE) == 0) {
        wrmsr((uint32_t)MSR_IA32_APIC_BASE, value | APIC_BASE_ENABLE);
        value = rdmsr((uint32_t)MSR_IA32_APIC_BASE);
    }
    if ((value & APIC_BASE_ENABLE) == 0) {
        return -1;
    }

    base = value & APIC_BASE_ADDR_MASK;
    if (base == 0) {
        base = APIC_DEFAULT_BASE;
    }
    if (base == 0xFFFFFFFFULL) {
        return -1;
    }

    *base_out = base;
    return 0;
}

static uint32_t lapic_current_id(uint64_t base)
{
    return lapic_read(base, APIC_REG_ID) >> 24;
}

static int lapic_init_current(uint64_t *base_out, uint32_t *id_out,
                              uint32_t *version_out)
{
    uint64_t base;
    uint32_t id;
    uint32_t version;

    if (apic_base_enable(&base) != 0) {
        return -1;
    }

    lapic_write(base, APIC_REG_TPR, 0);
    lapic_write(base, APIC_REG_SVR, APIC_SVR_ENABLE | 0xFFu);

    id = lapic_current_id(base);
    version = lapic_read(base, APIC_REG_VERSION) & 0xFFu;
    if (version == 0 || version == 0xFFu) {
        return -1;
    }

    *base_out = base;
    *id_out = id;
    *version_out = version;
    return 0;
}

static int send_ipi(uint64_t base, uint32_t destination, uint32_t command)
{
    lapic_write(base, APIC_REG_ICR_HIGH, (destination & 0xFFu) << 24);
    lapic_write(base, APIC_REG_ICR_LOW, command);

    for (uint32_t spin = 0; spin < 1000u; ++spin) {
        if ((lapic_read(base, APIC_REG_ICR_LOW) & APIC_DELIVERY_STATUS) == 0) {
            return 0;
        }
        smp_delay_us(10);
    }

    return -1;
}

static int prepare_trampoline(uint32_t index)
{
    volatile uint64_t *data = (volatile uint64_t *)(uintptr_t)SMP_TRAMP_DATA;
    uint64_t size = (uint64_t)(uintptr_t)(smp_trampoline_end -
                                          smp_trampoline_start);
    uint64_t stack_top;

    if (index >= SMP_MAX_CPUS || size > SMP_TRAMP_MAX_BYTES) {
        return -1;
    }

    memcpy((void *)(uintptr_t)SMP_TRAMP_BASE, smp_trampoline_start, size);

    stack_top = (uint64_t)(uintptr_t)ap_stacks[index] +
                sizeof(ap_stacks[index]);

    data[0] = vmm_kernel_pml4_phys();
    data[1] = stack_top;
    data[2] = (uint64_t)index;
    data[3] = (uint64_t)(uintptr_t)smp_ap_entry;

    return 0;
}

static int start_ap(uint32_t index)
{
    struct smp_cpu *cpu = &cpus[index];

    if (prepare_trampoline(index) != 0) {
        return -1;
    }

    if (send_ipi(lapic_base, cpu->apic_id, APIC_ICR_INIT) != 0) {
        return -1;
    }
    smp_delay_us(10000u);

    if (send_ipi(lapic_base, cpu->apic_id,
                 APIC_ICR_SIPI | SMP_TRAMP_VECTOR) != 0) {
        return -1;
    }
    smp_delay_us(200u);

    for (uint32_t spin = 0; spin < 200u; ++spin) {
        if (__atomic_load_n(&cpu->online, __ATOMIC_ACQUIRE) != 0) {
            return 0;
        }
        smp_delay_us(500u);
    }

    if (send_ipi(lapic_base, cpu->apic_id,
                 APIC_ICR_SIPI | SMP_TRAMP_VECTOR) != 0) {
        return -1;
    }
    smp_delay_us(200u);

    for (uint32_t spin = 0; spin < 200u; ++spin) {
        if (__atomic_load_n(&cpu->online, __ATOMIC_ACQUIRE) != 0) {
            return 0;
        }
        smp_delay_us(500u);
    }

    return -1;
}

static void smp_add_cpu(uint32_t apic_id)
{
    struct smp_cpu *cpu;

    if (cpu_count >= SMP_MAX_CPUS) {
        return;
    }

    cpu = &cpus[cpu_count];
    memset(cpu, 0, sizeof(*cpu));
    cpu->index = cpu_count;
    cpu->apic_id = apic_id;
    cpu->enabled = 1;
    cpu_count++;
}

int smp_init(void)
{
    uint64_t madt;
    uint64_t ioapic_address = 0;
    uint32_t ioapic_id = 0;
    uint32_t ioapic_count = 0;
    uint32_t entry_count = 0;
    uint32_t table_length;
    uint32_t offset;
    uint32_t bsp_online = 0;
    uint32_t version = 0;

    smp_ready = 0;
    cpu_count = 0;
    online_count = 0;

    for (uint32_t index = 0; index < SMP_MAX_CPUS; ++index) {
        ap_started[index] = 0;
    }

    if (acpi_ready() == 0) {
        (void)acpi_init();
    }

    madt = acpi_find_table(MADT_SIGNATURE);
    if (madt == 0) {
        serial_puts("RBOS_L1_SMP_ABSENT no_madt\n");
        return 1;
    }

    table_length = read_u32(madt + 4u);
    if (table_length < MADT_HEADER_LENGTH) {
        serial_puts("RBOS_L1_SMP_FAIL madt_length\n");
        return -1;
    }

    if (read_u32(madt + 36u) != 0) {
        lapic_base = read_u32(madt + 36u);
    }

    offset = MADT_HEADER_LENGTH;
    while (offset + 2u <= table_length) {
        uint8_t type = read_u8(madt + offset);
        uint8_t length = read_u8(madt + offset + 1u);

        if (length < 2u || offset + length > table_length) {
            serial_puts("RBOS_L1_SMP_FAIL madt_entry\n");
            return -1;
        }

        entry_count++;

        if (type == MADT_ENTRY_LAPIC && length >= 8u) {
            uint8_t apic_id = read_u8(madt + offset + 3u);
            uint32_t flags = read_u32(madt + offset + 4u);

            if ((flags & MADT_ENTRY_ENABLED) != 0) {
                smp_add_cpu(apic_id);
            }
        } else if (type == MADT_ENTRY_X2APIC && length >= 16u) {
            uint32_t apic_id = read_u32(madt + offset + 4u);
            uint32_t flags = read_u32(madt + offset + 8u);

            if ((flags & MADT_ENTRY_ENABLED) != 0 && apic_id < 256u) {
                smp_add_cpu(apic_id);
            }
        } else if (type == MADT_ENTRY_IOAPIC && length >= 12u) {
            ioapic_id = read_u8(madt + offset + 2u);
            ioapic_address = read_u32(madt + offset + 4u);
            ioapic_count++;
        } else if (type == MADT_ENTRY_LAPIC_OVERRIDE && length >= 12u) {
            uint64_t override = read_u64(madt + offset + 4u);

            if (override != 0) {
                lapic_base = override;
            }
        }

        offset += length;
    }

    if (cpu_count == 0) {
        serial_puts("RBOS_L1_SMP_FAIL no_cpu_entries\n");
        return -1;
    }

    if (lapic_init_current(&lapic_base, &bsp_apic_id, &version) != 0) {
        serial_puts("RBOS_L1_SMP_FAIL bsp_lapic\n");
        return -1;
    }

    for (uint32_t index = 0; index < cpu_count; ++index) {
        if (cpus[index].apic_id == bsp_apic_id) {
            cpus[index].bsp = 1;
            cpus[index].actual_apic_id = bsp_apic_id;
            cpus[index].apic_version = version;
            cpus[index].online = 1;
            bsp_online = 1;
            break;
        }
    }

    if (bsp_online == 0) {
        if (cpu_count < SMP_MAX_CPUS) {
            smp_add_cpu(bsp_apic_id);
        }
        cpus[0].bsp = 1;
        cpus[0].actual_apic_id = bsp_apic_id;
        cpus[0].apic_version = version;
        cpus[0].online = 1;
        bsp_online = 1;
    }

    online_count = 1;

    serial_puts("RBOS_L1_SMP_MADT_OK CPUS=");
    serial_write_hex(cpu_count);
    serial_puts(" ENTRIES=");
    serial_write_hex(entry_count);
    serial_puts(" IOAPIC=");
    serial_write_hex(ioapic_count);
    serial_puts(" IOAPIC_ADDR=");
    serial_write_hex(ioapic_address);
    serial_puts(" IOAPIC_ID=");
    serial_write_hex(ioapic_id);
    serial_puts(" LAPIC=");
    serial_write_hex(lapic_base);
    serial_puts("\n");

    serial_puts("RBOS_L1_SMP_BSP_APIC_OK APIC_ID=");
    serial_write_hex(bsp_apic_id);
    serial_puts(" VERSION=");
    serial_write_hex(version);
    serial_puts(" LAPIC=");
    serial_write_hex(lapic_base);
    serial_puts("\n");

    for (uint32_t index = 0; index < cpu_count; ++index) {
        serial_puts("RBOS_L1_SMP_CPU CPU=");
        serial_write_hex(index);
        serial_puts(" APIC_ID=");
        serial_write_hex(cpus[index].apic_id);
        serial_puts(" BSP=");
        serial_write_hex(cpus[index].bsp);
        serial_puts("\n");
    }

    for (uint32_t index = 0; index < cpu_count; ++index) {
        struct smp_cpu *cpu = &cpus[index];

        if (cpu->bsp != 0) {
            continue;
        }

        if (start_ap(index) != 0) {
            cpu->failed = 1;
            serial_puts("RBOS_L1_SMP_FAIL ap_start CPU=");
            serial_write_hex(index);
            serial_puts(" APIC_ID=");
            serial_write_hex(cpu->apic_id);
            serial_puts("\n");
            return -1;
        }
    }

    {
        uint32_t online = __atomic_load_n(&online_count, __ATOMIC_ACQUIRE);

        if (online != cpu_count) {
            serial_puts("RBOS_L1_SMP_FAIL ap_online CPUS=");
            serial_write_hex(cpu_count);
            serial_puts(" ONLINE=");
            serial_write_hex(online);
            serial_puts("\n");
            return -1;
        }

        serial_puts("RBOS_L1_SMP_APIC_OK CPUS=");
        serial_write_hex(cpu_count);
        serial_puts(" ONLINE=");
        serial_write_hex(online);
        serial_puts("\n");
    }

    {
        uint32_t sent = 0;
        uint64_t received = 0;
        int failed = 0;

        for (uint32_t index = 0; index < cpu_count; ++index) {
            struct smp_cpu *cpu = &cpus[index];

            if (cpu->bsp != 0) {
                continue;
            }

            if (send_ipi(lapic_base, cpu->apic_id,
                         APIC_ICR_FIXED | SMP_IPI_VECTOR) != 0) {
                failed = 1;
                break;
            }
            sent++;

            for (uint32_t spin = 0; spin < 200u; ++spin) {
                if (__atomic_load_n(&cpu->ipi_count, __ATOMIC_ACQUIRE) != 0) {
                    break;
                }
                smp_delay_us(500u);
            }

            if (__atomic_load_n(&cpu->ipi_count, __ATOMIC_ACQUIRE) == 0) {
                failed = 1;
                break;
            }
        }

        if (failed != 0) {
            serial_puts("RBOS_L1_SMP_FAIL ipi_delivery SENT=");
            serial_write_hex(sent);
            serial_puts("\n");
            return -1;
        }

        for (uint32_t index = 0; index < cpu_count; ++index) {
            received += __atomic_load_n(&cpus[index].ipi_count,
                                        __ATOMIC_ACQUIRE);
        }

        serial_puts("RBOS_L1_SMP_IPI_OK SENT=");
        serial_write_hex(sent);
        serial_puts(" RECEIVED=");
        serial_write_hex(received);
        serial_puts(" EXPECTED=");
        serial_write_hex(cpu_count - 1u);
        serial_puts("\n");
    }

    smp_ready = 1;
    serial_puts("RBOS_L1_SMP_BOOT_OK CPUS=");
    serial_write_hex(cpu_count);
    serial_puts(" ONLINE=");
    serial_write_hex(__atomic_load_n(&online_count, __ATOMIC_ACQUIRE));
    serial_puts("\n");

    return 0;
}

uint32_t smp_cpu_count(void)
{
    return cpu_count;
}

uint32_t smp_online_cpus(void)
{
    return __atomic_load_n(&online_count, __ATOMIC_ACQUIRE);
}

const struct smp_cpu *smp_get_cpu(uint32_t index)
{
    if (index >= cpu_count || smp_ready == 0) {
        return 0;
    }

    return &cpus[index];
}

void smp_handle_ipi(void)
{
    uint64_t base;
    uint32_t id;
    uint32_t version;

    if (lapic_init_current(&base, &id, &version) != 0) {
        return;
    }

    for (uint32_t index = 0; index < cpu_count; ++index) {
        if (cpus[index].apic_id == id ||
            cpus[index].actual_apic_id == id) {
            __atomic_add_fetch(&cpus[index].ipi_count, 1, __ATOMIC_SEQ_CST);
            break;
        }
    }

    lapic_write(base, APIC_REG_EOI, 0);
}

void smp_ap_entry(uint64_t index)
{
    uint32_t cpu_index = (uint32_t)index;
    uint64_t base;
    uint32_t id;
    uint32_t version;

    if (cpu_index >= SMP_MAX_CPUS ||
        __atomic_exchange_n(&ap_started[cpu_index], 1u,
                            __ATOMIC_ACQ_REL) != 0) {
        for (;;) {
            __asm__ volatile("cli; hlt");
        }
    }

    gdt_ap_load();
    idt_load();

    if (cpu_index >= cpu_count ||
        lapic_init_current(&base, &id, &version) != 0) {
        if (cpu_index < SMP_MAX_CPUS) {
            cpus[cpu_index].failed = 1;
        }
        for (;;) {
            __asm__ volatile("cli; hlt");
        }
    }

    cpus[cpu_index].actual_apic_id = id;
    cpus[cpu_index].apic_version = version;

    serial_lock();
    serial_puts("RBOS_L1_SMP_AP_ONLINE CPU=");
    serial_write_hex(cpu_index);
    serial_puts(" APIC_ID=");
    serial_write_hex(id);
    serial_puts(" VERSION=");
    serial_write_hex(version);
    serial_puts("\n");
    serial_unlock();

    __atomic_store_n(&cpus[cpu_index].online, 1u, __ATOMIC_RELEASE);
    __atomic_add_fetch(&online_count, 1u, __ATOMIC_SEQ_CST);

    __asm__ volatile("sti" : : : "memory");
    for (;;) {
        __asm__ volatile("hlt" : : : "memory");
    }
}
