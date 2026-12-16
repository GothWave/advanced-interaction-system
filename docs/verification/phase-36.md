# Phase 36 verification — Cooperative module

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `addons/advanced_interaction_system/modules/cooperative/cooperative_session_coordinator.gd`, `tests/unit/test_cooperative_module.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Cooperative sessions join participants to one target/binding, track readiness and require a configured quorum before invoking a host commit callback. Participant deletion fails the shared session; manager timeout and terminal cleanup remove coordinator tracking and release channels/reservations.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **391 passed, 0 failed**.
- `git diff --check` — exit 0.

**Dependency exception:** Phase 35 concrete controller integration remains blocked because no controller API is present. Cooperative coordination has no controller dependency, so it proceeds under the exception recorded in `ROADMAP.md`.
