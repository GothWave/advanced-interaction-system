# Phase 12 — Condition framework

```text
Phase/task: 12 — Condition framework
Changed files: addons/advanced_interaction_system/core/conditions/{condition_result,condition_evaluation,interaction_condition,condition_group}.gd, tests/unit/test_condition_framework.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-12.md
Tests added: ALL/ANY/NOT truth cases; nested composition; structured child failure; NOT arity; cycle rejection; per-evaluation cache lifetime; preview evaluation
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 197 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: group truth cases pass with deterministic short-circuit child results; request-local cache expires with its evaluation scope; preview evaluates without any condition-owned execution or state mutation.
Architecture deviations: none
Blockers / deferred work: phase complete
Status: verified
```
