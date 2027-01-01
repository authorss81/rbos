#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=tests/headless_qemu/vfs_checks_lib.sh
source "$ROOT/tests/headless_qemu/vfs_checks_lib.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail_host() {
    echo "[FAIL] vfs marker host test: $*" >&2
    exit 1
}

write_log() {
    local name="$1"
    shift
    printf '%s\n' "$@" >"$TMP/$name"
}

expect_failure_marker() {
    local name="$1"
    local description="$2"
    local bad

    bad="$(vfs_failure_marker_lines "$TMP/$name")"
    if [ -z "$bad" ]; then
        fail_host "$description (failure marker was not detected)"
    fi
}

expect_no_failure_marker() {
    local name="$1"
    local description="$2"
    local bad

    bad="$(vfs_failure_marker_lines "$TMP/$name")"
    if [ -n "$bad" ]; then
        fail_host "$description (unexpected failure marker: $bad)"
    fi
}

expect_hot_path_valid() {
    local name="$1"
    local description="$2"

    if ! vfs_hot_path_work_valid "$TMP/$name"; then
        fail_host "$description (valid hot-path marker rejected)"
    fi
}

expect_hot_path_invalid() {
    local name="$1"
    local description="$2"

    if vfs_hot_path_work_valid "$TMP/$name"; then
        fail_host "$description (invalid hot-path marker accepted)"
    fi
}

write_log fail_closed_ok.log \
    'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1'
expect_no_failure_marker fail_closed_ok.log \
    'FAIL_CLOSED status markers must remain allowed'

write_log ok_with_fail.log 'RBOS_L5_TMPFS_CHECK_OK FAIL'
expect_failure_marker ok_with_fail.log \
    'FAIL token on a line also containing _OK must fail'

write_log ok_with_failed.log 'RBOS_L5_TMPFS_CHECK_OK FAILED'
expect_failure_marker ok_with_failed.log \
    'FAILED token on a line also containing _OK must fail'

write_log failed_suffix.log 'RBOS_L5_TMPFS_CHECK_FAILED_OK'
expect_failure_marker failed_suffix.log \
    'FAILED marker component with _OK suffix must fail'

write_log fail_suffix.log 'RBOS_L5_FAIL reason=injected'
expect_failure_marker fail_suffix.log \
    'RBOS_L5_FAIL marker must fail'

write_log mixed_fail_closed.log 'RBOS_L5_TMPFS_CHECK_OK FAIL_CLOSED FAIL'
expect_failure_marker mixed_fail_closed.log \
    'FAIL token next to FAIL_CLOSED must still fail'

write_log ok_with_punctuated_fail.log 'RBOS_L5_TMPFS_CHECK_OK work=1 FAIL!'
expect_failure_marker ok_with_punctuated_fail.log \
    'punctuated FAIL token on a line also containing _OK must fail'

write_log ok_with_key_fail.log 'RBOS_L5_TMPFS_CHECK_OK RESULT=FAIL'
expect_failure_marker ok_with_key_fail.log \
    'key=FAIL value must fail even on a line containing _OK'

write_log ok_with_colon_fail.log 'RBOS_L5_TMPFS_CHECK_OK ERR:FAIL'
expect_failure_marker ok_with_colon_fail.log \
    'colon-delimited ERR:FAIL must fail'

write_log ok_with_hyphen_fail.log 'RBOS_L5_TMPFS_CHECK_OK FAIL-ENOSPC'
expect_failure_marker ok_with_hyphen_fail.log \
    'hyphen-delimited FAIL-ENOSPC must fail'

write_log prefixed_fail.log 'prefix RBOS_L5_FAIL reason=injected'
expect_failure_marker prefixed_fail.log \
    'prefixed RBOS_L5 marker must be scanned independently of line start'

write_log mixed_case_failure.log 'RBOS_L5_TMPFS_CHECK_OK result=Fail'
expect_failure_marker mixed_case_failure.log \
    'mixed-case failure value must fail'

write_log mixed_case_failed.log 'RBOS_L5_TMPFS_CHECK_OK status=fAiLeD'
expect_failure_marker mixed_case_failed.log \
    'mixed-case FAILED value must fail'

write_log malformed_fail_closed.log 'RBOS_L5_TMPFS_FAIL_CLOSED_RELEASE_BROKEN'
expect_failure_marker malformed_fail_closed.log \
    'FAIL_CLOSED exemption must not allow unlisted variants'

write_log bare_fail_closed.log 'RBOS_L5_TMPFS_FAIL_CLOSED'
expect_failure_marker bare_fail_closed.log \
    'bare FAIL_CLOSED marker must not be exempted'

write_log prefixed_allowed_fail_closed.log \
    'prefix RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1'
expect_failure_marker prefixed_allowed_fail_closed.log \
    'prefixed FAIL_CLOSED marker must not receive the canonical exemption'

write_log allowed_fail_closed_extra_fail.log \
    'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1 result=Fail'
expect_failure_marker allowed_fail_closed_extra_fail.log \
    'failure value next to an allowlisted FAIL_CLOSED marker must still fail'

printf 'RBOS_L5_TMPFS_CHECK_OK FAIL\r\n' >"$TMP/crlf_fail.log"
expect_failure_marker crlf_fail.log \
    'CRLF-terminated failure marker must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK\000RESULT=FAIL\n' >"$TMP/nul_fail.log"
expect_failure_marker nul_fail.log \
    'NUL-separated failure value must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK F\000AIL\n' >"$TMP/nul_split_fail.log"
expect_failure_marker nul_split_fail.log \
    'NUL-split failure token must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK FA-IL\n' >"$TMP/hyphen_split_fail.log"
expect_failure_marker hyphen_split_fail.log \
    'hyphen-split failure token must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK FA\vIL\n' >"$TMP/vt_split_fail.log"
expect_failure_marker vt_split_fail.log \
    'VT-split failure token must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK FA\fIL\n' >"$TMP/ff_split_fail.log"
expect_failure_marker ff_split_fail.log \
    'FF-split failure token must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK ER.ROR\n' >"$TMP/punct_split_error.log"
expect_failure_marker punct_split_error.log \
    'punctuation-split error token must fail'

printf 'prefix\000RBOS_L5_FAIL reason=injected\n' >"$TMP/nul_prefixed_fail.log"
expect_failure_marker nul_prefixed_fail.log \
    'NUL-prefixed RBOS_L5 failure marker must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK\r\n' >"$TMP/crlf_ok.log"
expect_no_failure_marker crlf_ok.log \
    'CRLF-terminated success marker must remain accepted'

write_log embedded_notfail.log 'RBOS_L5_TMPFS_CHECK_OK RESULT=NOTFAIL'
expect_failure_marker embedded_notfail.log \
    'embedded NOTFAIL token must fail'

write_log embedded_okfail.log 'RBOS_L5_TMPFS_CHECK_OK OKFAIL'
expect_failure_marker embedded_okfail.log \
    'embedded OKFAIL token must fail'

write_log embedded_prefail.log 'RBOS_L5_TMPFS_CHECK_OK prefail'
expect_failure_marker embedded_prefail.log \
    'prefixed prefail token must fail'

write_log embedded_xfail.log 'RESULT=prefailed'
expect_failure_marker embedded_xfail.log \
    'token containing fail anywhere must fail'

write_log embedded_can_fail_suffix.log 'RBOS_L5_TMPFS_CHECK_OK not_fail_ok'
expect_failure_marker embedded_can_fail_suffix.log \
    'delimited fail component with suffix must fail'

write_log allowlisted_suffix_fail.log \
    'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK_NOTFAIL CHILD_CLEANED=1 STATE_FREED=1'
expect_failure_marker allowlisted_suffix_fail.log \
    'allowlist exemption must require the exact marker token'

HOT_PATH_SCALING_VALID='RBOS_L5_TMPFS_HOT_PATH_SCALING_OK OPS=3 NODES=129 SIBLINGS=128 PENDING=32 READ_LOW=10 READ_NODES=10 READ_SIBLINGS=10 READ_PENDING=10 WRITE_LOW=11 WRITE_NODES=11 WRITE_SIBLINGS=11 WRITE_PENDING=11 TRUNC_LOW=12 TRUNC_NODES=12 TRUNC_SIBLINGS=12 TRUNC_PENDING=12'

write_log hot_path_valid.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49' \
    "$HOT_PATH_SCALING_VALID"
expect_hot_path_valid hot_path_valid.log \
    'nonzero bounded and per-operation work counts must pass'

write_log hot_path_zero_total.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=0' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_zero_total.log \
    'WORK_UNITS=0 must fail'

write_log hot_path_zero_padded.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=00' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_zero_padded.log \
    'zero-padded WORK_UNITS=00 must fail'

write_log hot_path_zero_op.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=8' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=0 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_zero_op.log \
    'a zero per-operation work count must fail'

write_log hot_path_missing_op.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_missing_op.log \
    'a missing per-operation marker must fail'

write_log hot_path_mismatch.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=10' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_mismatch.log \
    'a total that disagrees with per-operation counts must fail'

write_log hot_path_over_limit.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=257' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=251 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_over_limit.log \
    'work counts above the bounded limit must fail'

write_log hot_path_size_missing.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2'
expect_hot_path_invalid hot_path_size_missing.log \
    'a missing size-independent hot-path marker must fail'

write_log hot_path_size_growth.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=65 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_size_growth.log \
    'size-dependent dense read work must fail'

write_log hot_path_size_sparse_growth.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=50'
expect_hot_path_invalid hot_path_size_sparse_growth.log \
    'size-dependent sparse read work must fail'

write_log hot_path_size_over_cap.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=129 DENSE_1M=129 SPARSE_64K=49 SPARSE_MAX=49' \
    "$HOT_PATH_SCALING_VALID"
expect_hot_path_invalid hot_path_size_over_cap.log \
    'read work above the per-64KiB cap must fail'

write_log hot_path_scaling_growth.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49' \
    'RBOS_L5_TMPFS_HOT_PATH_SCALING_OK OPS=3 NODES=129 SIBLINGS=128 PENDING=32 READ_LOW=10 READ_NODES=11 READ_SIBLINGS=10 READ_PENDING=10 WRITE_LOW=11 WRITE_NODES=11 WRITE_SIBLINGS=11 WRITE_PENDING=11 TRUNC_LOW=12 TRUNC_NODES=12 TRUNC_SIBLINGS=12 TRUNC_PENDING=12'
expect_hot_path_invalid hot_path_scaling_growth.log \
    'hot-path work growing with node count must fail'

write_log hot_path_scaling_missing.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49'
expect_hot_path_invalid hot_path_scaling_missing.log \
    'missing scaling coverage marker must fail'

write_log hot_path_scaling_small_mount.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2' \
    'RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=64 DENSE_1M=64 SPARSE_64K=49 SPARSE_MAX=49' \
    'RBOS_L5_TMPFS_HOT_PATH_SCALING_OK OPS=3 NODES=8 SIBLINGS=128 PENDING=32 READ_LOW=10 READ_NODES=10 READ_SIBLINGS=10 READ_PENDING=10 WRITE_LOW=11 WRITE_NODES=11 WRITE_SIBLINGS=11 WRITE_PENDING=11 TRUNC_LOW=12 TRUNC_NODES=12 TRUNC_SIBLINGS=12 TRUNC_PENDING=12'
expect_hot_path_invalid hot_path_scaling_small_mount.log \
    'scaling marker without a high-node mount must fail'


write_log multiline_standalone_fail.log \
    'RBOS_L5_TMPFS_CHECK_OK' \
    'RESULT=FAIL'
expect_failure_marker multiline_standalone_fail.log \
    'standalone continuation failure line without rbos_l5 prefix must fail'

write_log multiline_fail_closed.log \
    'RBOS_L5_TMPFS_CHECK_OK' \
    'FAIL_CLOSED'
expect_failure_marker multiline_fail_closed.log \
    'continuation FAIL_CLOSED token without allowlisted prefix must fail'

write_log standalone_fail.log 'prefix FAIL'
expect_failure_marker standalone_fail.log \
    'standalone failure token without rbos_l5 prefix must fail'

write_log allowed_then_continuation_fail.log \
    'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1' \
    'RESULT=FAIL'
expect_failure_marker allowed_then_continuation_fail.log \
    'continuation failure after an allowlisted line must fail'

write_log ok_with_error.log 'RBOS_L5_TMPFS_CHECK_OK ERROR'
expect_failure_marker ok_with_error.log \
    'ERROR token on a line containing _OK must fail'

write_log ok_with_panic.log 'RBOS_L5_TMPFS_CHECK_OK PANIC: kernel halted'
expect_failure_marker ok_with_panic.log \
    'PANIC token must fail even with an _OK marker on the same line'

write_log ok_with_assert.log 'RBOS_L5_TMPFS_CHECK_OK ASSERT failed'
expect_failure_marker ok_with_assert.log \
    'ASSERT token must fail even with an _OK marker on the same line'

write_log ok_with_corrupt.log 'RBOS_L5_TMPFS_CHECK_OK CORRUPT tree'
expect_failure_marker ok_with_corrupt.log \
    'CORRUPT token must fail even with an _OK marker on the same line'

write_log ok_with_bug.log 'RBOS_L5_TMPFS_CHECK_OK BUG detected'
expect_failure_marker ok_with_bug.log \
    'BUG token must fail even with an _OK marker on the same line'

write_log ok_with_leak.log 'RBOS_L5_TMPFS_CHECK_OK LEAK detected'
expect_failure_marker ok_with_leak.log \
    'LEAK token must fail even with an _OK marker on the same line'

write_log ok_with_kernel_error_key.log 'RBOS_L5_TMPFS_CHECK_OK kernel_error=1'
expect_failure_marker ok_with_kernel_error_key.log \
    'underscore-delimited error key must fail on an _OK line'

write_log ok_with_mixed_case_faults.log \
    'RBOS_L5_TMPFS_CHECK_OK mixed=Error result=CorruptedException state=panic'
expect_failure_marker ok_with_mixed_case_faults.log \
    'mixed-case non-fail fault terms must be rejected'

write_log allowed_fault_marks.log \
    'RBOS_L5_TMPFS_ROLLBACK_FAULT_OK' \
    'RBOS_L5_TMPFS_SCRUB_CORRUPT_SAFE_OK' \
    'RBOS_L4_NVME_LEAK_OK' \
    'RBOS_L3_SIGNAL_LASTERROR_OK'
expect_no_failure_marker allowed_fault_marks.log \
    'explicit canonical success markers containing fault words must be allowed'

write_log allowlisted_plus_error.log \
    'RBOS_L5_TMPFS_ROLLBACK_FAULT_OK ERROR'
expect_failure_marker allowlisted_plus_error.log \
    'fault word outside an allowlisted canonical marker must still fail'

write_log allowlisted_fault_variant.log 'RBOS_L5_TMPFS_ROLLBACK_FAULT_OK_NOTREAL'
expect_failure_marker allowlisted_fault_variant.log \
    'allowlist exemption must require the exact canonical marker token'

write_log efault_attribute.log 'RBOS_L3_SIGNAL_LIMITS_OK NULL=1 OVERFLOW=1 EFAULT=1'
expect_no_failure_marker efault_attribute.log \
    'EFAULT attribute tokens are not fault markers'

write_log plain_boot.log 'boot: ok' 'no issue here'
expect_no_failure_marker plain_boot.log \
    'non-failure boot records must remain accepted'

echo "[PASS] vfs marker host tests: failure markers are scanned across _OK lines, non-fail fault terms are rejected, and hot-path work counts must be nonzero"
