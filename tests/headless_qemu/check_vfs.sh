#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

# shellcheck source=tests/headless_qemu/vfs_checks_lib.sh
source "$ROOT/tests/headless_qemu/vfs_checks_lib.sh"

bash "$ROOT/tests/headless_qemu/check_vfs_markers.sh"
VFS_TABLE_MARKER="$(python3 "$ROOT/tests/headless_qemu/vfs_path_oracle.py" --print-table-marker)"
python3 "$ROOT/tests/headless_qemu/vfs_path_oracle.py"

command -v qemu-system-x86_64 >/dev/null 2>&1 || {
    echo "[FAIL] qemu-system-x86_64 not found on PATH" >&2
    exit 1
}

TMP="$(mktemp -d)"
DISK="$TMP/disk.img"
DISK_PROD="$TMP/disk-prod.img"
LOG1="$TMP/hooks-fresh.log"
LOG2="$TMP/hooks-remount.log"
LOG3="$TMP/production-fresh.log"
ISO_HOOKS="$TMP/rbos-hooks.iso"
ISO_PROD="$TMP/rbos-production.iso"
trap 'rm -rf "$TMP"' EXIT

make TMPFS_TEST_HOOKS=1 iso
python3 "$ROOT/tests/headless_qemu/vfs_path_oracle.py" --check-disassembly \
    build/kernel/fs/tmpfs.o
cp rbos.iso "$ISO_HOOKS"
make production-iso
python3 "$ROOT/tests/headless_qemu/vfs_path_oracle.py" --check-disassembly \
    build/kernel/fs/tmpfs.o
cp rbos.iso "$ISO_PROD"

if nm -g --defined-only build/kernel/fs/tmpfs.o \
    build/kernel/fs/fs_selftest.o | grep -q 'tmpfs_test_'; then
    echo "[FAIL] production kernel objects expose tmpfs_test_ symbols" >&2
    exit 1
fi
if nm -u build/kernel/fs/tmpfs.o \
    build/kernel/fs/fs_selftest.o | grep -q 'tmpfs_test_'; then
    echo "[FAIL] production kernel objects reference tmpfs_test_ symbols" >&2
    exit 1
fi

truncate -s 1M "$DISK"
truncate -s 1M "$DISK_PROD"

fail_log() {
    local log="$1"
    shift
    echo "[FAIL] $*" >&2
    cat "$log" >&2
    exit 1
}

run_boot() {
    local iso="$1"
    local disk="$2"
    local log="$3"
    local rc

    set +e
    timeout 60 qemu-system-x86_64 -smp 2 -cdrom "$iso" -serial stdio \
        -display none -no-reboot \
        -drive file="$disk",if=none,id=rbd0,format=raw \
        -device virtio-blk-pci,drive=rbd0 \
        -device virtio-rng-pci >"$log" 2>&1
    rc=$?
    set -e

    if [ "$rc" -ne 0 ]; then
        fail_log "$log" "QEMU exited with status $rc (expected clean ACPI poweroff)"
    fi

    # Normalize serial CRLF line endings so anchored assertions are exact.
    tr -d '\r' <"$log" >"$log.clean"
    mv "$log.clean" "$log"
}

require_exact() {
    local log="$1"
    local marker="$2"
    local description="$3"

    if ! grep -Fxq -- "$marker" "$log"; then
        fail_log "$log" "$description (exact line missing: $marker)"
    fi
}

require_regex() {
    local log="$1"
    local pattern="$2"
    local description="$3"

    if ! grep -Eq -- "$pattern" "$log"; then
        fail_log "$log" "$description (anchored pattern missing: $pattern)"
    fi
}

forbid_marker() {
    local log="$1"
    local marker="$2"
    local description="$3"

    if grep -Fq -- "$marker" "$log"; then
        fail_log "$log" "$description ($marker present)"
    fi
}

forbid_failure_markers() {
    local log="$1"
    local bad

    bad="$(vfs_failure_marker_lines "$log")"
    if [ -n "$bad" ]; then
        fail_log "$log" "Failure marker emitted: $bad"
    fi
}

check_common_boot() {
    local log="$1"
    local profile="$2"
    local expected_checks

    if [ "$profile" = "hooks" ]; then
        expected_checks=98
    elif [ "$profile" = "production" ]; then
        expected_checks=83
    else
        fail_log "$log" "unknown boot profile: $profile"
    fi

    require_exact "$log" 'RBOS_L1_SMP_BOOT_OK CPUS=2 ONLINE=2' 'SMP two-core boot marker missing'
    require_exact "$log" 'RBOS_L5_TMPFS_VFS_SMP_OK CPUS=2' 'SMP concurrent lookup-vs-unlink race check did not run on two CPUs'
    require_exact "$log" "RBOS_L5_TMPFS_VFS_HARDENING_OK CHECKS=$expected_checks" 'TmpFS/VFS hardening assertion count mismatch'
    require_exact "$log" 'RBOS_L5_TMPFS_SCRUB_UAF_GUARD_OK STATE_FREED=1 FSDATA_CLEARED=1' 'Kernel tmpfs scrub overlap/UAF guard failed'
    require_exact "$log" 'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1' 'Kernel tmpfs fail-closed release magic=0 cleanup failed'
    require_exact "$log" 'RBOS_L5_VFS_MOUNTPOINT_UNLINK_GUARD_OK UNLINK_REJECT=1 PERM_REJECT=1' 'Kernel VFS mountpoint unlink/permission guard failed'
    require_exact "$log" 'RBOS_L5_TMPFS_DEEP_TREE_ITERATIVE_OK DEPTH=128 REJECT_DEPTH=129' 'Kernel tmpfs deep-tree iterative stack guard failed'
    require_exact "$log" 'RBOS_L5_TMPFS_DETACHED_OVERLAP_OK' 'Kernel tmpfs detached/tree overlap validation check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_FORGED_FILE_PRIVATE_OK' 'Kernel tmpfs forged non-empty file without inode check failed'
    require_exact "$log" 'RBOS_L5_VFS_READ_UNCHECKED_BOUNDS_OK' 'Kernel VFS unchecked-read size/capacity bounds check failed'
    require_exact "$log" 'RBOS_L5_VFS_ALIAS_SNAPSHOT_OK' 'Kernel VFS read/write alias snapshot check failed'
    require_exact "$log" 'RBOS_L5_VFS_ZERO_REF_TEARDOWN_OK' 'Kernel VFS zero-ref teardown leak check failed'
    require_exact "$log" 'RBOS_L5_VFS_ROLLBACK_FAIL_CLOSED_OK' 'Kernel VFS rollback failure fail-closed check failed'
    if [ "$profile" = "hooks" ]; then
        if ! vfs_hot_path_work_valid "$log"; then
            fail_log "$log" "Kernel tmpfs hot-path bounded/per-operation work evidence missing or invalid (zero work counts are rejected)"
        fi
    else
        forbid_marker "$log" 'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK' 'Production ISO unexpectedly ran test-hook hot-path checks'
        forbid_marker "$log" 'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK' 'Production ISO unexpectedly emitted test-hook hot-path markers'
        forbid_marker "$log" 'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK' 'Production ISO unexpectedly emitted test-hook hot-path size markers'
        forbid_marker "$log" 'RBOS_L5_TMPFS_HOT_PATH_SCALING_OK' 'Production ISO unexpectedly emitted test-hook hot-path scaling markers'
        forbid_marker "$log" 'RBOS_L5_TMPFS_UNALIGNED_MAXIO_OK' 'Production ISO unexpectedly emitted unaligned max-IO hook marker'
        forbid_marker "$log" 'RBOS_L5_TMPFS_COLLIDING_NAMES_OK' 'Production ISO unexpectedly emitted colliding-name hook marker'
    fi
    require_exact "$log" 'RBOS_L5_VFS_MOUNT_LOOKUP_BOUNDARY_OK' 'Kernel VFS lookup mount-boundary .. check failed'
    require_exact "$log" 'RBOS_L5_VFS_UNICODE_CANONICAL_ALIAS_OK' 'Kernel VFS Unicode canonical alias check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_CROSS_LINKED_INODE_RELEASE_OK' 'Kernel tmpfs cross-linked inode release check failed'
    if [ "$profile" = "hooks" ]; then
        require_exact "$log" 'RBOS_L5_TMPFS_ROLLBACK_REMOVE_FAIL_CLOSED_OK' 'Kernel tmpfs rollback removal failure check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_SIBLING_LINEAR_OK CHILDREN=128' 'Kernel tmpfs sibling duplicate validation linearity check failed'
        require_regex "$log" '^RBOS_L5_TMPFS_HOT_PATH_SCALING_OK OPS=3 NODES=130 SIBLINGS=129 PENDING=32 READ_LOW=[1-9][0-9]* READ_NODES=[1-9][0-9]* READ_SIBLINGS=[1-9][0-9]* READ_PENDING=[1-9][0-9]* WRITE_LOW=[1-9][0-9]* WRITE_NODES=[1-9][0-9]* WRITE_SIBLINGS=[1-9][0-9]* WRITE_PENDING=[1-9][0-9]* TRUNC_LOW=[1-9][0-9]* TRUNC_NODES=[1-9][0-9]* TRUNC_SIBLINGS=[1-9][0-9]* TRUNC_PENDING=[1-9][0-9]*$' 'Kernel tmpfs hot-path scaling independence marker missing or malformed'
        require_exact "$log" 'RBOS_L5_TMPFS_UNALIGNED_MAXIO_OK' 'Kernel tmpfs unaligned max-IO 17-block boundary check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_COLLIDING_NAMES_OK' 'Kernel tmpfs keyed-hash colliding-name validation check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_ROLLBACK_PROVISIONAL_INODE_OK' 'Kernel tmpfs provisional inode rollback cleanup check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_RADIX_PRIMITIVE_FAIL_CLOSED_OK' 'Kernel tmpfs radix primitive extent cap/fail-closed check failed'
    else
        forbid_marker "$log" 'RBOS_L5_TMPFS_ROLLBACK_REMOVE_FAIL_CLOSED_OK' 'Production ISO unexpectedly ran rollback-remove fault injection'
        forbid_marker "$log" 'RBOS_L5_TMPFS_ROLLBACK_PROVISIONAL_INODE_OK' 'Production ISO unexpectedly ran provisional-inode fault injection'
        forbid_marker "$log" 'RBOS_L5_TMPFS_RADIX_PRIMITIVE_FAIL_CLOSED_OK' 'Production ISO unexpectedly ran radix primitive test hooks'
    fi
    require_exact "$log" 'RBOS_L5_TMPFS_REGISTRY_TAG_SECRET_OK' 'Kernel tmpfs registry tag per-mount secret check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_EXTENT_LIMIT_BOUNDARY_OK' 'Kernel tmpfs extent limit boundary check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_REMOVE_DETACHED_REJECT_OK' 'Kernel tmpfs detached-node remove rejection check failed'
    if [ "$profile" = "hooks" ]; then
        require_exact "$log" 'RBOS_L5_TMPFS_SHRINK_REPLACE_ROLLBACK_OK' 'Kernel tmpfs shrink replacement rollback check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_BUFFER_ALIAS_REJECT_OK' 'Kernel tmpfs buffer alias rejection check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_CROSS_OBJECT_ALIAS_REJECT_OK' 'Kernel tmpfs cross-object/foreign-block alias rejection check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_OUT_PARAM_ALIAS_REJECT_OK' 'Kernel tmpfs out-parameter alias rejection check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_QUOTA_UNDERFLOW_QUARANTINE_OK' 'Kernel tmpfs quota underflow fail-closed check failed'
        require_exact "$log" 'RBOS_L5_TMPFS_STATE_KEY_WIPE_OK' 'Kernel tmpfs state key wipe check failed'
    else
        forbid_marker "$log" 'RBOS_L5_TMPFS_SHRINK_REPLACE_ROLLBACK_OK' 'Production ISO unexpectedly ran shrink rollback fault injection'
        forbid_marker "$log" 'RBOS_L5_TMPFS_BUFFER_ALIAS_REJECT_OK' 'Production ISO unexpectedly ran tmpfs buffer alias hook test'
        forbid_marker "$log" 'RBOS_L5_TMPFS_CROSS_OBJECT_ALIAS_REJECT_OK' 'Production ISO unexpectedly ran tmpfs cross-object alias hook test'
        forbid_marker "$log" 'RBOS_L5_TMPFS_OUT_PARAM_ALIAS_REJECT_OK' 'Production ISO unexpectedly ran tmpfs out-parameter alias hook test'
        forbid_marker "$log" 'RBOS_L5_TMPFS_QUOTA_UNDERFLOW_QUARANTINE_OK' 'Production ISO unexpectedly ran quota underflow hook test'
        forbid_marker "$log" 'RBOS_L5_TMPFS_STATE_KEY_WIPE_OK' 'Production ISO unexpectedly ran state key wipe hook test'
    fi
    require_exact "$log" 'RBOS_L5_VFS_REFCOUNT_SATURATION_OK' 'VFS refcount saturation checks failed'
    require_exact "$log" 'RBOS_L5_VFS_NAME_BOUNDS_UNICODE_OK' 'VFS name bounds and Unicode canonicalization checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_TX_RETAIN_ROLLBACK_OK' 'TmpFS transactional retain/create rollback checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_LARGE_STATE_VALIDATION_OK' 'TmpFS large-state full validation checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_STATE_MAGIC_RETAIN_OK' 'Kernel tmpfs state magic/duplicate-retain checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_ROLLBACK_FAULT_OK' 'Kernel tmpfs multi-block write rollback fault-injection checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_OVER128_FULL_VALIDATION_OK' 'Kernel tmpfs >128-node full validation check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_CROSS_MOUNT_OWNERSHIP_OK' 'Kernel tmpfs cross-mount ownership confusion check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_CROSS_OWNER_BLOCK_OK' 'Kernel tmpfs cross-inode block ownership check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_SCRUB_CORRUPT_SAFE_OK' 'Kernel tmpfs corrupt scrub-loop preflight check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_FORGED_NAME_TARGET_OK' 'Kernel tmpfs forged node/device name validation check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_DUPLICATE_SIBLING_REJECT_OK' 'Kernel tmpfs duplicate sibling-name tree rejection check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_DEV_TARGET_VALIDATION_OK' 'Kernel tmpfs device target/dev_expose validation check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_UNRESERVE_STRICT_REJECT_OK' 'Kernel tmpfs strict node unreserve validation check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_RELEASE_QUARANTINE_ACCOUNTING_OK' 'Kernel tmpfs release quarantine accounting-evidence check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_RELEASE_CHAIN_QUARANTINE_OK' 'Kernel tmpfs release-chain corruption quarantine/cleanup check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_TRUNCATE_SPARSE_OOM_OK' 'Kernel tmpfs sparse truncate OOM atomicity check failed'
    require_exact "$log" 'RBOS_L5_TMPFS_WRITE_HIDDEN_TREE_REJECT_OK' 'Kernel tmpfs write hidden-tree validation check failed'
    require_exact "$log" 'RBOS_L5_VFS_PATH_EDGE_OK' 'Kernel VFS path edge-case checks failed'
    require_exact "$log" "$VFS_TABLE_MARKER" 'Kernel VFS table runtime row/checksum evidence mismatch'
    require_exact "$log" 'RBOS_L5_VFS_UTF8_EDGE_OK' 'Kernel VFS UTF-8 control rejection checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_ROOT_PREV_AUTH_OK' 'Kernel tmpfs root_prev tag/quota validation check failed'
    require_exact "$log" 'RBOS_L5_VFS_ALIAS_EDGE_OK' 'Kernel VFS alias/duplicate mount rejection checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_TREE_REJECT_OK' 'Kernel tmpfs corrupt inode/radix tree checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_ACCOUNTING_FAIL_CLOSED_OK' 'Kernel tmpfs accounting fail-closed checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_REMOVE_RELEASE_FAIL_CLOSED_OK' 'Kernel tmpfs remove/release fail-closed checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_REFCOUNT_FAIL_CLOSED_OK' 'Kernel tmpfs refcount undercount fail-closed checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_REGISTERED_RELEASE_CLEANUP_OK' 'Kernel tmpfs registered malformed-node release cleanup checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_DEVICE_SEMANTICS_OK' 'Kernel tmpfs device-node zero-accounting checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_SIBLING_DEPTH_OK' 'Kernel tmpfs bounded sibling-chain validation checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_EXACT_ACCOUNTING_OK' 'Kernel tmpfs exact multi-node accounting checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_LIMIT_PARITY_OK' 'Kernel tmpfs C limit parity checks failed'
    require_exact "$log" 'RBOS_L5_VFS_PATHS_OK' 'VFS strict path validation checks failed'
    require_exact "$log" 'RBOS_L5_TMPFS_ADVERSARIAL_OK' 'TmpFS adversarial quota/reclamation/fd checks failed'
    forbid_marker "$log" 'RBOS_L5_FAIL' 'Layer 5 self-test reported a failure'
    forbid_marker "$log" 'RBOS_L5_SELFTEST_FAIL' 'Layer 5 self-test failed'
    forbid_marker "$log" 'RBOS_L1_SMP_FAIL' 'SMP bring-up reported a failure'
    forbid_marker "$log" 'RBOS_L1_SMP_SKIP' 'SMP bring-up was skipped'
    forbid_failure_markers "$log"
}

check_first_boot() {
    local log="$1"
    local profile="$2"

    require_regex "$log" '^RBOS_L5_RAMFS_OK SIZE=[0-9a-f]+ FILES=2$' 'RAMFS create/write/read failed'
    require_exact "$log" 'RBOS_L5_TMPFS_SUFFIX_OK SIZE=6' 'TmpFS fd write did not preserve suffix'
    require_exact "$log" 'RBOS_L5_TMPFS_QUOTA_OK BYTES=8 MAX=8' 'TmpFS quota accounting failed'
    require_exact "$log" 'RBOS_L5_TMPFS_EOF_OK SIZE=5' 'TmpFS fd write did not zero-fill past EOF'
    require_exact "$log" 'RBOS_L5_TMPFS_UNLINK_OK BYTES=0' 'TmpFS unlink did not reclaim quota'
    require_exact "$log" 'RBOS_L5_TMPFS_OK' 'TmpFS layer did not complete'
    require_exact "$log" 'RBOS_L5_VFS_MOUNT_REPLACE_OK' 'VFS descendant mount preservation checks failed'
    require_exact "$log" 'RBOS_L5_DEVFS_MODE_OK' 'DevFS mode permission checks failed'
    require_exact "$log" 'RBOS_L5_DEVFS_OK NODES=4' 'DevFS device nodes were not mounted'
    require_regex "$log" '^RBOS_L5_VFS_MOUNT_OK MOUNTS=[0-9a-f]+$' 'VFS mount layer did not register mounts'
    require_exact "$log" 'RBOS_L5_TARFS_LIST_OK COUNT=7' 'TarFS listing failed'
    require_exact "$log" 'RBOS_L5_TARFS_ENTRY /etc/motd TYPE=2 SIZE=20' 'TarFS listing did not include /etc/motd'
    require_regex "$log" '^RBOS_L5_TARFS_READ_OK PATH=/etc/motd SIZE=20 CHECKSUM=[0-9a-f]+$' 'TarFS file read failed'
    require_exact "$log" 'RBOS_L5_TARFS_OK FILES=7' 'TarFS initrd loader failed'
    require_exact "$log" 'RBOS_L5_SIMPLEFS_FORMAT_OK' 'SimpleFS did not format a blank disk'
    require_exact "$log" 'RBOS_L5_SIMPLEFS_WRITE_OK SIZE=24' 'SimpleFS file write failed'
    require_regex "$log" '^RBOS_L5_SIMPLEFS_READ_OK SIZE=24 CHECKSUM=[0-9a-f]+$' 'SimpleFS file read failed'
    require_exact "$log" 'RBOS_L5_SIMPLEFS_LIST_OK ENTRIES=2' 'SimpleFS directory listing failed'
    require_exact "$log" 'RBOS_L5_SIMPLEFS_OK FRESH=1' 'SimpleFS fresh mount marker missing'
    require_exact "$log" 'RBOS_L5_BOOT_OK' 'Layer 5 boot marker missing'
    check_common_boot "$log" "$profile"
}

run_boot "$ISO_HOOKS" "$DISK" "$LOG1"
check_first_boot "$LOG1" hooks

run_boot "$ISO_HOOKS" "$DISK" "$LOG2"

require_exact "$LOG2" 'RBOS_L5_SIMPLEFS_REMOUNT_OK' 'SimpleFS did not remount an existing filesystem'
require_regex "$LOG2" '^RBOS_L5_SIMPLEFS_PERSIST_OK SIZE=24 CHECKSUM=[0-9a-f]+$' 'SimpleFS file did not persist across reboot'
require_exact "$LOG2" 'RBOS_L5_SIMPLEFS_WRITE_OK SIZE=24' 'SimpleFS rewrite after remount failed'
require_regex "$LOG2" '^RBOS_L5_SIMPLEFS_READ_OK SIZE=24 CHECKSUM=[0-9a-f]+$' 'SimpleFS read after remount failed'
require_exact "$LOG2" 'RBOS_L5_SIMPLEFS_OK FRESH=0' 'SimpleFS remount marker missing'
require_exact "$LOG2" 'RBOS_L5_BOOT_OK' 'Layer 5 boot marker missing on reboot'
check_common_boot "$LOG2" hooks

run_boot "$ISO_PROD" "$DISK_PROD" "$LOG3"
check_first_boot "$LOG3" production

echo "[PASS] vfs-storage: VFS mount layer, RAMFS, TmpFS, DevFS, TarFS listing, SMP concurrent lookup/unlink hardening, persistent SimpleFS, and hooks-disabled production ISO verified in headless QEMU"
