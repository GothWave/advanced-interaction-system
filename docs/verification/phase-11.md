# Phase 11 — Selection

```text
Phase/task: 11 — Selection
Changed files: addons/advanced_interaction_system/core/selection/interaction_selector.gd, interactor_component.gd, tests/unit/test_selection.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-11.md
Tests added: normalized distance score; stable ID ties; hysteresis; selector switch behavior; explicit target lock; forward/backward manual cycling; configuration validation
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 187 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: equal-score candidates choose the same stable ID; a small score improvement within the configured margin retains the current target; an explicit lock retains a valid current candidate.
Architecture deviations: none
Blockers / deferred work: phase complete
Status: verified
```
