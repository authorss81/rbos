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
timeout 60 qemu-system-x86_64 -smp 4 -cdrom rbos.iso -serial stdio -display none -no-reboot >"$LOG" 2>&1
QEMU_RC=$?
set -e

require_marker() {
    local marker="$1"
    local description="$2"
    if ! grep -q "$marker" "$LOG"; then
        echo "[FAIL] $description ($marker missing)" >&2
        cat "$LOG" >&2
        exit 1
    fi
}

forbid_marker() {
    local marker="$1"
    local description="$2"
    if grep -q "$marker" "$LOG"; then
        echo "[FAIL] $description ($marker present)" >&2
        cat "$LOG" >&2
        exit 1
    fi
}

require_marker 'RBOS_L1_SMP_MADT_OK CPUS=4' 'ACPI MADT did not enumerate four local APICs'
require_marker 'RBOS_L1_SMP_MADT_OK' 'ACPI MADT parser marker missing'
require_marker 'RBOS_L1_SMP_BSP_APIC_OK' 'bootstrap local APIC was not initialized'
require_marker 'RBOS_L1_SMP_APIC_OK CPUS=4 ONLINE=4' 'all application processors did not initialize their local APIC'
require_marker 'RBOS_L1_SMP_BOOT_OK CPUS=4 ONLINE=4' 'multicore boot marker missing'
require_marker 'RBOS_L1_BOOT_OK' 'Layer 1 boot marker missing'

if ! grep -Eq 'RBOS_L1_SMP_MADT_OK CPUS=4 ENTRIES=[0-9a-f]+ IOAPIC=[1-9a-f][0-9a-f]* ' "$LOG"; then
    echo "[FAIL] MADT marker is missing the I/O APIC inventory" >&2
    cat "$LOG" >&2
    exit 1
fi

for cpu in 1 2 3; do
    if ! grep -Eq "RBOS_L1_SMP_AP_ONLINE CPU=${cpu} APIC_ID=[0-9a-f]+ VERSION=[0-9a-f]+" "$LOG"; then
        echo "[FAIL] application processor ${cpu} did not come online" >&2
        cat "$LOG" >&2
        exit 1
    fi
done

APIC_IDS="$(grep -oE 'RBOS_L1_SMP_AP_ONLINE CPU=[0-9a-f]+ APIC_ID=[0-9a-f]+' "$LOG" |
    sed -n 's/.*APIC_ID=//p' | sort)"
APIC_TOTAL="$(printf '%s\n' "$APIC_IDS" | grep -c . || true)"
APIC_UNIQUE="$(printf '%s\n' "$APIC_IDS" | sort -u | grep -c . || true)"

if [ "$APIC_TOTAL" -ne 3 ] || [ "$APIC_UNIQUE" -ne 3 ]; then
    echo "[FAIL] application processors did not report three distinct APIC IDs (total=$APIC_TOTAL unique=$APIC_UNIQUE)" >&2
    cat "$LOG" >&2
    exit 1
fi

if ! grep -Eq 'RBOS_L1_SMP_IPI_OK SENT=3 RECEIVED=3 EXPECTED=3' "$LOG"; then
    echo "[FAIL] IPI delivery did not reach every application processor" >&2
    cat "$LOG" >&2
    exit 1
fi

forbid_reason() {
    local marker="$1"
    local description="$2"
    if grep -q "$marker" "$LOG"; then
        echo "[FAIL] $description" >&2
        cat "$LOG" >&2
        exit 1
    fi
}

forbid_reason 'RBOS_L1_SMP_FAIL' 'SMP bring-up reported a failure'
forbid_reason 'RBOS_L1_SMP_ABSENT' 'SMP support reported the ACPI MADT as absent'
forbid_reason 'RBOS_L1_SMP_SKIP' 'SMP bring-up was skipped'

if [ "$QEMU_RC" -ne 0 ]; then
    echo "[FAIL] QEMU exited with status $QEMU_RC (expected clean ACPI poweroff)" >&2
    cat "$LOG" >&2
    exit 1
fi

echo "[PASS] smp-apic: ACPI MADT parse, per-CPU APIC init, INIT-SIPI-SIPI AP bring-up, IPI delivery and 4-core QEMU boot verified headlessly"
