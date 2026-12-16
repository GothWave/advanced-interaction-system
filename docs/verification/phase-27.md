# Phase 27 verification — Persistence

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `ARQUITECTURE.md`, `docs/contracts/api-changelog.md`, `docs/contracts/core-api.md`, `docs/verification/phase-27.md`, persistence service/component/world/session sources, and persistence test/runner files.

**Implementation:** Schema v1 serialization uses stable world object IDs and interactor persistent IDs. Binding enable state, remaining uses and cooldown time are restored after validation. Only opt-in active sessions without point references or missing stable IDs are serialized. Resume creates a new session ID and does not invoke effects. Unknown objects/bindings are skipped and counted; malformed, duplicate and unsupported records return structured errors.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (Godot emitted sandbox TCP bind warnings during editor startup).
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **318 passed, 0 failed**.
- `git diff --check` — exit 0.

**Risks/limits:** Schema v1 is the first persisted format; no prior version migration is needed yet. Storage, object construction, offline clock policy, and point-scoped session persistence remain host-owned or unsupported.
