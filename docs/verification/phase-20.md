# Phase 20 — Multi-stage actions

```text
Phase/task: 20 — Multi-stage actions
Changed files: addons/advanced_interaction_system/core/execution/{interaction_stage,multi_stage_executor}.gd, core/sessions/interaction_session.gd, tests/unit/test_multi_stage_actions.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-20.md
Tests added: stage definition validation; ordered effect commits; defensive stage-local values; isolated state across stages; final completion; failed next-stage condition prevents later effects
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 272 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: stages execute in definition order; local state does not leak across stage boundaries; a failed stage gate prevents its effects and all later stage effects, reporting prior committed work as `PARTIAL_COMMIT`.
Architecture deviations: stage progression is explicit through `advance(session_id)`; host UI/input decides when a stage is complete.
Blockers / deferred work: phase complete
Status: verified
```
