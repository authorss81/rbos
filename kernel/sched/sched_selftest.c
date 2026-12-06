#include "sched_selftest.h"
#include "chase_lev.h"
#include "sched.h"
#include "serial.h"
#include "userland.h"

extern void kernel_poweroff(void);

#define DEMO_FIBERS 3
#define DEMO_TICKS 40

static const char *const fiber_markers[DEMO_FIBERS] = {
    "RBOS_L3_FIBER_A ",
    "RBOS_L3_FIBER_B ",
    "RBOS_L3_FIBER_C "
};

static volatile uint64_t fiber_counts[DEMO_FIBERS];
static volatile uint64_t demo_deadline;
static volatile int fault_victim_ran;

static void demo_fiber(void *arg)
{
    uint32_t index = (uint32_t)(uintptr_t)arg;
    uint64_t last_tick = ~0ULL;

    while (sched_ticks() < demo_deadline) {
        uint64_t tick = sched_ticks();

        if (tick != last_tick) {
            uint64_t flags = sched_irq_save();

            last_tick = tick;
            serial_puts(fiber_markers[index]);
            serial_write_hex(tick);
            serial_puts("\n");
            fiber_counts[index]++;
            sched_irq_restore(flags);
        }

        __asm__ volatile("pause");
    }

    for (;;) {
        sched_yield();
    }
}

static void fault_victim(void *arg)
{
    (void)arg;

    fault_victim_ran = 1;
    serial_puts("RBOS_L3_FAULT_VICTIM_START\n");
    serial_flush();
    (void)sched_user_fault(0xDEADBEEFULL, 0x6ULL);
}

static void demo_monitor(void *arg)
{
    const struct sched_stats *stats;
    uint64_t flags;
    int ok;

    (void)arg;

    while (sched_ticks() < demo_deadline) {
        __asm__ volatile("pause");
    }

    flags = sched_irq_save();
    stats = sched_get_stats();

    serial_puts("RBOS_L3_FIBER_COUNTS A=");
    serial_write_hex(fiber_counts[0]);
    serial_puts(" B=");
    serial_write_hex(fiber_counts[1]);
    serial_puts(" C=");
    serial_write_hex(fiber_counts[2]);
    serial_puts(" PREEMPTIONS=");
    serial_write_hex(stats->preemptions);
    serial_puts(" STEALS=");
    serial_write_hex(stats->steals);
    serial_puts(" SWITCHES=");
    serial_write_hex(stats->context_switches);
    serial_puts("\n");

    ok = fiber_counts[0] > 0 && fiber_counts[1] > 0 && fiber_counts[2] > 0 &&
         stats->preemptions > 0 && stats->steals > 0 &&
         stats->context_switches > 0 && fault_victim_ran != 0 &&
         stats->exits > 0;

    if (ok) {
        serial_puts("RBOS_L3_PREEMPT_OK\n");
        serial_puts("RBOS_L3_BOOT_OK\n");
    } else {
        serial_puts("RBOS_L3_FAIL\n");
    }

    serial_flush();
    sched_irq_restore(flags);

    if (ok != 0) {
        userland_boot();
    }

    kernel_poweroff();

    for (;;) {
        __asm__ volatile("cli; hlt");
    }
}

int sched_selftest(void)
{
    struct cl_deque deque;
    int first = 11;
    int second = 22;
    int third = 33;
    void *stolen;
    void *popped;
    void *last;

    if (cl_init(&deque, 4) != 0) {
        serial_puts("RBOS_L3_CHASE_LEV_FAIL init\n");
        return -1;
    }

    if (cl_push(&deque, &first) != 0 || cl_push(&deque, &second) != 0 ||
        cl_push(&deque, &third) != 0) {
        serial_puts("RBOS_L3_CHASE_LEV_FAIL push\n");
        return -1;
    }

    if (cl_size(&deque) != 3) {
        serial_puts("RBOS_L3_CHASE_LEV_FAIL size\n");
        return -1;
    }

    stolen = cl_steal(&deque);
    if (stolen != &first) {
        serial_puts("RBOS_L3_CHASE_LEV_FAIL fifo\n");
        return -1;
    }

    popped = cl_pop(&deque);
    if (popped != &third) {
        serial_puts("RBOS_L3_CHASE_LEV_FAIL lifo\n");
        return -1;
    }

    last = cl_steal(&deque);
    if (last != &second) {
        serial_puts("RBOS_L3_CHASE_LEV_FAIL tail\n");
        return -1;
    }

    if (cl_steal(&deque) != 0 || cl_empty(&deque) == 0) {
        serial_puts("RBOS_L3_CHASE_LEV_FAIL empty\n");
        return -1;
    }

    serial_puts("RBOS_L3_CHASE_LEV_OK STEALS=");
    serial_write_hex(deque.steal_success);
    serial_puts(" POPS=");
    serial_write_hex(deque.pop_ops);
    serial_puts("\n");

    return 0;
}

void sched_demo_start(void)
{
    if (sched_init() != 0) {
        serial_puts("RBOS_L3_SCHED_INIT_FAIL\n");
        serial_flush();
        kernel_poweroff();
        for (;;) {
            __asm__ volatile("cli; hlt");
        }
    }

    serial_puts("RBOS_L3_TCB_INIT_OK\n");
    serial_puts("RBOS_L3_PIT_OK\n");

    if (sched_selftest() != 0) {
        serial_flush();
        kernel_poweroff();
        for (;;) {
            __asm__ volatile("cli; hlt");
        }
    }

    demo_deadline = DEMO_TICKS;

    for (uint32_t index = 0; index < DEMO_FIBERS; ++index) {
        if (sched_spawn_on("fiber", SCHED_PRIORITY_NORMAL, 2, demo_fiber,
                           (void *)(uintptr_t)index, 0) < 0) {
            serial_puts("RBOS_L3_SPAWN_FAIL\n");
            serial_flush();
            kernel_poweroff();
            for (;;) {
                __asm__ volatile("cli; hlt");
            }
        }
    }

    if (sched_spawn_on("fault_victim", SCHED_PRIORITY_NORMAL, 2, fault_victim,
                       0, 2) < 0) {
        serial_puts("RBOS_L3_SPAWN_FAIL\n");
        serial_flush();
        kernel_poweroff();
        for (;;) {
            __asm__ volatile("cli; hlt");
        }
    }

    if (sched_spawn_on("monitor", SCHED_PRIORITY_NORMAL, 2, demo_monitor, 0, 1) < 0) {
        serial_puts("RBOS_L3_SPAWN_FAIL\n");
        serial_flush();
        kernel_poweroff();
        for (;;) {
            __asm__ volatile("cli; hlt");
        }
    }

    serial_puts("RBOS_L3_FIBERS_READY\n");
    serial_flush();

    sched_start();
}
