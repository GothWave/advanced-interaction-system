# Phase 01 — Core contracts

```text
Phase/task: 01 — Core contracts
Changed files: API_VERSION, docs/contracts/core-api.md, tests/unit/test_core_dependency_boundary.gd, tests/run_tests.gd, README.md, ROADMAP.md, docs/verification/phase-01.md
Tests added: static core dependency audit; forbidden-import fixture; permitted Godot API fixture
Commands and exit codes:
  - `godot --headless --path . --script res://tests/run_tests.gd`: exit 0; 8 passed, 0 failed
  - `godot --headless --path . --script res://tests/run_tests.gd -- --self-test-failure`: exit 1; 8 passed, 1 deliberate failure
  - `git diff --check`: exit 0
Acceptance evidence: dependency audit passed against the existing empty core and detected synthetic optional-module and host-resource imports; local Godot runtime references and internal core resource paths were accepted.
Architecture deviations: none; interface signatures remain proposals aligned with ARQUITECTURE.md
Blockers / deferred work: API remains pre-stable at 0.1.0 until Phase 48; concrete shared types are Phase 02
Status: verified
```
