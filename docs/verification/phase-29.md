# Phase 29 verification — Core integration gate

**Changed files:** `API_VERSION`, `ROADMAP.md`, `tests/integration/test_core_lifecycle_scene.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Coverage:** A real `Node3D` scene registers an interactor and stable target, dispatches a validated action through the instant executor, confirms one effect commit and then deletes a participant during a managed session to verify `PARTICIPANT_LOST` cleanup. Existing suite coverage includes reentrant requests, simultaneous reservation conflicts, channels, ownership policy, and the source dependency audit.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **330 passed, 0 failed**.
- `git diff --check` — exit 0.

**Boundary note:** Phase 28 uses the documented fake controller bridge because no target controller API is supplied. The project does not claim concrete controller compatibility. This recorded exception follows the roadmap policy; release documentation must disclose the excluded integration.
