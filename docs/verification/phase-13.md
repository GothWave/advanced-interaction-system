# Phase 13 — Built-in conditions

```text
Phase/task: 13 — Built-in conditions
Changed files: addons/advanced_interaction_system/core/conditions/{range,enabled,identity,line_of_sight,availability,ownership}_condition.gd, binding_runtime_state.gd, interactable_component.gd, tests/unit/test_builtin_conditions.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-13.md
Tests added: range boundaries; mapped LOS hit and obstacle occlusion; enabled target; tags/capabilities/permissions; binding availability; injected ownership queries and missing service; freed target/context rejection
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 213 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: conditions read current references and runtime binding state when evaluated; stale target references fail with `STALE_REFERENCE`; a collider proxy confirms visible targets while an unmapped obstacle returns `OCCLUDED`.
Architecture deviations: ownership state is queried through a host-supplied `is_available(context)` service because the ownership service is implemented in a later phase.
Blockers / deferred work: phase complete
Status: verified
```
