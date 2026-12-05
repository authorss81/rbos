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

require_marker 'RBOS_L4_ELF_PARSE_OK' 'ELF64 header/program header parsing failed'
require_marker 'RBOS_L4_ELF_REJECT_OK' 'ELF64 loader accepted a malformed image'
require_marker 'RBOS_L4_ELF_LOAD_OK' 'ELF64 PT_LOAD segment mapping failed'
require_marker 'RBOS_L4_ELF_PAYLOAD_OK' 'loaded ELF64 payload did not execute'
require_marker 'RBOS_L4_ELF_EXEC_OK' 'ELF64 entry point returned an unexpected status'
require_marker 'RBOS_L4_ELF_OK' 'ELF64 loader self-test marker missing'
require_marker 'RBOS_L6_BOOT_OK' 'Layer 6 boot marker missing'

if grep -q 'RBOS_L4_ELF_FAIL' "$LOG"; then
    echo "[FAIL] ELF64 loader reported a failure" >&2
    cat "$LOG" >&2
    exit 1
fi

if [ "$QEMU_RC" -ne 0 ]; then
    echo "[FAIL] QEMU exited with status $QEMU_RC (expected clean ACPI poweroff)" >&2
    cat "$LOG" >&2
    exit 1
fi

echo "[PASS] elf-loader: ELF64 header validation, PT_LOAD mapping, BSS zeroing and entry execution verified in headless QEMU"
