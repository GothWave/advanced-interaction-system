# Phase 14 — Execution contracts

```text
Phase/task: 14 — Execution contracts
Changed files: addons/advanced_interaction_system/core/execution/{interaction_mode,interaction_effect,effect_transaction}.gd, core/interfaces/{interaction_authority,interaction_cost}.gd, core/types/interaction_types.gd, tests/unit/test_execution_contracts.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-14.md
Tests added: fake mode; effect preparation and commit; compensation ordering; partial commit for irreversible effects; authority allow/reject; cost reserve/release
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 220 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: host-independent fake mode and effect adapters implement public contracts; effect execution prepares before commit and compensates prior reversible work in reverse order after a failure.
Architecture deviations: effect transactions report partial commit when irreversible effects or failed compensation prevent rollback.
Blockers / deferred work: phase complete
Status: verified
```
