# PS/2 Keyboard Read Gate and Lifecycle Contract (rbos-030)

Fresh/uninitialized keyboards keep the legacy pure-driver contract: decoding,
delivery, IRQ servicing, and character/line reads operate on directly created
`keyboard_new()` drivers in both scancode sets without requiring a prior
`keyboard_init`. Mirrored/queued byte paths are bounded by the inbox, queue,
event, typed, and name-table caps.

Explicit failure state is still fail-closed. A keyboard with `failed_closed`
set (including truthy `"yes"`/`1` forms) or an invalid scancode set rejects
decode, delivery, IRQ servicing, and reads with `fail_closed`,
`bad_scancode_set`, or the recorded closed reason, discarding/accounting queued
and buffered bytes. A disabled controller rejects delivery and IRQ service with
`keyboard_disabled` before the closed-state check; a closed keyboard whose
controller is still enabled reports `fail_closed`. Malformed or wrong-kind
keyboard/machine shapes (`nothing`, lists, scalars, wrong `kind`, or a
malformed nested keyboard) fail closed with `bad_state` / `bad_machine_state`
instead of fabricating a fresh driver. A keyboard that claims an initialized
lifecycle (`init`, `attested`, `self_test`, `interface_ok`, `init_reason`, or
`attest_token`) must pass the init/attestation gate on decode, delivery, IRQ
service, and byte sends; tampered or stale attestation tokens are rejected as
`bad_state`. Otherwise corrupted field containers are normalized
deterministically, missing optional tables/controllers default to fresh ones,
and `keyboard_init` can recover from `bad_keyboard_state`,
`bad_controller_state`, and `bad_name_table` fail-closed states.

`keyboard_read_char` consumes one UTF-8 code point from an entry and preserves
the remaining bytes without loss. Entries that normalize to the empty string
(for example control-only input) are consumed with `ok: no` and reason
`empty_entry`, matching `pk_queue_entry_clean("")`; their dropped bytes were
already accounted during normalization. `keyboard_read_line` returns bounded
lines by byte length, preserves the trailing `\n`, rejects partial lines with
`partial`, and returns `truncated: yes` whenever an entry/line cap or malformed
entry dropped bytes. `keyboard_init` runs controller self-test, interface test,
config sanitization, and the device Set 2/enable-scanning handshake; any
failure locks the controller and records a bounded `init_reason`.

Module helpers (`pk_*`, `controller_new`, `keyboard_new`, `new_controller`,
`ps2_new`, `new_keyboard`) are module-public only because the simulator module
scope has no `private` visibility; callers should treat `pk_*` as internal
implementation detail and prefer `controller_new` / `keyboard_new` aliases.

## Hardening invariants

- `pk_controller_copy` and `pk_keyboard_copy` (and the stats clone helpers
  `pk_clone_controller_stats` / `pk_clone_keyboard_stats`) deep-copy mutable
  list fields (`out`, `response_flags`, name tables, `inbox`, `events`,
  `queue`, `pause_*`, `pressed`) while preserving malformed raw values so
  sanitizers can count them.
- Controller config and AUX state stay consistent: `write_config` derives
  `aux_enabled` from config bit 1 (AUX interrupt) clear of bit 2 (AUX clock
  disable), `pk_controller_sane` reconciles both directions, and
  `pk_controller_fast_ok` rejects config/AUX drift.
- `pk_normalize_flag` fails closed: only strict boolean `no` normalizes to
  `no`; malformed values normalize to `yes` so callers cannot treat corrupt
  flags as disabled.
- Typed-byte accounting and ASCII status are derived from
  `bytes_from_text(typed)`; stale `typed_bytes` / `typed_ascii` metadata is
  ignored and reset on every clear, flush, or fail-closed path.
- `pk_cap_text`, name-table validation, typed-text growth, and line reads cap
  by UTF-8 byte length, never by character count.
- `pk_set_bit` accepts only strict numeric `0`/`1` toggles and rejects bit
  indexes outside `0..52` via an explicit fail-closed no-op (bit values return
  `0`). The `0..52` domain is intentional: `PS2_BIT_INDEX_MAX = 52` is the
  highest bit representable exactly in a safe integer mask bounded by
  `PS2_MASK_CAP = 2^53 - 1`; indices `53..63` would require rounding in
  double precision and are rejected rather than silently truncated, and
  changes that would exceed `PS2_MASK_CAP` are refused. Bit 52 is valid
  (`2^52`), and `pk_count_eq_ct` iterates exactly `0..52`.
- Queue text normalization caps output by UTF-8 byte length while `dropped`
  and `truncated` count discarded Unicode code points (with at least one unit
  whenever a non-empty input is truncated to empty): for valid caps,
  `dropped == length(raw) - length(joined segments)`. Multibyte input cannot
  bypass the byte cap because output segments are bounded with
  `pk_text_within_bytes`/`pk_cap_text_bytes`; `pk_queue_admit` charges
  discarded segment code points (minimum one per discarded segment, including
  empty/control-only normalized segments) to both `dropped` and `overflow`
  and reports the operation delta in its returned `dropped` field.
  Structural drops of malformed entries or over-cap stored queue entries also
  count discarded code points for text values (one unit for non-text values).
- Replay text and IRQ-aggregated text are capped to `PS2_TYPED_CAP`; decode
  replay stepping is bounded by the pause step cap.
- `controller_read_data` validates stored output bytes and a `failed_closed`
  controller rejects reads with `bad_controller_state`; desync accounting
  counts only unconsumed output bytes using the clamped output cursor.
- Numeric byte ABI coercion is uniform: `pk_is_byte` accepts finite integral
  numbers (including integral floats such as `28.0`) and every byte entry point
  (`controller_receive`, `controller_write_data`, `keyboard_decode`,
  `keyboard_new_set`, `keyboard_deliver`, and replay bodies) floors accepted
  values before storing or comparing them. Fractional values, NaN, infinities,
  and out-of-range numbers are rejected without mutating pending state, and
  rejected inputs increment `dropped` exactly once.
- Replay processing is linear: pending bytes are consumed by index and pause
  mismatches replay only the bounded `pause_buffer` plus the current byte
  instead of copying the pending tail. The step budget is
  `pending + PS2_PAUSE_CAP^2 + 64`; exceeding it aborts deterministically with
  `replay_cap`, discards the input atomically, clears pause/extended/break
  resync state, and never leaves the decoder wedged.
- The queue never overwrites unread entries: when the queue is full and
  `queue_index == 0`, both ordinary text and `\n` are dropped with `dropped`
  and `overflow` accounting while existing FIFO order is preserved. When
  `queue_index > 0`, the queue compacts first so the trailing capacity is
  reclaimed without loss.
- UTF-8 validation is enforced at the cap boundary: `pk_cap_text` and
  `pk_bounded_bytes` return empty results for invalid UTF-8 rather than
  emitting partial sequences, while `pk_bounded_bytes_raw` remains the
  internal byte-slicing helper. `keyboard_read_char` and `keyboard_read_line`
  drop invalid UTF-8 entries as `bad_queue_entry`/`truncated` and account them.

## Review hardening notes (rbos-030)

- `pk_clamped_index` applies an explicit `pk_is_nan` fail-closed guard before
  the `floor` comparison so NaN or non-numeric cursors clamp to `0` instead of
  depending on NaN comparison semantics.
- `keyboard_irq` disabled, fail-closed, and bad-controller branches clear
  controller `pending`, `inbuf`, and `last_was_command` in addition to
  `out`/`response_flags`, so a stale pending config write cannot survive the
  drain and later apply if the keyboard is re-enabled.
- `controller_command` commits `commands`/`last_command`/`last_was_command`
  only when the command succeeds; response-push failures and unsupported or
  bad commands roll the statistics back.
- Queue entry normalization is unified across `keyboard_read_char` and
  `keyboard_read_line`: each consumed entry is split on `\n` and scrubbed of
  C0/DEL/C1 control bytes (except tab) before it is returned, with dropped
  bytes counted. Entries are normalized lazily per consumed index rather than
  rescanning the whole queue on every IRQ/read call. Splitting an entry that
  exceeds `PS2_QUEUE_CAP` segments drops the tail with `dropped` accounting.
- Unicode scrubbing uses an explicit allowlist of printable ASCII and approved
  Unicode ranges (decoded with UTF-8 validation) instead of a blacklist; soft
  hyphen, bidi/format controls, zero-width characters, BOM, variation
  selectors, tags, C0/DEL/C1 controls, invalid UTF-8, and any other code point
  outside the allowlist are rejected. `pk_typed_append` applies the same
  scrubber to appended text and counts scrubbed input in `dropped`.
- `pk_decode_replay` caps input at `PS2_REPLAY_CAP`, consumes pending bytes by
  index, and bounds the replay buffer at `PS2_REPLAY_BUF_CAP` so replay cannot
  copy the pending tail or grow without bound; budget exhaustion still returns
  `replay_cap` after clearing pause/extended/break state.
- Decode fast-path validation is fail-closed: `pk_controller_fast_ok` requires
  the full controller shape (`pk_is_controller`) plus sane `bad_state`, bounded
  `inbuf` (`0` with no pending command, exactly `1` with a pending command),
  self-test, `resyncs`, output alignment, and cursor bounds;
  `pk_pressed_fast_ok` requires a bounded ASCII text list. Caller-mutable
  `typed_verified*` metadata is never trusted to skip content validation:
  `pk_typed_fast_ok`/`pk_typed_sane` verify `typed_verified` equals `typed`,
  validate `typed` with the linear ASCII/control allowlist, and recompute
  character/byte counts and ASCII status from `typed` itself whenever any
  metadata disagrees, so forged caches cannot bypass scrubbing or accounting.
  `typed_verified` is only a cache equality check, not an enforcement field; there
  is no `typed_anchor`, `typed_seal`, or `typed_guard`.
- Newline queue entries are canonical and considered clean, avoiding repeated
  full-queue normalizations for queues that contain Enter; the controller's
  disabled-receive path still records drops, preserves pending output, and
  synchronizes `irq_level` with the derived IRQ line (0 while disabled).
- `keyboard_sane` (public) remains the explicit full sanitizer that normalizes
  every queue entry. `pk_keyboard_sane` no longer rescans queue entries, so
  per-call cost is independent of queue length; reads normalize the entry they
  consume.

## Per-controller HMAC-SHA256 attestation contract

Self-test and lifecycle attestation uses `keyboard_attestation_mode() ==
"hmac-sha256"`. Each controller created by `controller_new()` receives a fresh
public per-instance nonce from host randomness (`uuid.generate`, bounded to
printable ASCII 16..64 bytes with a valid <=64-byte fallback) that is preserved
by controller copies/clones and validated on sanitize. No key material is
stored in controller records, copies, or stats: the per-controller HMAC key is
derived internally from a module-private root secret and the nonce. There is no
hardcoded key, no hardcoded IPAD/OPAD pad table, and no public helper that
mints a token from a sequence number: the legacy `pk_self_test_token(seq)` hook
always returns `0`. Controller self-test computes a full 32-byte domain-separated
HMAC-SHA256 tag stored as `self_test_tag`; the 48-bit `self_test_token` is a
bounded compatibility/display projection of that tag and is also validated
against the derived tag. Attestation checks recompute the expected tag/key
internally and compare full-length tags with `pk_bytes_eq_ct` (and counts with
`pk_count_eq_ct`). Swapping the nonce, changing the sequence, replaying a tag or
token from another controller, or truncating the tag fails closed. Simulator
controller state is still constructible in-process, so real kernels must keep
lifecycle state and any hardware authenticity root outside unprivileged reach.

- `pk_controller_attest_material` is strict: it delegates to
  `pk_controller_attest_fields_ok` and rejects bare `self_test_ok`/sequence/
  token claims, legacy checksum tokens, malformed shapes, tampered/mismatched
  full tags, and state-capture tag mismatches. Capture/state tags are full
  32-byte keyed HMAC tags verified through `pk_controller_attest_cap_ok`.
- `pk_count_eq_ct` always delegates to the fixed-iteration
  `pk_count_eq_ct_probe` (`PS2_BIT_INDEX_MAX + 1` probes) with no equal-input
  early exit; `pk_bytes_eq_ct_probe` similarly runs all 32 byte probes for valid
  and malformed inputs. Trust-path token, tag, MAC-count, and attestation-state
  comparisons use these helpers rather than `is`.
- Keyed MAC primitives validate every input byte before hashing:
  `pk_attest_hmac_fixed_fast`, `pk_attest_mac_bytes`, `pk_hmac_sha256`,
  `pk_sha256_bytes`, and `pk_attest_mac_count` reject non-lists, missing/
  fractional/NaN/negative/out-of-range bytes, invalid tags, and over-cap
  messages with empty bytes or `0` instead of coercing them.
- `pk_attest_mix` (alias `pk_checksum_mix`) remains a deterministic unkeyed
  diagnostic checksum, `pk_checksum_hash_bytes` and `pk_bytes_from_ints` bound
  and byte-validate their inputs, and `pk_byte_xor` rejects out-of-range
  operands. Text normalization and scrubbing treat caps `<= 0` as fail-closed
  empty output without scanning attacker input; multibyte UTF-8 characters are
  never split at byte caps and dropped/truncated counts are consistently
  codepoint counts while all cap comparisons and `pk_text_is_ascii` use explicit
  UTF-8 byte inspection.
- Keypad translation is deterministic in both scancode sets: `pk_shift_char`
  maps `keypad_0`..`keypad_9`, `keypad_decimal`, `keypad_add`, `keypad_sub`,
  `keypad_mul`, `keypad_div`, and `keypad_enter` to printable/control text just
  like `pk_base_char`, so Shift+keypad keys emit text instead of dropping input.
## Queue monotonicity and hot-path bounds

- Queue head trimming is centralized in `pk_queue_drop_head`: it removes only
  the oldest entries and shifts `queue_index` monotonically, so already consumed
  input can never be re-delivered by decode/sanitize/admit paths.
- Queue entry sanitization (`pk_keyboard_queue_entries_sane`) is a bounded pass
  over at most `PS2_QUEUE_CAP` retained entries, mapping the read cursor while
  splitting malformed entries; excess stored entries and split segments are
  accounted by discarded code points (minimum one per non-text or empty unit).
- Typed-buffer ASCII/control validation uses a bounded native byte scan in
  `pk_text_ascii_safe`, rejecting non-numeric, fractional, NaN, control, and
  non-ASCII bytes. `pk_text_has_forbidden_ascii_control` strips tab/newline
  once and checks the sorted byte extremes, avoiding per-character interpreter
  loops and 30x `contains` passes. The fast path only skips full
  recomputation/scrubbing after metadata and content agree.
- Canonical pause sequences are generated by one helper (`pk_pause_sequence`)
  shared by the state validator and the decoder.

## Low-level controller bad_state and sanitizer contracts

- `pk_controller_sane` preserves `bad_state: yes` (and fails closed for
  non-boolean non-missing `bad_state` values), clearing pending/output/self-test
  state and disabling IRQ, keyboard, and AUX paths. Every low-level controller
  entry point (`controller_receive`, `controller_command`,
  `controller_write_data`, `controller_try_push_marked`/`output`/`response`, and
  `controller_read_data`) rejects `bad_state` controllers with
  `bad_controller_state` before accepting commands or bytes, including
  controllers freshly sanitized from corrupt shapes.
- `pk_char_has_unsafe_control` requires the input to be exactly one valid UTF-8
  code point; multi-codepoint, overlong/truncated, or invalid-length inputs are
  rejected as unsafe.
- `pk_typed_ascii_clean` requires ASCII-only text and applies both the
  forbidden-control list and the per-codepoint allowlist check.
- `pk_queue_admit` normalizes and scrubs entries with
  `pk_queue_text_normalize` before admission, splitting embedded newlines and
  dropping C0/DEL/C1 and invisible/bidi controls instead of inserting raw
  entries into `keyboard.queue`. When the compacted queue is still full, new
  segments are dropped without evicting unread entries; each discarded segment
  charges its code-point length (minimum one, including empty/control-only
  segments) to both `dropped` and `overflow`, the returned `dropped` field
  reports the operation delta, and the result uses `reason: "overflow"`.
  Normalized segments are always UTF-8 byte-capped to `PS2_QUEUE_ENTRY_CAP`
  without splitting code points, so oversized multibyte input cannot bypass
  the cap or undercount drops as one per segment.
- Exported state-mutation helpers (`pk_typed_append`, `pk_queue_admit`) pass
  through `pk_mutation_gate`: malformed shapes fail closed as `bad_state`,
  `failed_closed`/malformed flags reject as `fail_closed`, invalid scancode
  sets or `set_error` reject as `bad_scancode_set`, and keyboards claiming an
  initialized lifecycle must pass `pk_keyboard_attest_gate` (`bad_state` on
  tampered/stale attestation). Fresh uninitialized drivers retain the legacy
  pure-driver contract.
- Output capacity (`PS2_OUT_CAP`, absolute, not just unconsumed bytes) is
  enforced end-to-end: `controller_try_push_marked` compacts any already
  consumed prefix (`out_index > 0`) to `out_index = 0` before the capacity
  check and rejects when `length(out) >= PS2_OUT_CAP`, `controller_receive`
  compacts consumed bytes before its direct push, and `pk_controller_sane`
  truncates oversized `out` with `dropped`/`overrun` accounting.
- Type-confused controller output fails closed: a present (non-`nothing`)
  `out` or `response_flags` that is not a list counts as desynchronized, so
  `controller_receive`, `controller_command`, `controller_write_data`, output
  pushes, reads, and `controller_note_irq` reject with `bad_controller_state`
  and account a drop. Both fields being `nothing` still means absent/fresh.
- `controller_write_data` masks the `set_leds` payload to bits `0..2`
  (`byte % 8`) and reports the masked value, so out-of-range LED bytes cannot
  be stored verbatim. `keyboard_read_char` results include `newline: yes` only
  when the returned one-character `text` is `"\n"`.
- Name-table entries (`pk_name_at`, `pk_sane_name_table`) are fullwidth-folded,
  scrubbed against the control/allowlist rules, and byte-capped to
  `PS2_QUEUE_ENTRY_CAP`; a multibyte character that would cross the byte cap
  is dropped rather than split, and overlong/control/non-ASCII entries resolve
  to `""`. `pk_is_letter_name` and `pk_base_char` require exactly one validated
  printable ASCII byte, so poisoned name tables cannot inject multibyte or
  control characters into typed text.
- Typed fast paths validate content invariants (linear ASCII/control check,
  actual UTF-8 byte length, and metadata equality) rather than trusting cached
  `typed_*` metadata, so forged caches cannot bypass scrubbing or byte
  accounting.
- `pk_scrub_text` validates ASCII in one linear pass and otherwise collects
  kept slices before joining once, avoiding quadratic string reconstruction on
  large attacker inputs.
- Non-boolean `init` / `failed_closed` flags normalize fail-closed:
  non-boolean `init` latches `failed_closed`, and non-boolean `failed_closed`
  stays closed instead of being treated as false. Controller desynchronization
  detected on decode/deliver/IRQ paths latches `failed_closed`.
- `pk_gate_sig` mixes gate state fields with a modular prime (`4294967291`)
  rather than saturating arithmetic, so distinct failures with large tokens or
  counts do not collapse to the same signature.
- `pk_controller_sane` bounds `inbuf` to `0` when no command is pending and to
  `1` when a command is pending; malformed `inbuf` values are clamped rather
  than trusted by the fast path.
