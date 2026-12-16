# Phase 47 verification — Network tests

**Changed files:** `API_VERSION`, `ARQUITECTURE.md`, `ROADMAP.md`, `addons/advanced_interaction_system/modules/networking/network_authority_adapter.gd`, `tests/unit/test_network_authority.gd`, `docs/contracts/api-changelog.md`, and this record.

**Coverage:** Added explicit server peer registration and per-connection generations. The network test exercises delayed delivery and out-of-order sequences, reentrant duplicate delivery during an effect commit, a forged interactor ID, disconnect cleanup, reconnect with sequence reset, and exactly-once effect counts. Reconnect creates a fresh request ID so the instant executor's deduplication cache from the previous connection cannot suppress a new valid action.

**Checks:**

- Main headless editor import: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP listener warnings).
- Full headless runner: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **460 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** Effect count confirms exactly-once behavior across duplicate and reentrant delivery. An older delayed sequence is rejected after a newer sequence arrives; disconnect cancels active sessions and removes authority; reconnect can safely restart sequence numbering; forged stable IDs do not reach effects.

**Boundary:** The latency/reordering harness exercises the adapter's transport-neutral entry point with delayed calls. No socket transport or real multi-process gameplay harness is included; host RPC authentication remains required.
