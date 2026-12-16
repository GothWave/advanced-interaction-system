# Phase 16 — Instant actions

```text
Phase/task: 16 — Instant actions
Changed files: addons/advanced_interaction_system/core/execution/instant_action_executor.gd, interactable_component.gd, tests/unit/test_instant_actions.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-16.md
Tests added: request through interactor facade; effect commit once; remaining-use update; duplicate request replay; condition rejection; authority rejection
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 241 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: one accepted instant request commits its effect and decrements remaining uses once; repeat of the same request ID returns the stored result without another effect; rejected condition/authority paths leave effects untouched.
Architecture deviations: execution is injected as the interactor request handler; no autoload or host gameplay dependency is required.
Blockers / deferred work: phase complete
Status: verified
```
