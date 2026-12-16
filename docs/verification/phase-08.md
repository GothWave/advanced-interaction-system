# Phase 08 — World services

```text
Phase/task: 08 — World services
Changed files: addons/advanced_interaction_system/core/components/interaction_world.gd, interactor_component.gd, interactable_component.gd, tests/unit/test_interaction_world.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-08.md
Tests added: per-world target ID isolation, duplicate/cross-world registration, request handler injection, tree-exit cleanup, detached references, explicit unregistration
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan and project initialization completed
  - `godot --headless --path . --script res://tests/run_tests.gd`: exit 0; 150 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: two worlds resolve identical stable IDs to distinct targets; cross-world registration/request attempts fail; manual/tree-exit/world-exit cleanup releases registries, handlers and scope ownership.
Architecture deviations: none; world scope references use Node-level injection to avoid component/world import cycles
Blockers / deferred work: scoped runtime registries are implemented; validation/execution services follow later phases
Status: verified
```
