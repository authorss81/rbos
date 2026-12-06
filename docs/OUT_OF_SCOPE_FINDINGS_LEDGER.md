# Out-of-Scope Findings & Upstream Core Blockers Ledger

Entries logged here follow `AGENTS.md` Section "Out-of-Scope Findings & Defect Protocol"
and `docs/FUTURE_ROADMAP_AND_DEFERRED.md` Section 31.1 (`[BLOCKED_BY_CORE]` / `[COMPILER_REGRESSION]`).

| ID | Status | Target Component | Summary | Reproduction Snippet | Upstream Link |
|---|---|---|---|---|---|
| RBOS-020-SMP-FAULT | `[BLOCKED_BY_CORE]` | `kernel/mem/mmap.c` | Cross-CPU concurrent page-fault coverage needs a per-process VM/CR3 model plus AP fault scheduling that is not available during Layer-2 boot; mmap serializes fault handling with a spinlock and rejects cross-space faults via `mmap_set_current_space`, but an actual two-AP fault race cannot be exercised yet. | `make test-mmap-demand-headless` covers serialized cross-space rejection (`RBOS_L2_MMAP_BINDING_OK`); no AP-side fault injection path exists. | - |
