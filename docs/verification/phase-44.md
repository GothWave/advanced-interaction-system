# Phase 44 verification — Optimization

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `addons/advanced_interaction_system/core/sessions/session_manager.gd`, session lifecycle tests, `docs/contracts/api-changelog.md`, `benchmarks/results/phase-44.md`, and this record.

**Profile finding:** The Phase 43 workload spent about 175.6 ms scoring 20,000 candidates and scheduled manager processing on every frame, even with no active sessions. Candidate scoring was not changed because the repeated results did not isolate a reliable hotspot improvement.

**Optimization:** Session manager disables `_process` when no sessions are active and enables it on start. Terminal completion, timeout and failed acquisition refresh the process state. Manual `tick()` remains available.

**Checks:**

- Main editor import — exit 0 (sandbox TCP bind warnings).
- Phase 43 benchmark rerun three times — each exit 0; after medians are recorded in `benchmarks/results/phase-44.md`.
- Full test runner — exit 0; **440 passed, 0 failed**.
- `git diff --check` — exit 0.

**Comparison:** Active-workload frame and physics p95 changed by less than 0.1%; candidate selection varied by +5.5%, so no throughput improvement is claimed. Tests verify that idle managers are not scheduled and that active managers still process sessions.
