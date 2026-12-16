# Phase 17 — Hold and repeated

```text
Phase/task: 17 — Hold and repeated
Changed files: addons/advanced_interaction_system/core/execution/progress_action_executor.gd, core/sessions/interaction_session.gd, core/definitions/{interaction_definition,binding_runtime_state}.gd, core/components/interactable_component.gd, tests/unit/test_progress_actions.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-17.md
Tests added: hold progress and completion; suspension pause; release reset; retained progress resume; elapsed-time decay; repeated press-edge deduplication and completion
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 249 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: hold progress is unchanged while suspended; finishing hold commits once; repeated actions commit only after the configured number of distinct press edges.
Architecture deviations: decay is linear against realtime elapsed since progress was retained; game action progress itself follows the session clock.
Blockers / deferred work: phase complete
Status: verified
```
