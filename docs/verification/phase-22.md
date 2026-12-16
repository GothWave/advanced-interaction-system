# Phase 22 — Cancellation and suspension

```text
Phase/task: 22 — Cancellation and suspension
Changed files: addons/advanced_interaction_system/core/sessions/{interaction_session,session_manager}.gd, progress_action_executor.gd, continuous_action_executor.gd, multi_stage_executor.gd, tests/unit/test_session_lifecycle.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-22.md
Tests added: cancellation trigger mapping; explicit cancellation; paused timeout; resumed timeout; commit cancellation guard
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 280 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: disabled trigger cancellation returns `UNAVAILABLE`; explicit cancellation remains available; suspended sessions do not accrue timeout; cancellation during commit returns `BUSY`.
Architecture deviations: range/LOS/disable causes are explicit cancellation reasons supplied by the host's authoritative detector or lifecycle hook.
Blockers / deferred work: phase complete
Status: verified
```
