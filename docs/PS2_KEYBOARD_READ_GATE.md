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
controller is still enabled reports `fail_closed`. Corrupted structural state
is normalized deterministically, missing optional tables/controllers default to
fresh ones, and `keyboard_init` can recover from `bad_keyboard_state`,
`bad_controller_state`, and `bad_name_table` fail-closed states.

`keyboard_read_char` consumes one UTF-8 code point from an entry and preserves
the remaining bytes without loss. `keyboard_read_line` returns bounded lines
by byte length, preserves the trailing `\n`, rejects partial lines with
`partial`, and returns `truncated: yes` whenever an entry/line cap or malformed
entry dropped bytes. `keyboard_init` runs controller self-test, interface test,
config sanitization, and the device Set 2/enable-scanning handshake; any
failure locks the controller and records a bounded `init_reason`.

Module helpers (`pk_*`, `controller_new`, `keyboard_new`, `new_controller`,
`ps2_new`, `new_keyboard`) are module-public only because the simulator module
scope has no `private` visibility; callers should treat `pk_*` as internal
implementation detail and prefer `controller_new` / `keyboard_new` aliases.

## Hardening invariants

- `pk_controller_copy` and `pk_keyboard_copy` deep-copy mutable list fields
  (`out`, `response_flags`, `kbd_wire`, `inbox`, `events`, `queue`, `pause_*`)
  while preserving malformed raw values so sanitizers can count them.
- Typed-byte accounting and ASCII status are derived from
  `bytes_from_text(typed)`; stale `typed_bytes` / `typed_ascii` metadata is
  ignored and reset on every clear, flush, or fail-closed path.
- `pk_cap_text`, name-table validation, typed-text growth, and line reads cap
  by UTF-8 byte length, never by character count.
- `pk_set_bit` accepts only strict numeric `0`/`1` toggles, rejects bit indexes
  outside `0..63`, and refuses changes that would exceed `PS2_MASK_CAP`.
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
  rescanning the whole queue on every IRQ/read call.
- Decode fast-path validation is fail-closed: `pk_controller_fast_ok` requires
  the full controller shape (`pk_is_controller`) plus sane `bad_state`, `inbuf`,
  self-test, `resyncs`, output alignment, and cursor bounds;
  `pk_pressed_fast_ok` requires a bounded ASCII text list; and the
  `typed_verified*` cache is only trusted when it agrees with `typed_chars`,
  `typed_bytes`, and `typed_ascii`, and its byte count lies within
  `[chars, 4 * chars]` (UTF-8 max). Any mismatch falls back to the full
  recomputing sanitizer.
- `keyboard_sane` (public) remains the explicit full sanitizer that normalizes
  every queue entry. `pk_keyboard_sane` no longer rescans queue entries, so
  per-call cost is independent of queue length; reads normalize the entry they
  consume.

## Attestation scope (non-security)

`controller_new().self_test_token` is derived from `self_test_seq`, and
`keyboard_require_init` only checks token/sequence equality between the
keyboard and controller state. Because simulator state is an ordinary
constructible dictionary, this attestation is a lifecycle/invariant check for
tests only. It is not a security capability, cannot authenticate callers, and
must not be treated as unforgeable; a caller that can write the state dict can
mint an "attested" keyboard. Real kernels must keep this state outside
unprivileged reach.
