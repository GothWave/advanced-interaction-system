# Phase 02 — Shared types

```text
Phase/task: 02 — Shared types
Changed files: addons/advanced_interaction_system/core/types/*.gd, docs/contracts/core-api.md, docs/contracts/signal-payloads.md, tests/unit/test_shared_types.gd, tests/run_tests.gd, ARQUITECTURE.md, README.md, ROADMAP.md, docs/verification/phase-02.md
Tests added: identifier normalization and rejection; nested typed payload round-trip and invalid values; structured result round-trip, invalid codes/data and unsupported schema
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan and project initialization completed
  - `godot --headless --path . --script res://tests/run_tests.gd`: exit 0; 33 passed, 0 failed
  - `godot --headless --path . --script res://tests/run_tests.gd -- --self-test-failure`: exit 1; 33 passed, 1 deliberate failure
  - `git diff --check`: exit 0
Acceptance evidence: IDs and serialized values round-trip; invalid identifiers, references, non-finite values, oversized/nested data, bad result codes/status and schema versions are rejected with structured results/null factories as documented.
Architecture deviations: none; added the shared `core/types/` folder to the documented layout
Blockers / deferred work: API remains pre-stable; signal behavior is documented before emitting components exist
Status: verified
```
