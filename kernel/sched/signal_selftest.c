#include "signal_selftest.h"

#include "memutil.h"
#include "serial.h"
#include "signal.h"

static volatile int handler_calls;
static volatile int handler_last_sig;
static volatile int handler_saw_mask;
static volatile int handler_did_sigreturn;

static uint64_t sbit(int sig)
{
    return 1ULL << (uint32_t)sig;
}

static int signal_test_fail(const char *stage)
{
    serial_puts("RBOS_L3_SIGNAL_FAIL ");
    serial_puts(stage);
    serial_puts("\n");
    serial_flush();
    return -1;
}

static void selftest_handler(int sig)
{
    struct signal_process *process = signal_current();

    handler_calls++;
    handler_last_sig = sig;
    if (process != 0 && (process->blocked & sbit(sig)) != 0) {
        handler_saw_mask = 1;
    }
    if (signal_sigreturn(process) == 0) {
        handler_did_sigreturn++;
    }
}

static int signal_test_mask(struct signal_process **out)
{
    struct signal_process *process = signal_process_create(101);
    struct sigaction action;
    struct sigaction old_action;
    uint64_t old_mask = 0;
    uint64_t pending = 0;
    enum signal_delivery delivery;

    if (process == 0) {
        return signal_test_fail("mask_create");
    }
    if (signal_set_current(process) != 0) {
        return signal_test_fail("mask_current");
    }

    memset(&action, 0, sizeof(action));
    action.handler = selftest_handler;
    action.flags = 0;
    action.mask = 0;

    if (signal_sigaction(101, SIGUSR1, &action, &old_action) != 0) {
        return signal_test_fail("mask_action");
    }
    if (old_action.handler != SIG_DFL) {
        return signal_test_fail("mask_old_action");
    }

    if (signal_procmask(101, SIG_BLOCK, sbit(SIGUSR1), &old_mask) != 0) {
        return signal_test_fail("mask_block");
    }
    if (old_mask != 0) {
        return signal_test_fail("mask_old_mask");
    }
    if ((process->blocked & sbit(SIGUSR1)) == 0) {
        return signal_test_fail("mask_not_blocked");
    }

    if (signal_raise(SIGUSR1) != 0) {
        return signal_test_fail("mask_raise");
    }
    if ((process->pending & sbit(SIGUSR1)) == 0) {
        return signal_test_fail("mask_not_pending");
    }
    if (signal_pending_set(101, &pending) != 0 ||
        (pending & sbit(SIGUSR1)) == 0) {
        return signal_test_fail("mask_pending_set");
    }

    delivery = signal_deliver(process);
    if (delivery != SIGNAL_DELIVERY_NONE) {
        return signal_test_fail("mask_delivered_while_blocked");
    }
    if ((process->pending & sbit(SIGUSR1)) == 0) {
        return signal_test_fail("mask_pending_cleared");
    }

    serial_puts("RBOS_L3_SIGNAL_MASK_OK PENDING=");
    serial_write_hex(pending);
    serial_puts("\n");

    *out = process;
    return 0;
}

static int signal_test_handler_sigreturn(struct signal_process *process)
{
    uint64_t old_mask = 0;
    enum signal_delivery delivery;

    if (signal_procmask(101, SIG_UNBLOCK, sbit(SIGUSR1), &old_mask) != 0) {
        return signal_test_fail("unblock");
    }
    if ((process->blocked & sbit(SIGUSR1)) != 0) {
        return signal_test_fail("unblock_still_blocked");
    }
    serial_puts("RBOS_L3_SIGNAL_UNBLOCK_OK OLD=");
    serial_write_hex(old_mask);
    serial_puts("\n");

    process->context.rip = 0x1000;
    process->context.rsp = 0x2000;
    process->context.rax = 0xAA;
    process->context.rdi = 0x55;

    handler_calls = 0;
    handler_last_sig = 0;
    handler_saw_mask = 0;
    handler_did_sigreturn = 0;

    delivery = signal_deliver(process);
    if (delivery != SIGNAL_DELIVERY_HANDLED) {
        return signal_test_fail("deliver_handler");
    }
    if (process->in_handler != 1) {
        return signal_test_fail("handler_not_active");
    }
    if (process->context.rip != (uint64_t)(uintptr_t)selftest_handler) {
        return signal_test_fail("handler_rip");
    }
    if (process->context.rdi != (uint64_t)SIGUSR1) {
        return signal_test_fail("handler_signo");
    }
    if ((process->pending & sbit(SIGUSR1)) != 0) {
        return signal_test_fail("handler_pending");
    }
    if ((process->blocked & sbit(SIGUSR1)) == 0) {
        return signal_test_fail("handler_automask");
    }

    if (signal_dispatch_handler(process) != 0) {
        return signal_test_fail("dispatch_handler");
    }
    if (handler_calls != 1) {
        return signal_test_fail("handler_calls");
    }
    if (handler_last_sig != SIGUSR1) {
        return signal_test_fail("handler_signal");
    }
    if (handler_saw_mask != 1) {
        return signal_test_fail("handler_mask");
    }
    if (handler_did_sigreturn != 1) {
        return signal_test_fail("handler_sigreturn");
    }
    if (process->in_handler != 0) {
        return signal_test_fail("handler_still_active");
    }
    if (process->context.rip != 0x1000 || process->context.rsp != 0x2000 ||
        process->context.rax != 0xAA || process->context.rdi != 0x55) {
        return signal_test_fail("sigreturn_context");
    }
    if (process->blocked != 0) {
        return signal_test_fail("sigreturn_mask");
    }
    if (process->sigreturns == 0) {
        return signal_test_fail("sigreturn_counter");
    }

    serial_puts("RBOS_L3_SIGNAL_HANDLER_OK SIG=");
    serial_write_hex((uint64_t)handler_last_sig);
    serial_puts(" CALLS=");
    serial_write_hex((uint64_t)handler_calls);
    serial_puts("\n");
    serial_puts("RBOS_L3_SIGNAL_SIGRETURN_OK RIP=");
    serial_write_hex(process->context.rip);
    serial_puts(" RSP=");
    serial_write_hex(process->context.rsp);
    serial_puts("\n");

    return 0;
}

static int signal_test_ignore_reset(struct signal_process *process)
{
    struct sigaction action;
    struct sigaction current;
    enum signal_delivery delivery;

    memset(&action, 0, sizeof(action));
    action.handler = SIG_IGN;
    if (signal_sigaction(101, SIGUSR2, &action, 0) != 0) {
        return signal_test_fail("ignore_action");
    }
    if (signal_raise(SIGUSR2) != 0) {
        return signal_test_fail("ignore_raise");
    }
    delivery = signal_deliver(process);
    if (delivery != SIGNAL_DELIVERY_IGNORED) {
        return signal_test_fail("ignore_delivery");
    }

    memset(&action, 0, sizeof(action));
    action.handler = selftest_handler;
    action.flags = SA_RESETHAND;
    if (signal_sigaction(101, SIGUSR1, &action, 0) != 0) {
        return signal_test_fail("reset_action");
    }
    if (signal_raise(SIGUSR1) != 0) {
        return signal_test_fail("reset_raise");
    }
    handler_calls = 0;
    handler_did_sigreturn = 0;
    delivery = signal_deliver(process);
    if (delivery != SIGNAL_DELIVERY_HANDLED) {
        return signal_test_fail("reset_delivery");
    }
    if (signal_dispatch_handler(process) != 0) {
        return signal_test_fail("reset_dispatch");
    }
    if (handler_calls != 1 || handler_did_sigreturn != 1) {
        return signal_test_fail("reset_handler");
    }
    if (signal_sigaction(101, SIGUSR1, 0, &current) != 0) {
        return signal_test_fail("reset_query");
    }
    if (current.handler != SIG_DFL) {
        return signal_test_fail("reset_not_default");
    }

    return 0;
}

static int signal_test_defaults(void)
{
    struct signal_process *victim = signal_process_create(102);
    struct signal_process *kill_victim = signal_process_create(103);
    struct sigaction action;
    uint64_t old_mask = 0;
    enum signal_delivery delivery;

    if (victim == 0 || kill_victim == 0) {
        return signal_test_fail("default_create");
    }

    memset(&action, 0, sizeof(action));
    action.handler = selftest_handler;
    if (signal_sigaction(102, SIGKILL, &action, 0) == 0) {
        return signal_test_fail("kill_catchable");
    }
    if (signal_procmask(102, SIG_BLOCK, sbit(SIGKILL), &old_mask) != 0) {
        return signal_test_fail("kill_block_call");
    }
    if ((victim->blocked & sbit(SIGKILL)) != 0) {
        return signal_test_fail("kill_blocked");
    }

    if (signal_kill(102, SIGTERM) != 0) {
        return signal_test_fail("default_kill");
    }
    delivery = signal_deliver(victim);
    if (delivery != SIGNAL_DELIVERY_TERMINATED || victim->terminated == 0) {
        return signal_test_fail("default_terminate");
    }

    if (signal_kill(103, SIGKILL) != 0) {
        return signal_test_fail("kill_signal");
    }
    delivery = signal_deliver(kill_victim);
    if (delivery != SIGNAL_DELIVERY_TERMINATED ||
        kill_victim->terminated == 0) {
        return signal_test_fail("kill_terminate");
    }

    serial_puts("RBOS_L3_SIGNAL_DEFAULT_OK TERM=1 KILL=1\n");
    return 0;
}

static int signal_test_syscalls(struct signal_process *controller)
{
    struct signal_process *target = signal_process_create(104);
    struct sigaction action;
    uint64_t args[4];
    int64_t result;

    if (target == 0) {
        return signal_test_fail("syscall_create");
    }

    memset(&action, 0, sizeof(action));
    action.handler = selftest_handler;
    if (signal_sigaction(104, SIGUSR1, &action, 0) != 0 ||
        signal_sigaction(104, SIGUSR2, &action, 0) != 0) {
        return signal_test_fail("syscall_action");
    }

    if (signal_set_current(controller) != 0) {
        return signal_test_fail("syscall_controller");
    }

    args[0] = (uint64_t)104;
    args[1] = (uint64_t)SIGUSR1;
    if (signal_syscall(SYS_KILL, args, 2) != 0) {
        return signal_test_fail("syscall_kill");
    }
    if ((target->pending & sbit(SIGUSR1)) == 0) {
        return signal_test_fail("syscall_kill_pending");
    }

    if (signal_set_current(target) != 0) {
        return signal_test_fail("syscall_target");
    }
    args[0] = (uint64_t)SIGUSR2;
    if (signal_syscall(SYS_RAISE, args, 1) != 0) {
        return signal_test_fail("syscall_raise");
    }
    if ((target->pending & sbit(SIGUSR2)) == 0) {
        return signal_test_fail("syscall_raise_pending");
    }

    handler_calls = 0;
    handler_did_sigreturn = 0;
    if (signal_deliver(target) != SIGNAL_DELIVERY_HANDLED ||
        signal_dispatch_handler(target) != 0) {
        return signal_test_fail("syscall_deliver1");
    }
    if (target->last_signal != SIGUSR1) {
        return signal_test_fail("syscall_order");
    }
    if (signal_deliver(target) != SIGNAL_DELIVERY_HANDLED ||
        signal_dispatch_handler(target) != 0) {
        return signal_test_fail("syscall_deliver2");
    }
    if (target->last_signal != SIGUSR2) {
        return signal_test_fail("syscall_order2");
    }
    if (handler_calls != 2 || handler_did_sigreturn != 2) {
        return signal_test_fail("syscall_handlers");
    }

    args[0] = (uint64_t)999;
    args[1] = (uint64_t)SIGUSR1;
    result = signal_syscall(SYS_KILL, args, 2);
    if (result != -(int64_t)SIGNAL_ESRCH) {
        return signal_test_fail("syscall_esrch");
    }
    args[0] = (uint64_t)104;
    args[1] = 0;
    if (signal_syscall(SYS_KILL, args, 2) != 0) {
        return signal_test_fail("syscall_probe");
    }
    args[0] = (uint64_t)104;
    args[1] = 999;
    if (signal_syscall(SYS_KILL, args, 2) != -(int64_t)SIGNAL_EINVAL) {
        return signal_test_fail("syscall_einval");
    }

    serial_puts("RBOS_L3_SIGNAL_KILL_OK TARGET=104 SIG=");
    serial_write_hex((uint64_t)SIGUSR1);
    serial_puts("\n");
    serial_puts("RBOS_L3_SIGNAL_RAISE_OK SIG=");
    serial_write_hex((uint64_t)SIGUSR2);
    serial_puts("\n");

    if (signal_set_current(controller) != 0) {
        return signal_test_fail("syscall_restore");
    }

    return 0;
}

static int signal_test_job_control(void)
{
    struct signal_process *job = signal_process_create(105);
    enum signal_delivery delivery;

    if (job == 0) {
        return signal_test_fail("job_create");
    }

    if (signal_kill(105, SIGSTOP) != 0) {
        return signal_test_fail("job_stop_kill");
    }
    delivery = signal_deliver(job);
    if (delivery != SIGNAL_DELIVERY_STOPPED || job->stopped == 0) {
        return signal_test_fail("job_stop");
    }

    if (signal_kill(105, SIGCONT) != 0) {
        return signal_test_fail("job_cont_kill");
    }
    delivery = signal_deliver(job);
    if (delivery != SIGNAL_DELIVERY_CONTINUED || job->stopped != 0) {
        return signal_test_fail("job_cont");
    }

    serial_puts("RBOS_L3_SIGNAL_JOB_OK STOP=1 CONT=1\n");
    return 0;
}

int signal_selftest(void)
{
    struct signal_process *main_process = 0;
    struct signal_process *order = 0;
    struct sigaction action;
    const struct signal_stats *stats;
    uint64_t pending = 0;

    if (signal_test_mask(&main_process) != 0) {
        return -1;
    }
    if (signal_test_handler_sigreturn(main_process) != 0) {
        return -1;
    }
    if (signal_test_ignore_reset(main_process) != 0) {
        return -1;
    }
    if (signal_test_defaults() != 0) {
        return -1;
    }
    if (signal_test_syscalls(main_process) != 0) {
        return -1;
    }
    if (signal_test_job_control() != 0) {
        return -1;
    }

    order = signal_process_create(106);
    if (order == 0) {
        return signal_test_fail("order_create");
    }

    memset(&action, 0, sizeof(action));
    action.handler = SIG_IGN;
    if (signal_sigaction(106, SIGUSR1, &action, 0) != 0 ||
        signal_sigaction(106, SIGUSR2, &action, 0) != 0) {
        return signal_test_fail("order_action");
    }
    if (signal_procmask(106, SIG_BLOCK, sbit(SIGUSR1) | sbit(SIGUSR2), 0) !=
        0) {
        return signal_test_fail("order_block");
    }
    if (signal_kill(106, SIGUSR2) != 0 || signal_kill(106, SIGUSR1) != 0) {
        return signal_test_fail("order_kill");
    }
    if (signal_procmask(106, SIG_UNBLOCK,
                        sbit(SIGUSR1) | sbit(SIGUSR2), 0) != 0) {
        return signal_test_fail("order_unblock");
    }
    if (signal_deliver(order) != SIGNAL_DELIVERY_IGNORED ||
        order->last_signal != SIGUSR1) {
        return signal_test_fail("order_first");
    }
    if (signal_deliver(order) != SIGNAL_DELIVERY_IGNORED ||
        order->last_signal != SIGUSR2) {
        return signal_test_fail("order_second");
    }
    if (order->pending_count != 0) {
        return signal_test_fail("order_drained");
    }

    if (signal_pending_set(101, &pending) != 0) {
        return signal_test_fail("pending_final");
    }

    stats = signal_get_stats();
    serial_puts("RBOS_L3_SIGNAL_SELFTEST_OK PROCESSES=");
    serial_write_hex(stats->processes);
    serial_puts(" RAISED=");
    serial_write_hex(stats->raised);
    serial_puts(" HANDLED=");
    serial_write_hex(stats->handler_calls);
    serial_puts(" SIGRETURN=");
    serial_write_hex(stats->sigreturns);
    serial_puts(" TERMINATED=");
    serial_write_hex(stats->terminated);
    serial_puts(" STOPPED=");
    serial_write_hex(stats->stopped);
    serial_puts(" CONTINUED=");
    serial_write_hex(stats->continued);
    serial_puts(" IGNORED=");
    serial_write_hex(stats->ignored);
    serial_puts(" PENDING=");
    serial_write_hex(pending);
    serial_puts("\n");
    serial_flush();

    return 0;
}
