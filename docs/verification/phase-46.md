# Phase 46 verification — Networking

**Changed files:** `API_VERSION`, `README.md`, `ARQUITECTURE.md`, `ROADMAP.md`, `addons/advanced_interaction_system/modules/networking/network_authority_adapter.gd`, `tests/run_tests.gd`, `tests/unit/test_network_authority.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Added an optional server authority resource that receives transport-authenticated peer IDs, maps each peer to one interactor stable ID, resolves world object and binding IDs, validates requests through the normal instant executor, and accepts only safe payloads. Per-peer monotonic sequences cache structured outcomes and replay duplicate results without another effect commit. Disconnect clears the identity and response cache and cancels active sessions for that interactor. The adapter does not implement transport RPCs; the host must authenticate sender IDs and configure the server MultiplayerAPI.

**Checks:**

- Main headless editor import: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP listener warnings).
- Full headless runner: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **456 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** The adapter rejects non-server/unconfigured authority, unmapped peers and forged interactor IDs; duplicate sequence results do not repeat effects. Disconnect invalidates the mapping and cancels active sessions. Existing no-authority executor tests continue to pass unchanged, preserving local mode.

**Boundary:** The adapter processes instant actions. A game integrates its own transport endpoint and authenticated peer mapping; arbitrary scene replication and state synchronization are out of scope for this phase.
