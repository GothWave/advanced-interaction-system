# Phase 09 — Detection contracts

```text
Phase/task: 09 — Detection contracts
Changed files: addons/advanced_interaction_system/core/detection/interaction_candidate.gd, interaction_detector.gd, interactor_component.gd, tests/unit/test_detection_contracts.gd, test_interactor_component.gd, docs/contracts/core-api.md, docs/contracts/signal-payloads.md, README.md, ROADMAP.md, docs/verification/phase-09.md
Tests added: custom detector implementation without core edits; origin validation; physics interval scheduling; candidate provenance/dedup/snapshot; malformed and over-limit detector output
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 169 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: custom detector receives an explicit interactor and publishes validated candidate snapshots; detector outputs are deduplicated and preserve provenance; invalid origin, candidate, detector source, duplicate IDs, and output limits are reported.
Architecture deviations: none
Blockers / deferred work: built-in ray/shape/proximity/cone/cursor/manual detectors follow in Phase 10
Status: verified
```
