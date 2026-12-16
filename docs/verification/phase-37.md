# Phase 37 verification — Editor foundation

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `addons/advanced_interaction_system/plugin.cfg`, `addons/advanced_interaction_system/editor/plugin.gd`, `tests/unit/test_editor_foundation.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Added an optional registered editor plugin. It exposes custom interactor/interactable/point node types and a tool menu that saves interaction definition `.tres` resources. Teardown removes custom types/menu items and frees the transient file dialog. Runtime core remains free of editor imports.

**Checks:**

- Main project import: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- Plugin smoke project with the plugin enabled: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path /tmp/ais-plugin-smoke --quit` — exit 0; plugin initialized and editor shut down without plugin errors.
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **397 passed, 0 failed**.
- `git diff --check` — exit 0.

**Boundary:** The plugin is not enabled in the main project by default; consumers opt in through the plugin manager.
