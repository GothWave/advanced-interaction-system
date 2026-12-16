# Phase 25 — Reservations

```text
Phase/task: 25 — Reservations
Changed files: addons/advanced_interaction_system/core/ownership/{ownership_request,ownership_reservation,ownership_coordinator}.gd, core/definitions/interaction_definition.gd, core/sessions/session_manager.gd, core/types/interaction_types.gd, tests/unit/test_reservations.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-25.md
Tests added: pending reservation; promotion after release; expiry; expired reservation cannot promote; opt-in priority interruption; participant-loss cleanup; promoted token cleanup
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 301 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: released scopes promote live reservations; expired records remain unpromoted after release; higher-priority interruption occurs only when requested; participant loss removes the session token.
Architecture deviations: reservation deadlines use realtime seconds; equal-priority waiters preserve request order.
Blockers / deferred work: phase complete
Status: verified
```
