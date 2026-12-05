#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

command -v qemu-system-x86_64 >/dev/null 2>&1 || {
    echo "[FAIL] qemu-system-x86_64 not found on PATH" >&2
    exit 1
}

make iso

LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

set +e
timeout 40 qemu-system-x86_64 -cdrom rbos.iso -serial stdio -display none -no-reboot >"$LOG" 2>&1
QEMU_RC=$?
set -e

require_marker() {
    local marker="$1"
    local description="$2"
    if ! grep -qF "$marker" "$LOG"; then
        echo "[FAIL] $description ($marker missing)" >&2
        cat "$LOG" >&2
        exit 1
    fi
}

require_marker 'RBOS_L3_SIGNAL_INIT_OK' 'POSIX signal subsystem did not initialize'
require_marker 'RBOS_L3_SIGNAL_MASK_OK' 'pending/blocked signal masks were not tracked'
require_marker 'RBOS_L3_SIGNAL_UNBLOCK_OK' 'unblocking a pending signal failed'
require_marker 'RBOS_L3_SIGNAL_HANDLER_OK' 'signal handler was not invoked with the delivered signo'
require_marker 'RBOS_L3_SIGNAL_SIGRETURN_OK' 'sigreturn did not restore the saved register context and mask'
require_marker 'RBOS_L3_SIGNAL_DEFAULT_OK' 'default signal actions did not terminate the target process'
require_marker 'RBOS_L3_SIGNAL_KILL_OK' 'kill syscall did not queue a signal for another process'
require_marker 'RBOS_L3_SIGNAL_RAISE_OK' 'raise syscall did not deliver to the current process'
require_marker 'RBOS_L3_SIGNAL_JOB_OK' 'SIGSTOP/SIGCONT job-control transitions failed'
require_marker 'RBOS_L3_SIGNAL_SELFTEST_OK' 'POSIX signal self-test summary marker missing'
require_marker 'RBOS_L3_SIGNAL_BOOT_OK' 'POSIX signal boot marker missing'
require_marker 'RBOS_L3_BOOT_OK' 'Layer 3 scheduler boot marker missing'

if grep -q 'RBOS_L3_SIGNAL_FAIL' "$LOG"; then
    echo "[FAIL] POSIX signal self-test reported a failure" >&2
    cat "$LOG" >&2
    exit 1
fi

if [ "$QEMU_RC" -ne 0 ]; then
    echo "[FAIL] QEMU exited with status $QEMU_RC (expected clean ACPI poweroff)" >&2
    cat "$LOG" >&2
    exit 1
fi

echo "[PASS] posix-signals: pending masks, handlers, sigreturn, kill/raise syscalls and job control verified in headless QEMU"
