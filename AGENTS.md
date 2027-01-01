# AGENTS.md - rbl-os/rbos

1. **`.rbl`-Only New-File Mandate**: ALL newly created Redblue source, module, and test files (`sim/src/*.rbl`, `sim/modules/*.rbl`, `sim/tests/*.rbl`) MUST use `.rbl`. NEVER create new `.rb` files.
2. **Bottom-Up Layer Discipline**: Tier 1 runs pure Redblue under `sim/{src,tests}/` via `rb test`; Tier 2 implements layers 1..6 under `kernel/`, `fs/`, `userland/`, `desktop/` and validates in headless QEMU (`qemu-system-x86_64 -cdrom rbos.iso -serial stdio -display none -no-reboot`).
3. Never add placeholder mocks or bypass failed serial assertions.
4. If a Tier 2 capability requires unimplemented compiler primitives (Perceus/native codegen), log `[BLOCKED_BY_CORE]` in `docs/OUT_OF_SCOPE_FINDINGS_LEDGER.md`.
