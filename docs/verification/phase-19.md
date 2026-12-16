# Phase 19 — Session-based actions

```text
Phase/task: 19 — Session-based actions
Changed files: addons/advanced_interaction_system/core/sessions/{external_operation_request,session_operation_coordinator}.gd, core/interfaces/external_operation_bridge.gd, core/sessions/interaction_session.gd, tests/unit/test_session_operations.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-19.md
Tests added: synchronous callback during dispatch; delayed callback; duplicate callback; timeout; adapter cancellation; late callback after timeout; session termination cleanup; late callback after cancellation
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 265 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: synchronous completion is received because correlation is installed before dispatch; delayed and duplicate callbacks notify once; callbacks after timeout/cancellation are ignored.
Architecture deviations: operation deadlines use realtime elapsed seconds; session deadlines continue to follow the declared game/realtime session clock.
Blockers / deferred work: phase complete
Status: verified
```
