# Phase 21 — Effects and chaining

```text
Phase/task: 21 — Effects and chaining
Changed files: addons/advanced_interaction_system/core/execution/{composite_effect,interaction_chain_context,interaction_chain_service}.gd, tests/unit/test_effects_and_chaining.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-21.md
Tests added: composed effect prepare/commit order; recursive target/binding rejection; maximum-depth rejection; earlier cost reserve/commit/release and partial-commit tests remain in the suite
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 275 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: repeated target/binding pairs and maximum depth are rejected before handler dispatch; effect and chain failures preserve explicit partial-commit outcomes.
Architecture deviations: chained execution is injected through a two-argument handler so host authority and execution services remain replaceable.
Blockers / deferred work: phase complete
Status: verified
```
