# Phase 32 verification — Highlighting and audio

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, presentation highlight service, audio router, `tests/unit/test_highlighting_audio.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Highlight requests are scoped by observer and target. A deterministic priority selects the active overlay; removing an observer or final request restores the captured original overlay. Tree-exit cleanup handles observers and targets. The audio router maps optional streams to lifecycle events and can emit a host signal or play through an injected `AudioStreamPlayer`.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **357 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** Tests cover simultaneous observers, priority handoff, original overlay restoration, observer and target deletion, and optional session start/cancel audio events.
