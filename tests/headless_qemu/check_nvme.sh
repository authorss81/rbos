#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

command -v qemu-system-x86_64 >/dev/null 2>&1 || {
    echo "[FAIL] qemu-system-x86_64 not found on PATH" >&2
    exit 1
}

make iso

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

CASE_LOG=""
CASE_IMG=""
CASE_RC=0

fail() {
    echo "[FAIL] $*" >&2
    if [ -n "$CASE_LOG" ] && [ -f "$CASE_LOG" ]; then
        cat "$CASE_LOG" >&2
    fi
    exit 1
}

check_marker() {
    local log="$1"
    local marker="$2"
    local description="$3"

    grep -qF -- "$marker" "$log" ||
        fail "$description ($marker missing)"
}

check_regex() {
    local log="$1"
    local pattern="$2"
    local description="$3"

    grep -Eq -- "$pattern" "$log" ||
        fail "$description (pattern '$pattern' missing)"
}

reject_marker() {
    local log="$1"
    local marker="$2"
    local description="$3"

    if grep -qF -- "$marker" "$log"; then
        fail "$description ($marker present)"
    fi
}

prefill_image() {
    local image="$1"

    python3 - "$image" <<'PY'
import sys

path = sys.argv[1]
pattern = bytes(range(256))
chunk = pattern * 256
with open(path, "r+b") as image:
    image.seek(0, 2)
    total = image.tell()
    image.seek(0)
    written = 0
    while written < total:
        piece = chunk[: min(len(chunk), total - written)]
        image.write(piece)
        written += len(piece)
PY
}

verify_region() {
    local image="$1"
    local offset="$2"
    local length="$3"
    local description="$4"

    if ! python3 - "$image" "$offset" "$length" <<'PY'
import sys

path = sys.argv[1]
offset = int(sys.argv[2], 0)
length = int(sys.argv[3], 0)
with open(path, "rb") as image:
    image.seek(offset)
    data = image.read(length)
if len(data) != length:
    raise SystemExit(1)
for index, value in enumerate(data):
    if value != (offset + index) & 0xFF:
        raise SystemExit(1)
PY
    then
        fail "$description (bytes modified outside the scratch region)"
    fi
}

run_case() {
    local name="$1"
    local size="$2"
    local extra="$3"
    local prefill="${4:-}"
    local device="nvme,serial=rbos015,drive=nvme0"

    CASE_LOG="$TMP/$name.log"
    CASE_IMG="$TMP/$name.img"
    if [ -n "$size" ]; then
        truncate -s "$size" "$CASE_IMG"
        if [ "$prefill" = "prefill" ]; then
            prefill_image "$CASE_IMG"
        fi
    fi
    if [ -n "$extra" ]; then
        device="$device,$extra"
    fi

    set +e
    timeout 60 qemu-system-x86_64 -cdrom rbos.iso -serial stdio -display none \
        -no-reboot -drive file="$CASE_IMG",if=none,id=nvme0,format=raw \
        -device "$device" >"$CASE_LOG" 2>&1
    CASE_RC=$?
    set -e
}

run_no_nvme() {
    CASE_LOG="$TMP/no-nvme.log"
    CASE_IMG=""

    set +e
    timeout 45 qemu-system-x86_64 -cdrom rbos.iso -serial stdio -display none \
        -no-reboot >"$CASE_LOG" 2>&1
    CASE_RC=$?
    set -e
}

run_no_namespace() {
    CASE_LOG="$TMP/no-namespace.log"
    CASE_IMG=""

    set +e
    timeout 60 qemu-system-x86_64 -cdrom rbos.iso -serial stdio -display none \
        -no-reboot -device nvme,serial=rbos015 >"$CASE_LOG" 2>&1
    CASE_RC=$?
    set -e
}

# ---------------------------------------------------------------------------
# 1. Default controller: full driver, PRP, bounds, alignment, MDTS, NSID and
#    SimpleFS-on-NVMe coverage. The image is prefilled so the save/restore
#    contract is verified for bytes outside the declared scratch region.
# ---------------------------------------------------------------------------
run_case default 64M "" prefill
[ "$CASE_RC" -eq 0 ] || fail "default NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"

check_marker "$LOG" 'RBOS_L4_PCI_SCAN_OK' 'PCI enumeration marker missing'
check_marker "$LOG" 'RBOS_L4_NVME_DRIVER_OK' 'NVMe controller did not initialize'
check_marker "$LOG" 'RBOS_L4_NVME_MDTS_OK' 'NVMe MDTS was not parsed'
check_marker "$LOG" 'RBOS_L4_NVME_LIMITS_OK MPSMIN=0 PAGE_SIZE=1000' 'NVMe MPS/MDTS limits were not derived correctly'
check_marker "$LOG" 'RBOS_L4_NVME_LBAFMT_OK' 'NVMe LBA format validation self-test failed'
check_marker "$LOG" 'RBOS_L4_NVME_NLB_OK' 'NVMe NLB clamp/reject self-test failed'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUES_OK' 'NVMe I/O queue pairs were not created'
check_marker "$LOG" 'RBOS_L4_NVME_READWRITE_OK' 'NVMe multi-block read/write self-test failed'
check_marker "$LOG" 'RBOS_L4_NVME_BLOCK_UNALIGNED_OK BYTES=2000' 'block layer rejected unaligned multi-sector NVMe I/O'
check_marker "$LOG" 'RBOS_L4_NVME_ALIGN_OK REJECT=1' 'NVMe unaligned page-straddling buffer was not rejected'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK' 'NVMe queued command depth self-test failed'
check_marker "$LOG" 'RBOS_L4_NVME_FLUSH_OK' 'NVMe flush command failed'
check_marker "$LOG" 'RBOS_L4_NVME_BOUNDS_OK' 'NVMe public API bounds checks failed'
check_marker "$LOG" 'RBOS_L4_NVME_OK' 'NVMe controller self-test marker missing'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'NVMe self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L4_NVME_PRP_FRAG_OK PAGES=3' 'NVMe PRP list did not translate a fragmented buffer'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_BACKEND=nvme' 'SimpleFS did not select the NVMe block backend'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_FORMAT_OK' 'SimpleFS did not format the NVMe namespace'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_WRITE_OK' 'SimpleFS NVMe write failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_READ_OK' 'SimpleFS NVMe read failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LARGE_OK FRESH=1' 'SimpleFS large-file NVMe write/read failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LARGE_REMOUNT_OK' 'SimpleFS large-file NVMe remount failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LIST_OK' 'SimpleFS NVMe directory listing failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'SimpleFS NVMe fresh mount marker missing'
check_marker "$LOG" 'RBOS_L4_BOOT_OK' 'Layer 4 boot marker missing'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' 'NVMe driver reported a failure'

check_regex "$LOG" 'RBOS_L4_NVME_QUEUES_OK.*QUEUES=[1-9a-f].*QSIZE=' 'NVMe queue marker missing queue count or queue size'
check_regex "$LOG" 'RBOS_L4_NVME_READWRITE_OK.*BLOCKS=[1-9a-f].*CHECKSUM=[0-9a-f]+' 'NVMe read/write marker missing block count or checksum'
check_regex "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK.*DEPTH=[1-9a-f].*CHECKSUM=[0-9a-f]+' 'NVMe queue depth marker missing depth or checksum'
check_regex "$LOG" 'RBOS_L4_NVME_OK.*NSZE=[0-9a-f]+.*SECTOR=[0-9a-f]+.*CHECKSUM=[0-9a-f]+.*NSID=[1-9a-f].*QUEUES=[1-9a-f].*DEPTH=[1-9a-f].*MAX_XFER=[1-9a-f]' 'NVMe marker missing namespace, sector, checksum, NSID, queue, depth or transfer fields'

verify_region "$CASE_IMG" $((16 * 1024 * 1024)) $((64 * 1024)) 'NVMe selftest modified an unrelated low region'
verify_region "$CASE_IMG" $((32 * 1024 * 1024 - 128 * 1024)) $((256 * 1024)) 'NVMe selftest did not restore its scratch region'
verify_region "$CASE_IMG" $((48 * 1024 * 1024)) $((64 * 1024)) 'NVMe selftest modified an unrelated high region'

# ---------------------------------------------------------------------------
# 2. MDTS=1 (8 KiB maximum transfer): the 16 KiB self-test must be split into
#    controller-sized chunks instead of failing.
# ---------------------------------------------------------------------------
run_case mdts 64M "mdts=1"
[ "$CASE_RC" -eq 0 ] || fail "MDTS=1 NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_MDTS_OK MDTS=1 MAX_BYTES=2000' 'NVMe MDTS=1 was not applied'
check_marker "$LOG" 'RBOS_L4_NVME_READWRITE_OK' 'NVMe MDTS=1 chunked read/write failed'
check_marker "$LOG" 'RBOS_L4_NVME_BLOCK_UNALIGNED_OK BYTES=2000' 'NVMe MDTS=1 unaligned block I/O failed'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK' 'NVMe MDTS=1 queue depth test failed'
check_marker "$LOG" 'RBOS_L4_NVME_OK' 'NVMe MDTS=1 self-test marker missing'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'NVMe MDTS=1 self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LARGE_OK FRESH=1' 'SimpleFS MDTS=1 large-file round trip failed'
check_regex "$LOG" 'RBOS_L4_NVME_OK.*MAX_XFER=2000' 'NVMe MDTS=1 transfer limit missing from final marker'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' 'NVMe MDTS=1 reported a failure'

# ---------------------------------------------------------------------------
# 2b. MDTS too small for the reported logical sector size: the namespace is
#     unusable, so the driver must degrade cleanly instead of taking down the
#     rest of the boot through SimpleFS.
# ---------------------------------------------------------------------------
run_case mdts_bad 64M "mdts=1,logical_block_size=65536,physical_block_size=65536"
[ "$CASE_RC" -eq 0 ] || fail "bad-MDTS NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_FAIL mdts' 'bad-MDTS controller was not rejected with mdts'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_ABSENT' 'bad-MDTS controller should skip SimpleFS'
check_marker "$LOG" 'RBOS_L4_BOOT_OK' 'boot did not continue after bad-MDTS selftest'
reject_marker "$LOG" 'RBOS_L5_FAIL' 'bad-MDTS controller failed the filesystem layer'
reject_marker "$LOG" 'RBOS_L5_SELFTEST_FAIL' 'bad-MDTS controller failed the boot selftest'
reject_marker "$LOG" 'RBOS_L5_SIMPLEFS_BACKEND=nvme' 'bad-MDTS controller remained exposed to the block layer'

# ---------------------------------------------------------------------------
# 3. Small submission queue (MQES=1 and MQES=3): never submit more commands
#    than the ring can hold.
# ---------------------------------------------------------------------------
run_case mqes1 64M "mqes=1"
[ "$CASE_RC" -eq 0 ] || fail "MQES=1 NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_QUEUES_OK' 'MQES=1 queue setup failed'
check_regex "$LOG" 'RBOS_L4_NVME_QUEUES_OK.*QSIZE=2' 'MQES=1 queue size was not honored'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK' 'MQES=1 queue depth test failed'
check_regex "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK.*DEPTH=2' 'MQES=1 queue depth was not clamped to the ring size'
check_marker "$LOG" 'RBOS_L4_NVME_OK' 'MQES=1 self-test marker missing'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' 'MQES=1 reported a failure'

run_case mqes3 64M "mqes=3"
[ "$CASE_RC" -eq 0 ] || fail "MQES=3 NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK' 'MQES=3 queue depth test failed'
check_marker "$LOG" 'RBOS_L4_NVME_OK' 'MQES=3 self-test marker missing'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' 'MQES=3 reported a failure'

# ---------------------------------------------------------------------------
# 3b. Partial I/O queue creation (max_ioqpairs=1 and 2): the driver must keep
#     working with fewer queue pairs than it requests.
# ---------------------------------------------------------------------------
run_case maxio1 64M "max_ioqpairs=1"
[ "$CASE_RC" -eq 0 ] || fail "max_ioqpairs=1 NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_QUEUES_OK' 'max_ioqpairs=1 queue setup failed'
check_regex "$LOG" 'RBOS_L4_NVME_QUEUES_OK.*QUEUES=1' 'max_ioqpairs=1 was not honored'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_PARTIAL' 'partial I/O queue creation was not reported'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK' 'max_ioqpairs=1 queue depth test failed'
check_marker "$LOG" 'RBOS_L4_NVME_OK' 'max_ioqpairs=1 self-test marker missing'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'max_ioqpairs=1 self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'max_ioqpairs=1 SimpleFS boot failed'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' 'max_ioqpairs=1 reported a failure'

run_case maxio2 64M "max_ioqpairs=2"
[ "$CASE_RC" -eq 0 ] || fail "max_ioqpairs=2 NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_QUEUES_OK' 'max_ioqpairs=2 queue setup failed'
check_regex "$LOG" 'RBOS_L4_NVME_QUEUES_OK.*QUEUES=2' 'max_ioqpairs=2 was not honored'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_PARTIAL' 'partial I/O queue creation was not reported'
check_marker "$LOG" 'RBOS_L4_NVME_QUEUE_DEPTH_OK' 'max_ioqpairs=2 queue depth test failed'
check_marker "$LOG" 'RBOS_L4_NVME_OK' 'max_ioqpairs=2 self-test marker missing'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'max_ioqpairs=2 self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'max_ioqpairs=2 SimpleFS boot failed'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' 'max_ioqpairs=2 reported a failure'

# ---------------------------------------------------------------------------
# 4. Non-512-byte logical sectors (4 KiB): regression coverage for sector size
#    discovery and the block-layer translation used by SimpleFS.
# ---------------------------------------------------------------------------
run_case sector4k 64M "logical_block_size=4096,physical_block_size=4096"
[ "$CASE_RC" -eq 0 ] || fail "4 KiB sector NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_regex "$LOG" 'RBOS_L4_NVME_OK.*SECTOR=1000' 'NVMe 4 KiB sector size was not discovered'
check_marker "$LOG" 'RBOS_L4_NVME_READWRITE_OK' 'NVMe 4 KiB sector read/write failed'
check_marker "$LOG" 'RBOS_L4_NVME_BLOCK_UNALIGNED_OK BYTES=2000' 'NVMe 4 KiB unaligned block I/O failed'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'NVMe 4 KiB self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_BACKEND=nvme SECTOR=1000' 'SimpleFS did not use 4 KiB NVMe sectors'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_FORMAT_OK' 'SimpleFS 4 KiB NVMe format failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LARGE_OK FRESH=1' 'SimpleFS 4 KiB large-file round trip failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'SimpleFS 4 KiB NVMe mount marker missing'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' '4 KiB sector NVMe reported a failure'

# ---------------------------------------------------------------------------
# 4b. Larger logical sectors (8 KiB, 16 KiB and 64 KiB): queue-depth and
#     large-file paths must not leak frames or compute a zero transfer limit.
# ---------------------------------------------------------------------------
run_case sector8k 64M "logical_block_size=8192,physical_block_size=8192"
[ "$CASE_RC" -eq 0 ] || fail "8 KiB sector NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_regex "$LOG" 'RBOS_L4_NVME_OK.*SECTOR=2000' 'NVMe 8 KiB sector size was not discovered'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'NVMe 8 KiB self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L4_NVME_BLOCK_UNALIGNED_OK BYTES=2000' 'NVMe 8 KiB unaligned block I/O failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_BACKEND=nvme SECTOR=2000' 'SimpleFS did not use 8 KiB NVMe sectors'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LARGE_OK FRESH=1' 'SimpleFS 8 KiB large-file round trip failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'SimpleFS 8 KiB NVMe mount marker missing'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' '8 KiB sector NVMe reported a failure'

run_case sector16k 64M "logical_block_size=16384,physical_block_size=16384"
[ "$CASE_RC" -eq 0 ] || fail "16 KiB sector NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_regex "$LOG" 'RBOS_L4_NVME_OK.*SECTOR=4000' 'NVMe 16 KiB sector size was not discovered'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'NVMe 16 KiB self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L4_NVME_BLOCK_UNALIGNED_OK BYTES=2000' 'NVMe 16 KiB unaligned block I/O failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_BACKEND=nvme SECTOR=4000' 'SimpleFS did not use 16 KiB NVMe sectors'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LARGE_OK FRESH=1' 'SimpleFS 16 KiB large-file round trip failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'SimpleFS 16 KiB NVMe mount marker missing'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' '16 KiB sector NVMe reported a failure'

run_case sector64k 64M "logical_block_size=65536,physical_block_size=65536"
[ "$CASE_RC" -eq 0 ] || fail "64 KiB sector NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_regex "$LOG" 'RBOS_L4_NVME_OK.*SECTOR=10000' 'NVMe 64 KiB sector size was not discovered'
check_marker "$LOG" 'RBOS_L4_NVME_LEAK_OK' 'NVMe 64 KiB self-test leaked physical frames'
check_marker "$LOG" 'RBOS_L4_NVME_BLOCK_UNALIGNED_OK BYTES=2000' 'NVMe 64 KiB unaligned block I/O failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_BACKEND=nvme SECTOR=10000' 'SimpleFS did not use 64 KiB NVMe sectors'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_LARGE_OK FRESH=1' 'SimpleFS 64 KiB large-file round trip failed'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'SimpleFS 64 KiB NVMe mount marker missing'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' '64 KiB sector NVMe reported a failure'

# ---------------------------------------------------------------------------
# 4c. Unsupported logical sector size (128 KiB): the namespace must be rejected
#     at LBA-format validation and simply not expose a block device.
# ---------------------------------------------------------------------------
run_case sector128k 64M "logical_block_size=131072,physical_block_size=131072"
[ "$CASE_RC" -eq 0 ] || fail "128 KiB sector NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_FAIL lba_format' '128 KiB sector NVMe was not rejected at LBA-format validation'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_ABSENT' '128 KiB sector NVMe should skip SimpleFS'
check_marker "$LOG" 'RBOS_L4_BOOT_OK' 'boot did not continue after 128 KiB sector rejection'
reject_marker "$LOG" 'RBOS_L5_FAIL' '128 KiB sector NVMe failed the filesystem layer'
reject_marker "$LOG" 'RBOS_L5_SELFTEST_FAIL' '128 KiB sector NVMe failed the boot selftest'

# ---------------------------------------------------------------------------
# 5. Tiny namespace: fail gracefully with depth_capacity, keep the boot alive,
#    and restore the prefilled image rather than corrupting it.
# ---------------------------------------------------------------------------
run_case tiny 4096 "" prefill
[ "$CASE_RC" -eq 0 ] || fail "tiny namespace NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_READWRITE_OK' 'tiny namespace read/write did not complete'
check_marker "$LOG" 'RBOS_L4_NVME_FAIL depth_capacity' 'tiny namespace did not fail with depth_capacity'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_ABSENT' 'tiny namespace should skip SimpleFS'
check_marker "$LOG" 'RBOS_L4_BOOT_OK' 'boot did not continue after tiny namespace selftest'
verify_region "$CASE_IMG" 0 4096 'tiny namespace selftest did not restore prefilled data'

# ---------------------------------------------------------------------------
# 5b. Zero-length namespace backing file: a valid controller with NSZE=0 must
#     be rejected as namespace_empty without exposing it to the block layer.
# ---------------------------------------------------------------------------
run_case empty 0 ""
[ "$CASE_RC" -eq 0 ] || fail "zero-length namespace NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_FAIL namespace_empty' 'zero-length NVMe namespace was not rejected cleanly'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_ABSENT' 'SimpleFS should be absent with a zero-length namespace'
check_marker "$LOG" 'RBOS_L4_BOOT_OK' 'zero-length namespace boot marker missing'
reject_marker "$LOG" 'RBOS_L5_FAIL' 'zero-length namespace failed the filesystem layer'
reject_marker "$LOG" 'RBOS_L5_SELFTEST_FAIL' 'zero-length namespace failed the boot selftest'

# ---------------------------------------------------------------------------
# 6. Empty namespace: a controller with no usable namespace must fail cleanly
#    and leave the rest of the boot intact.
# ---------------------------------------------------------------------------
run_no_namespace
[ "$CASE_RC" -eq 0 ] || fail "empty-namespace NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_FAIL no_namespace' 'empty NVMe namespace was not rejected cleanly'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_ABSENT' 'SimpleFS should be absent with an empty namespace'
check_marker "$LOG" 'RBOS_L4_BOOT_OK' 'empty-namespace boot marker missing'

# ---------------------------------------------------------------------------
# 7. No NVMe controller: the driver must be absent and boot must still finish.
# ---------------------------------------------------------------------------
run_no_nvme
[ "$CASE_RC" -eq 0 ] || fail "no-NVMe boot exited with status $CASE_RC"
LOG="$CASE_LOG"
check_marker "$LOG" 'RBOS_L4_NVME_ABSENT' 'NVMe absence was not reported'
check_marker "$LOG" 'RBOS_L4_BOOT_OK' 'no-NVMe boot marker missing'
check_marker "$LOG" 'RBOS_L5_SIMPLEFS_ABSENT' 'SimpleFS should be absent without a block device'
reject_marker "$LOG" 'RBOS_L4_NVME_FAIL' 'no-NVMe boot reported a driver failure'

echo "[PASS] nvme-disk: NVMe init, MPS/MDTS limits, MDTS chunking, PRP translation/rejection, API bounds, NSID selection, non-destructive scratch restore, queue-depth clamping, partial queues, 4-64 KiB sectors, frame-leak checks, unaligned block I/O, large SimpleFS files, empty-namespace/tiny/no-device handling verified in headless QEMU"
