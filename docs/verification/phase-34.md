# Phase 34 verification — Mechanical module

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `addons/advanced_interaction_system/modules/mechanical/mechanical_controller.gd`, `tests/unit/test_mechanical_module.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Added state-only door, drawer, switch, lever and valve behavior with finite range validation, continuous adjustments, binary toggles for switches/levers, and an optional four-argument host callback. A host rejection leaves local state unchanged. The module has no animation playback dependency.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **382 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** Tests cover every mechanism kind, boundary rejection, host veto and absence of animation playback calls.
