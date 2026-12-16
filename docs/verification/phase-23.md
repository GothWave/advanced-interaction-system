# Phase 23 — Channels

```text
Phase/task: 23 — Channels
Changed files: addons/advanced_interaction_system/core/concurrency/channel_coordinator.gd, core/sessions/session_manager.gd, tests/unit/test_channels.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-23.md
Tests added: arbitrary channels; overlapping conflict; independent coexistence; atomic rollback after partial conflict; availability and owner queries; terminal release; reacquisition
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 287 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: independent channel sessions coexist; overlapping channels return `BUSY`; failed multi-channel acquisition leaves unconflicted channels available; session completion releases all ownership.
Architecture deviations: channels are acquired by the session manager when a definition declares channel IDs; instant actions do not retain session channel locks.
Blockers / deferred work: phase complete
Status: verified
```
