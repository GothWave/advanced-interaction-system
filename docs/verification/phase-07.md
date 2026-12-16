# Phase 07 — Interactor components

```text
Phase/task: 07 — Interactor components
Changed files: addons/advanced_interaction_system/core/components/interactor_component.gd, interactable_component.gd, tests/unit/test_interactor_component.gd, tests/run_tests.gd, docs/contracts/core-api.md, docs/contracts/signal-payloads.md, README.md, ROADMAP.md, docs/verification/phase-07.md
Tests added: non-character/manual operation without camera/input; handler injection and malformed results; action/candidate snapshots; disable/selection cleanup; invalid tags and unknown sessions
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan and project initialization completed
  - `godot --headless --path . --script res://tests/run_tests.gd`: exit 0; 124 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: non-character manual request works via explicit service injection with no camera/origin/input; disable clears selection and candidate snapshots; malformed payloads and unavailable sessions return structured errors.
Architecture deviations: request/query pipeline keeps explicit handler injection; session method bodies remain unavailable until session service phase
Blockers / deferred work: detectors/selector/execution service implementations arrive in their ordered phases
Status: verified
```
