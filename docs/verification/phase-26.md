# Phase 26 — Cooldown and usage

```text
Phase/task: 26 — Cooldown and usage
Changed files: addons/advanced_interaction_system/core/components/interactable_component.gd, core/conditions/availability_condition.gd, core/definitions/binding_runtime_state.gd, tests/unit/test_cooldown_usage.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-26.md
Tests added: shared definition with isolated counters; game-scaled cooldown decrement/expiry; realtime monotonic deadline; failed effect preserves use count; existing instant commit and availability checks
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 309 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: shared definitions remain unchanged; independent bindings retain separate counters; failed effects do not consume a use; cooldown behavior follows game-scaled or realtime policy.
Architecture deviations: game-scaled cooldowns advance on the interactable's normal scaled `_process(delta)` and therefore pause with scene processing.
Blockers / deferred work: phase complete
Status: verified
```
