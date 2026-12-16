# Phase 18 — Continuous actions

```text
Phase/task: 18 — Continuous actions
Changed files: addons/advanced_interaction_system/core/execution/continuous_action_executor.gd, core/sessions/{interaction_session,session_manager}.gd, core/definitions/interaction_definition.gd, tests/unit/test_continuous_actions.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-18.md
Tests added: bounded Vector3 updates; mismatched type; out-of-range vector; no commit before explicit completion; single completion commit; cancellation; reject updates after terminal state; participant deletion cleanup
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 259 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: invalid updates return `INVALID_ARGUMENT`; completed and cancelled sessions reject later updates; deleting a participant causes the session manager to terminate the session with `PARTICIPANT_LOST`.
Architecture deviations: participant deletion is detected on the session manager's next tick.
Blockers / deferred work: phase complete
Status: verified
```
