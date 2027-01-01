# Shared VFS marker validation helpers for headless QEMU checks and host tests.

# Canonical success markers that legitimately contain a fail-like token.
# The exemption is restricted to these exact marker tokens at line start so
# malformed variants (for example *_FAIL_CLOSED_RELEASE_BROKEN or
# RBOS_L3_FUTEX_PI_WRITEFAIL_OK_NOTFAIL) still fail.
VFS_ALLOWED_FAIL_CLOSED_MARKERS='
RBOS_L2_MMAP_USER_FAULT_OK
RBOS_L2_MMAP_USER_FAULT_RECOVER_OK
RBOS_L3_FAULT_VICTIM_START
RBOS_L3_FUTEX_PI_WRITEFAIL_OK
RBOS_L3_SIGNAL_EFAULT_ATOMIC_OK
RBOS_L3_SIGNAL_LASTERROR_OK
RBOS_L3_USER_FAULT_TERMINATED
RBOS_L4_ELF_EXECVE_ERROR_OK
RBOS_L4_NVME_ABORT_FATAL_OK
RBOS_L4_NVME_DEPTH_ABORT_OK
RBOS_L4_NVME_LEAK_OK
RBOS_L4_NVME_NO_POST_FAIL_IO_OK
RBOS_L5_TMPFS_ACCOUNTING_FAIL_CLOSED_OK
RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK
RBOS_L5_TMPFS_REFCOUNT_FAIL_CLOSED_OK
RBOS_L5_TMPFS_REMOVE_RELEASE_FAIL_CLOSED_OK
RBOS_L5_TMPFS_ROLLBACK_FAIL_CLOSED_OK
RBOS_L5_TMPFS_RADIX_PRIMITIVE_FAIL_CLOSED_OK
RBOS_L5_TMPFS_ROLLBACK_REMOVE_FAIL_CLOSED_OK
RBOS_L5_TMPFS_ROLLBACK_FAULT_OK
RBOS_L5_TMPFS_SCRUB_CORRUPT_SAFE_OK
RBOS_L5_VFS_ROLLBACK_FAIL_CLOSED_OK
'

vfs_failure_marker_lines() {
    local log="$1"

    # Delete NULs and CR so embedded NUL/CR cannot split or hide a marker.
    # Control/punctuation separators are then ignored by the compact scan
    # below so F<NUL>AIL, FA-IL and VT/FF-split tokens cannot evade detection.
    LC_ALL=C tr -d '\000\r' <"$log" |
        VFS_ALLOWED_FAIL_CLOSED_MARKERS="$VFS_ALLOWED_FAIL_CLOSED_MARKERS" \
        awk '
          BEGIN {
            n_allowed = split(ENVIRON["VFS_ALLOWED_FAIL_CLOSED_MARKERS"],
                              allowed, /[ \t\r\n]+/)
            for (i = 1; i <= n_allowed; i++) {
              if (allowed[i] != "") {
                allow[allowed[i]] = 1
              }
            }
          }
          {
            line = $0

            # Scan every serial record, including standalone or continuation
            # failure lines that do not carry an rbos_l5_ marker prefix.

            # Only an explicitly allowlisted canonical marker may exempt its
            # own FAIL_CLOSED components.  Remove just that leading token;
            # every other token on the line is still scanned below.
            scan = line
            split(line, first, /[ \t]+/)
            if (first[1] in allow) {
              scan = substr(line, length(first[1]) + 1)
            }

            # Split on every non-alphanumeric separator (underscore, hyphen,
            # colon, equals, punctuation, whitespace) and compare
            # case-insensitively.  In addition, fold all non-alphanumerics
            # (including control characters left after tr and punctuation)
            # into one compact stream so interrupted tokens such as F<NUL>AIL,
            # FA-IL, or VT/FF-split forms cannot evade detection.
            lower = tolower(scan)
            compact = lower
            gsub(/[^a-z0-9]+/, "", compact)
            if (compact ~ /fail|error|panic|assert|corrupt|bug|leak|fatal|abort|oops|crash|warn|exception/ ||
                compact ~ /(^|[^e])fault/) {
              print line
              next
            }
            gsub(/[^a-z0-9]+/, " ", lower)
            m = split(lower, parts, /[ \t]+/)
            for (i = 1; i <= m; i++) {
              if (parts[i] == "" || parts[i] == "ok") {
                continue
              }
              if (parts[i] ~ /fail/ ||
                  parts[i] ~ /^error/ ||
                  parts[i] ~ /^panic/ ||
                  parts[i] ~ /^assert/ ||
                  parts[i] ~ /^corrupt/ ||
                  parts[i] ~ /^bug/ ||
                  parts[i] ~ /^leak/ ||
                  parts[i] ~ /^fault/ ||
                  parts[i] ~ /^fatal/ ||
                  parts[i] ~ /^abort/ ||
                  parts[i] ~ /^oops/ ||
                  parts[i] ~ /^crash/ ||
                  parts[i] ~ /^warn/ ||
                  parts[i] ~ /^exception/) {
                print line
                next
              }
            }
          }'
}

vfs_hot_path_work_valid() {
    local log="$1"

    awk '
      BEGIN {
        bounded_count = 0
        perop_count = 0
        size_count = 0
        scaling_count = 0
        total = 0
        bad = 0
      }
      /^RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK / {
        bounded_count++
        if ($0 !~ /^RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=[1-9][0-9]*$/) {
          bad = 1
        } else if (split($0, bounded, "WORK_UNITS=") == 2) {
          total = bounded[2] + 0
        } else {
          bad = 1
        }
      }
      /^RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK / {
        perop_count++
        if ($0 !~ /^RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=[1-9][0-9]* WRITE=[1-9][0-9]* TRUNC=[1-9][0-9]* UNLINK=[1-9][0-9]* RESERVE=[1-9][0-9]* UNRESERVE=[1-9][0-9]*$/) {
          bad = 1
        } else {
          sum = 0
          for (i = 2; i <= NF; i++) {
            split($i, pair, "=")
            sum += pair[2] + 0
          }
          if (sum != total) {
            bad = 1
          }
        }
      }
      /^RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK / {
        size_count++
        if ($0 !~ /^RBOS_L5_TMPFS_HOT_PATH_SIZE_INDEPENDENT_OK BYTES=65536 MAX_BYTES=1073741824 DENSE_64K=[1-9][0-9]* DENSE_1M=[1-9][0-9]* SPARSE_64K=[1-9][0-9]* SPARSE_MAX=[1-9][0-9]*$/) {
          bad = 1
        } else {
          bytes = 0
          dense_64k = 0
          dense_1m = 0
          sparse_64k = 0
          sparse_max = 0
          n = split($0, fields, /[ \t]+/)
          for (i = 2; i <= n; i++) {
            split(fields[i], pair, "=")
            if (pair[1] == "BYTES") bytes = pair[2] + 0
            else if (pair[1] == "DENSE_64K") dense_64k = pair[2] + 0
            else if (pair[1] == "DENSE_1M") dense_1m = pair[2] + 0
            else if (pair[1] == "SPARSE_64K") sparse_64k = pair[2] + 0
            else if (pair[1] == "SPARSE_MAX") sparse_max = pair[2] + 0
          }
          cap = (bytes / 4096) * 8
          if (bytes != 65536 || cap <= 0 ||
              dense_64k <= 0 || dense_64k > cap ||
              dense_1m != dense_64k ||
              sparse_64k <= 0 || sparse_64k > cap ||
              sparse_max != sparse_64k) {
            bad = 1
          }
        }
      }
      /^RBOS_L5_TMPFS_HOT_PATH_SCALING_OK / {
        scaling_count++
        if ($0 !~ /^RBOS_L5_TMPFS_HOT_PATH_SCALING_OK OPS=3 NODES=[1-9][0-9]* SIBLINGS=[1-9][0-9]* PENDING=[1-9][0-9]* READ_LOW=[1-9][0-9]* READ_NODES=[1-9][0-9]* READ_SIBLINGS=[1-9][0-9]* READ_PENDING=[1-9][0-9]* WRITE_LOW=[1-9][0-9]* WRITE_NODES=[1-9][0-9]* WRITE_SIBLINGS=[1-9][0-9]* WRITE_PENDING=[1-9][0-9]* TRUNC_LOW=[1-9][0-9]* TRUNC_NODES=[1-9][0-9]* TRUNC_SIBLINGS=[1-9][0-9]* TRUNC_PENDING=[1-9][0-9]*$/) {
          bad = 1
        } else {
          nodes = 0; siblings = 0; pending = 0
          read_low = 0; read_nodes = 0; read_siblings = 0; read_pending = 0
          write_low = 0; write_nodes = 0; write_siblings = 0; write_pending = 0
          trunc_low = 0; trunc_nodes = 0; trunc_siblings = 0; trunc_pending = 0
          n = split($0, fields, /[ \t]+/)
          for (i = 2; i <= n; i++) {
            split(fields[i], pair, "=")
            key = pair[1]; val = pair[2] + 0
            if (key == "NODES") nodes = val
            else if (key == "SIBLINGS") siblings = val
            else if (key == "PENDING") pending = val
            else if (key == "READ_LOW") read_low = val
            else if (key == "READ_NODES") read_nodes = val
            else if (key == "READ_SIBLINGS") read_siblings = val
            else if (key == "READ_PENDING") read_pending = val
            else if (key == "WRITE_LOW") write_low = val
            else if (key == "WRITE_NODES") write_nodes = val
            else if (key == "WRITE_SIBLINGS") write_siblings = val
            else if (key == "WRITE_PENDING") write_pending = val
            else if (key == "TRUNC_LOW") trunc_low = val
            else if (key == "TRUNC_NODES") trunc_nodes = val
            else if (key == "TRUNC_SIBLINGS") trunc_siblings = val
            else if (key == "TRUNC_PENDING") trunc_pending = val
          }
          if (nodes < 64 || siblings < 64 || pending < 16 ||
              read_low <= 0 || read_nodes != read_low ||
              read_siblings != read_low || read_pending != read_low ||
              write_low <= 0 || write_nodes != write_low ||
              write_siblings != write_low || write_pending != write_low ||
              trunc_low <= 0 || trunc_nodes != trunc_low ||
              trunc_siblings != trunc_low || trunc_pending != trunc_low) {
            bad = 1
          }
        }
      }
      END {
        if (bad != 0 || bounded_count != 1 || perop_count != 1 ||
            size_count != 1 || scaling_count != 1 ||
            total <= 0 || total > 256) {
          exit 1
        }
        exit 0
      }' "$log"
}
