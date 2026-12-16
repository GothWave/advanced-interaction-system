# Phase 03 — Definitions

```text
Phase/task: 03 — Definitions
Changed files: addons/advanced_interaction_system/core/definitions/*.gd, addons/advanced_interaction_system/core/types/interaction_types.gd, tests/unit/test_definitions.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-03.md
Tests added: configuration defaults and mode constraints; binding override whitelist; unique local IDs; shared-definition runtime-state isolation
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan and project initialization completed
  - `godot --headless --path . --script res://tests/run_tests.gd`: exit 0; 48 passed, 0 failed
  - `godot --headless --path . --script res://tests/run_tests.gd -- --self-test-failure`: exit 1; 48 passed, 1 deliberate failure
  - `git diff --check`: exit 0
Acceptance evidence: malformed definitions/bindings are rejected; duplicate target-local binding IDs report `DUPLICATE_ID`; two runtime states created from the same definition mutate independently.
Architecture deviations: none
Blockers / deferred work: condition, effect, and stage Resources remain host-extensible placeholders until their roadmap phases
Status: verified
```
