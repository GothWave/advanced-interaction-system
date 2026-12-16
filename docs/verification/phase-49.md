# Phase 49 verification — Documentation

**Changed files:** `README.md`, `ROADMAP.md`, `docs/getting-started.md`, `docs/controller-bridge.md`, `examples/quickstart_demo.gd`, `examples/quickstart_demo.tscn`, `tests/run_tests.gd`, `tests/integration/test_documentation_examples.gd`, and this record.

**Documentation:** Added clean-install requirements, a runnable first-interaction scene, exact headless import/test/failure-injection commands, result-code guidance, API/signal references, synchronous and asynchronous bridge setup, and the transport/controller boundaries. The bridge guide states that no actual controller addon/API is present and gives the evidence required before a concrete adapter can be claimed.

**Checks:**

- Main headless editor import: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP listener warnings).
- Full headless runner: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **473 passed, 0 failed**.
- Documentation integration check loads and runs `examples/quickstart_demo.tscn`; observed output: `AIS quickstart: OK (record_once)`.
- `git diff --check` — exit 0.

**Acceptance evidence:** A new reader can install the addon, run a documented interaction example, find the exact verification commands and understand the unimplemented controller integration boundary.
