# Phase 10 — Built-in detectors

```text
Phase/task: 10 — Built-in detectors
Changed files: addons/advanced_interaction_system/core/detection/{manual,proximity,cone,cursor,ray,shape,composite}_detector.gd, interaction_candidate.gd, tests/unit/test_detection_contracts.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-10.md
Tests added: explicit target proximity/manual/cone; missing cursor camera; composite deduplication/provenance; physics ray and shape fixtures; proxy resolution; collision masks; cast range; obstacle occlusion
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 179 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: physics fixtures confirm ray and shape hits resolve via explicit proxies; mismatched masks and out-of-range hits are excluded; an unmapped obstacle occludes the candidate; cursor detection reports a missing camera safely.
Architecture deviations: detector Node references and explicit target/proxy lists are supplied at runtime because detectors are Resources; no scene-wide scan was added.
Blockers / deferred work: phase complete
Status: verified
```
