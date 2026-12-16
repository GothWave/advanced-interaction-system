# Phase 05 — Interactable components

```text
Phase/task: 05 — Interactable components
Changed files: addons/advanced_interaction_system/core/components/interactable_component.gd, tests/unit/test_interactable_component.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-05.md
Tests added: binding registration/removal, duplicate and invalid bindings, enable/disable, action snapshots, signal counts, unknown IDs
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan and project initialization completed
  - `godot --headless --path . --script res://tests/run_tests.gd`: exit 0; 83 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: registration, dynamic availability changes, snapshots, and `actions_changed` counts passed; invalid/duplicate registration and unknown-ID paths return structured errors.
Architecture deviations: none; condition evaluation and cooldown visibility remain deferred to their roadmap phases
Blockers / deferred work: session cleanup on disable will be wired when lifecycle sessions exist
Status: verified
```
