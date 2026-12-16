# Phase 24 — Ownership

```text
Phase/task: 24 — Ownership
Changed files: addons/advanced_interaction_system/core/ownership/{ownership_request,ownership_token,custom_ownership_policy,ownership_coordinator}.gd, core/sessions/session_manager.gd, tests/unit/test_ownership.gd, tests/run_tests.gd, docs/contracts/core-api.md, README.md, ROADMAP.md, docs/verification/phase-24.md
Tests added: shared coexistence; object/action hierarchy; separate point scopes; capacity limit; custom policy; atomic multi-scope rollback; terminal token cleanup
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0; class scan completed, sandbox TCP listener warnings only
  - `godot --headless --path . --script tests/run_tests.gd`: exit 0; 294 passed, 0 failed
  - `git diff --check`: exit 0
Acceptance evidence: object exclusivity blocks descendant action scopes; separate point locks coexist; capacity admits the configured owners; a conflicting batch creates no tokens; terminal cleanup restores availability.
Architecture deviations: custom policy decisions are injected through a Resource contract and configured on the coordinator.
Blockers / deferred work: expiry, priority promotion and reservation timeout follow in Phase 25
Status: verified
```
