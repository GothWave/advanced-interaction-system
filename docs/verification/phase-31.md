# Phase 31 verification — Presentation

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, presentation module models/views, `tests/unit/test_presentation.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Added weak-target prompt snapshots containing action labels, localization keys, availability reasons and progress. Optional `Label3D` and `Control` views render world prompts and screen action menus; the menu emits a binding selection signal and displays progress. Missing translations fall back to resource labels. Presentation has no executor dependency.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **346 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** UI teardown hides views and leaves binding availability unchanged; view selection emits intent without invoking an interaction executor.
