# Phase 00 — Project setup

```text
Phase/task: 00 — Project setup
Changed files: GODOT_VERSION, README.md, ROADMAP.md, .github/workflows/ci.yml, tests/run_tests.gd, tests/unit/test_project_setup.gd, docs/verification/phase-00.md, architecture directories
Tests added: project setup smoke checks; runner deliberate-failure self-check
Commands and exit codes:
  - `godot --headless --editor --path . --quit`: exit 0
  - `godot --headless --path . --script res://tests/run_tests.gd`: exit 0; 3 passed, 0 failed
  - `godot --headless --path . --script res://tests/run_tests.gd -- --self-test-failure`: exit 1; 3 passed, 1 deliberate failure
Acceptance evidence: Godot 4.7.2 imported the project and both runner exit behaviors matched expectations. Runner checks the project name, exact engine pin and declared Godot minor version.
Architecture deviations: none; the planned core, optional modules, editor, examples, tests, benchmarks and docs paths are present. No runtime imports were introduced.
Blockers / deferred work: minimum supported Godot version remains undecided; 4.7.2 is the reproducible development/CI pin. Sandboxed editor import logged a TCP listener creation error because network socket creation is restricted, but completed with exit 0 and finished the filesystem scan.
Status: verified
```
