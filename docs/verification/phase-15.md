# Phase 15 — Session lifecycle

```text
Phase/task: 15 — Session lifecycle
Changed files: addons/advanced_interaction_system/core/sessions/{interaction_session,session_manager}.gd, tests/unit/test_session_lifecycle.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-15.md
Tests added: lifecycle transitions; invalid transition; suspend/resume; reverse cleanup; terminal signal once; duplicate terminal rejection; game and realtime timeout; reentrant start rejection
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 236 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: each tested terminal path ends once; cleanup runs in reverse order before the terminal signal; game-scaled and realtime clocks time out sessions; reentrant session starts return `BUSY`.
Architecture deviations: reentrant operations are rejected with `BUSY`; the roadmap permits queueing or rejection.
Blockers / deferred work: phase complete
Status: verified
```
