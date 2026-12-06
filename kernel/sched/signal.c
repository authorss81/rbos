#include "signal.h"

#include "futex.h"
#include "memutil.h"

static struct signal_process processes[SIGNAL_MAX_PROCESSES];
static struct signal_process *current_process;
static struct signal_stats stats;
static int signal_ready;
static int last_error;

static int signal_fail(int error)
{
    last_error = error;
    return -error;
}

static uint64_t signal_bit(int sig)
{
    if (sig <= 0 || sig >= SIGNAL_NSIG) {
        return 0;
    }

    return 1ULL << (uint32_t)sig;
}

static int first_pending(uint64_t mask)
{
    for (int sig = 1; sig < SIGNAL_NSIG; ++sig) {
        if ((mask & signal_bit(sig)) != 0) {
            return sig;
        }
    }

    return 0;
}

static enum signal_delivery default_delivery(int sig)
{
    if (sig == SIGCHLD || sig == SIGURG || sig == SIGWINCH) {
        return SIGNAL_DELIVERY_IGNORED;
    }
    if (sig == SIGCONT) {
        return SIGNAL_DELIVERY_CONTINUED;
    }
    if (sig == SIGSTOP || sig == SIGTSTP || sig == SIGTTIN || sig == SIGTTOU) {
        return SIGNAL_DELIVERY_STOPPED;
    }

    return SIGNAL_DELIVERY_TERMINATED;
}

int signal_init(void)
{
    memset(processes, 0, sizeof(processes));
    memset(&stats, 0, sizeof(stats));
    current_process = 0;
    last_error = 0;
    signal_ready = 1;

    return 0;
}

int signal_valid(int sig)
{
    return sig > 0 && sig < SIGNAL_NSIG;
}

int signal_catchable(int sig)
{
    if (!signal_valid(sig)) {
        return 0;
    }

    return sig != SIGKILL && sig != SIGSTOP;
}

const char *signal_name(int sig)
{
    switch (sig) {
    case SIGHUP:
        return "SIGHUP";
    case SIGINT:
        return "SIGINT";
    case SIGQUIT:
        return "SIGQUIT";
    case SIGILL:
        return "SIGILL";
    case SIGTRAP:
        return "SIGTRAP";
    case SIGABRT:
        return "SIGABRT";
    case SIGBUS:
        return "SIGBUS";
    case SIGFPE:
        return "SIGFPE";
    case SIGKILL:
        return "SIGKILL";
    case SIGUSR1:
        return "SIGUSR1";
    case SIGSEGV:
        return "SIGSEGV";
    case SIGUSR2:
        return "SIGUSR2";
    case SIGPIPE:
        return "SIGPIPE";
    case SIGALRM:
        return "SIGALRM";
    case SIGTERM:
        return "SIGTERM";
    case SIGCHLD:
        return "SIGCHLD";
    case SIGCONT:
        return "SIGCONT";
    case SIGSTOP:
        return "SIGSTOP";
    case SIGTSTP:
        return "SIGTSTP";
    case SIGTTIN:
        return "SIGTTIN";
    case SIGTTOU:
        return "SIGTTOU";
    case SIGURG:
        return "SIGURG";
    case SIGWINCH:
        return "SIGWINCH";
    default:
        return "SIG_UNKNOWN";
    }
}

struct signal_process *signal_process_lookup(int pid)
{
    for (uint32_t index = 0; index < SIGNAL_MAX_PROCESSES; ++index) {
        if (processes[index].used != 0 && processes[index].pid == pid) {
            return &processes[index];
        }
    }

    return 0;
}

struct signal_process *signal_process_create(int pid)
{
    struct signal_process *process = 0;

    if (signal_ready == 0 || pid <= 0 || signal_process_lookup(pid) != 0) {
        return 0;
    }

    for (uint32_t index = 0; index < SIGNAL_MAX_PROCESSES; ++index) {
        if (processes[index].used == 0) {
            process = &processes[index];
            break;
        }
    }

    if (process == 0) {
        return 0;
    }

    memset(process, 0, sizeof(*process));
    process->used = 1;
    process->pid = pid;
    for (int sig = 0; sig < SIGNAL_NSIG; ++sig) {
        process->actions[sig].handler = SIG_DFL;
    }
    stats.processes++;

    return process;
}

int signal_process_destroy(struct signal_process *process)
{
    if (process == 0 || process->used == 0) {
        return signal_fail(SIGNAL_ESRCH);
    }
    if (current_process == process) {
        current_process = 0;
    }

    memset(process, 0, sizeof(*process));
    if (stats.processes > 0) {
        stats.processes--;
    }

    return 0;
}

struct signal_process *signal_current(void)
{
    return current_process;
}

int signal_set_current(struct signal_process *process)
{
    if (process != 0 && process->used == 0) {
        return signal_fail(SIGNAL_ESRCH);
    }

    current_process = process;
    return 0;
}

int signal_sigaction(int pid, int sig, const struct sigaction *action,
                     struct sigaction *old_action)
{
    struct signal_process *process;

    if (!signal_valid(sig)) {
        return signal_fail(SIGNAL_EINVAL);
    }
    process = signal_process_lookup(pid);
    if (process == 0 || process->used == 0) {
        return signal_fail(SIGNAL_ESRCH);
    }

    if (old_action != 0) {
        *old_action = process->actions[sig];
    }

    if (action != 0) {
        if (!signal_catchable(sig)) {
            return signal_fail(SIGNAL_EINVAL);
        }
        if (action->handler == SIG_ERR) {
            return signal_fail(SIGNAL_EINVAL);
        }

        process->actions[sig] = *action;
        process->actions[sig].mask &= ~(uint32_t)(signal_bit(SIGKILL) |
                                                  signal_bit(SIGSTOP));
    }

    return 0;
}

int signal_procmask(int pid, int how, uint64_t set, uint64_t *old_set)
{
    struct signal_process *process;
    uint64_t reject = signal_bit(SIGKILL) | signal_bit(SIGSTOP);

    if (how != SIG_BLOCK && how != SIG_UNBLOCK && how != SIG_SETMASK) {
        return signal_fail(SIGNAL_EINVAL);
    }
    process = signal_process_lookup(pid);
    if (process == 0 || process->used == 0) {
        return signal_fail(SIGNAL_ESRCH);
    }

    if (old_set != 0) {
        *old_set = process->blocked;
    }

    set &= ~reject;
    if (how == SIG_BLOCK) {
        process->blocked |= set;
    } else if (how == SIG_UNBLOCK) {
        process->blocked &= ~set;
    } else {
        process->blocked = set;
    }
    process->blocked &= ~reject;

    return 0;
}

int signal_kill(int pid, int sig)
{
    struct signal_process *process = signal_process_lookup(pid);

    if (process == 0 || process->used == 0 || process->terminated != 0) {
        return signal_fail(SIGNAL_ESRCH);
    }

    if (sig == 0) {
        return 0;
    }
    if (!signal_valid(sig)) {
        return signal_fail(SIGNAL_EINVAL);
    }

    if ((process->pending & signal_bit(sig)) == 0) {
        process->pending |= signal_bit(sig);
        process->pending_count++;
    }
    process->raised++;
    process->last_signal = sig;
    stats.raised++;
    stats.killed++;

    (void)futex_interrupt_pid((uint32_t)pid);

    return 0;
}

int signal_raise(int sig)
{
    if (current_process == 0 || current_process->used == 0) {
        return signal_fail(SIGNAL_ESRCH);
    }

    return signal_kill(current_process->pid, sig);
}

int signal_pending_set(int pid, uint64_t *set)
{
    struct signal_process *process = signal_process_lookup(pid);

    if (process == 0 || process->used == 0) {
        return signal_fail(SIGNAL_ESRCH);
    }
    if (set != 0) {
        *set = process->pending;
    }

    return 0;
}

enum signal_delivery signal_deliver(struct signal_process *process)
{
    uint64_t ready;
    int sig;
    struct sigaction *action;
    enum signal_delivery result;

    if (process == 0 || process->used == 0 || process->terminated != 0) {
        return SIGNAL_DELIVERY_NONE;
    }
    if (process->in_handler != 0) {
        return SIGNAL_DELIVERY_NONE;
    }

    ready = process->pending & ~process->blocked;
    if (process->stopped != 0) {
        if ((ready & signal_bit(SIGKILL)) != 0) {
            sig = SIGKILL;
        } else if ((ready & signal_bit(SIGCONT)) != 0) {
            sig = SIGCONT;
        } else {
            return SIGNAL_DELIVERY_NONE;
        }
    } else {
        sig = first_pending(ready);
    }
    if (sig == 0) {
        return SIGNAL_DELIVERY_NONE;
    }

    process->pending &= ~signal_bit(sig);
    if (process->pending_count > 0) {
        process->pending_count--;
    }
    process->last_signal = sig;

    if (sig == SIGCONT) {
        process->stopped = 0;
    }

    if (!signal_catchable(sig)) {
        if (sig == SIGKILL) {
            process->terminated = 1;
            result = SIGNAL_DELIVERY_TERMINATED;
            stats.terminated++;
        } else {
            process->stopped = 1;
            result = SIGNAL_DELIVERY_STOPPED;
            stats.stopped++;
        }
        process->last_delivery = result;
        stats.delivered++;
        return result;
    }

    action = &process->actions[sig];

    if (action->handler == SIG_IGN) {
        process->ignored++;
        result = SIGNAL_DELIVERY_IGNORED;
        stats.ignored++;
    } else if (action->handler != SIG_DFL) {
        process->saved_context = process->context;
        process->saved_blocked = process->blocked;
        process->context.rdi = (uint64_t)(uint32_t)sig;
        process->context.rip = (uint64_t)(uintptr_t)action->handler;
        process->blocked |= signal_bit(sig);
        process->blocked |= (uint64_t)action->mask;
        process->blocked &= ~(signal_bit(SIGKILL) | signal_bit(SIGSTOP));
        process->active_signal = sig;
        process->active_handler = action->handler;
        process->in_handler = 1;
        process->handled++;
        stats.handler_calls++;
        result = SIGNAL_DELIVERY_HANDLED;
        if ((action->flags & SA_RESETHAND) != 0) {
            action->handler = SIG_DFL;
        }
    } else {
        result = default_delivery(sig);
        stats.default_actions++;
        if (result == SIGNAL_DELIVERY_IGNORED) {
            process->ignored++;
            stats.ignored++;
        } else if (result == SIGNAL_DELIVERY_CONTINUED) {
            process->default_actions++;
            stats.continued++;
        } else if (result == SIGNAL_DELIVERY_STOPPED) {
            process->stopped = 1;
            process->default_actions++;
            stats.stopped++;
        } else {
            process->terminated = 1;
            process->default_actions++;
            stats.terminated++;
        }
    }

    process->last_delivery = result;
    stats.delivered++;
    return result;
}

int signal_dispatch_handler(struct signal_process *process)
{
    void (*handler)(int);

    if (process == 0 || process->used == 0 || process->in_handler == 0) {
        return signal_fail(SIGNAL_EINVAL);
    }

    handler = process->active_handler;
    if (handler == 0 || handler == SIG_DFL || handler == SIG_IGN) {
        return signal_fail(SIGNAL_EINVAL);
    }

    handler(process->active_signal);

    if (process->in_handler != 0) {
        return signal_sigreturn(process);
    }

    return 0;
}

int signal_sigreturn(struct signal_process *process)
{
    if (process == 0 || process->used == 0 || process->in_handler == 0) {
        return signal_fail(SIGNAL_EINVAL);
    }

    process->context = process->saved_context;
    process->blocked = process->saved_blocked;
    process->in_handler = 0;
    process->active_signal = 0;
    process->active_handler = 0;
    process->sigreturns++;
    stats.sigreturns++;

    return 0;
}

int64_t signal_syscall(int number, const uint64_t *args, int argc)
{
    switch (number) {
    case SYS_KILL:
        if (argc < 2) {
            return signal_fail(SIGNAL_EINVAL);
        }
        return signal_kill((int)args[0], (int)args[1]);
    case SYS_RAISE:
        if (argc < 1) {
            return signal_fail(SIGNAL_EINVAL);
        }
        return signal_raise((int)args[0]);
    case SYS_SIGACTION:
        if (argc < 4) {
            return signal_fail(SIGNAL_EINVAL);
        }
        return signal_sigaction((int)args[0], (int)args[1],
                                (const struct sigaction *)(uintptr_t)args[2],
                                (struct sigaction *)(uintptr_t)args[3]);
    case SYS_SIGPROCMASK:
        if (argc < 4) {
            return signal_fail(SIGNAL_EINVAL);
        }
        return signal_procmask((int)args[0], (int)args[1], args[2],
                               (uint64_t *)(uintptr_t)args[3]);
    case SYS_SIGRETURN: {
        struct signal_process *process;

        if (argc < 1) {
            return signal_fail(SIGNAL_EINVAL);
        }
        process = signal_process_lookup((int)args[0]);
        return signal_sigreturn(process);
    }
    case SYS_SIGPENDING:
        if (argc < 2) {
            return signal_fail(SIGNAL_EINVAL);
        }
        return signal_pending_set((int)args[0],
                                  (uint64_t *)(uintptr_t)args[1]);
    default:
        return signal_fail(SIGNAL_EINVAL);
    }
}

const struct signal_stats *signal_get_stats(void)
{
    return &stats;
}

int signal_last_error(void)
{
    return last_error;
}
