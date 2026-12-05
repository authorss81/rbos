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
NVME="$(mktemp)"
trap 'rm -f "$LOG" "$NVME"' EXIT

truncate -s 64M "$NVME"

set +e
timeout 45 qemu-system-x86_64 -cdrom rbos.iso -serial stdio -display none -no-reboot \
    -drive file="$NVME",if=none,id=nvme0,format=raw \
    -device nvme,serial=rbos015,drive=nvme0 >"$LOG" 2>&1
QEMU_RC=$?
set -e

check_marker() {
    if ! grep -qF "$1" "$LOG"; then
        echo "[FAIL] $2" >&2
        cat "$LOG" >&2
        exit 1
    fi
}

check_marker 'RBOS_L4_PCI_SCAN_OK' 'PCI enumeration marker missing'
check_marker 'RBOS_L4_NVME_DRIVER_OK' 'NVMe controller did not initialize'
check_marker 'RBOS_L4_NVME_QUEUES_OK' 'NVMe I/O queue pairs were not created'
check_marker 'RBOS_L4_NVME_READWRITE_OK' 'NVMe multi-block read/write self-test failed'
check_marker 'RBOS_L4_NVME_QUEUE_DEPTH_OK' 'NVMe queued command depth self-test failed'
check_marker 'RBOS_L4_NVME_FLUSH_OK' 'NVMe flush command failed'
check_marker 'RBOS_L4_NVME_OK' 'NVMe controller self-test marker missing'
check_marker 'RBOS_L4_BOOT_OK' 'Layer 4 boot marker missing'

if grep -q 'RBOS_L4_NVME_FAIL' "$LOG"; then
    echo "[FAIL] NVMe driver reported a failure" >&2
    cat "$LOG" >&2
    exit 1
fi

if ! grep -Eq 'RBOS_L4_NVME_QUEUES_OK.*QUEUES=[1-9a-f].*QSIZE=' "$LOG"; then
    echo "[FAIL] NVMe queue marker missing queue count or queue size" >&2
    cat "$LOG" >&2
    exit 1
fi

if ! grep -Eq 'RBOS_L4_NVME_READWRITE_OK.*BLOCKS=[1-9a-f].*CHECKSUM=[0-9a-f]+' "$LOG"; then
    echo "[FAIL] NVMe read/write marker missing block count or checksum" >&2
    cat "$LOG" >&2
    exit 1
fi

if ! grep -Eq 'RBOS_L4_NVME_QUEUE_DEPTH_OK.*DEPTH=[1-9a-f].*CHECKSUM=[0-9a-f]+' "$LOG"; then
    echo "[FAIL] NVMe queue depth marker missing depth or checksum" >&2
    cat "$LOG" >&2
    exit 1
fi

if ! grep -Eq 'RBOS_L4_NVME_OK.*NSZE=[0-9a-f]+.*SECTOR=[0-9a-f]+.*CHECKSUM=[0-9a-f]+.*QUEUES=[1-9a-f].*DEPTH=[1-9a-f]' "$LOG"; then
    echo "[FAIL] NVMe marker missing namespace, sector, checksum, queue or depth fields" >&2
    cat "$LOG" >&2
    exit 1
fi

if [ "$QEMU_RC" -ne 0 ]; then
    echo "[FAIL] QEMU exited with status $QEMU_RC (expected clean ACPI poweroff)" >&2
    cat "$LOG" >&2
    exit 1
fi

echo "[PASS] nvme-disk: NVMe controller init, I/O queue pairs, multi-block PRP read/write, queued command depth and flush verified in headless QEMU"
