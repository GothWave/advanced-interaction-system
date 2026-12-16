# Phase 48 verification — API stabilization

**Changed files:** `API_VERSION`, `README.md`, `ARQUITECTURE.md`, `ROADMAP.md`, `docs/contracts/core-api.md`, `docs/contracts/api-changelog.md`, `addons/advanced_interaction_system/modules/networking/network_authority_adapter.gd`, `tests/run_tests.gd`, `tests/unit/test_ownership.gd`, `tests/unit/test_reliability_gate.gd`, `tests/unit/test_reservations.gd`, `tests/unit/test_public_api_contract.gd`, and this record.

**Audit:** Reviewed the implemented public interaction, world, binding, session, persistence and networking names/signatures against source. Added contract checks for method availability, selected typed argument declarations, current version/changelog agreement, schema policy and network mapping encapsulation. Peer-to-interactor mapping storage is now internal; callers must use server-validated `connect_peer()` and `disconnect_peer()`. Tests that inspect ownership state now use the supported defensive debug snapshot.

**Version and migration policy:** API version is **0.2.0**. This is the documented pre-1.0 breaking change from the 0.1 line for hiding mutable network mapping state. Schema 1 is the first save format; schema 0 and unknown versions return `PERSISTENCE_VERSION_UNSUPPORTED`. Future migrations must validate a converted current-schema value before applying runtime state.

**Checks:**

- Main headless editor import: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP listener warnings).
- Full headless runner: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **469 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** Public contract tests and typed signature source checks pass; breaking API and save migration behavior are documented; mutable peer mapping storage is not part of the public API.
