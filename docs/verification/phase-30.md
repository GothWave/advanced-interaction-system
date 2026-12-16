# Phase 30 verification — Input adapter

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `addons/advanced_interaction_system/modules/input/input_action_binding.gd`, `addons/advanced_interaction_system/modules/input/input_adapter.gd`, `tests/unit/test_input_adapter.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Optional adapter maps host-defined InputMap action names to semantic IDs and emits per-interactor pressed, released and analog value signals. Adapter instances own independent state; disabling emits release edges for active actions. AIS never creates or edits InputMap entries.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **337 passed, 0 failed**.
- `git diff --check` — exit 0.

**Limit:** The adapter forwards semantic input events; the host connects those signals to its own interaction flow and configures InputMap actions.
