# Phase 43 verification — Benchmarks

**Changed files:** `README.md`, `ROADMAP.md`, `benchmarks/run_benchmarks.gd`, `benchmarks/README.md`, `benchmarks/results/phase-43.md`, and this record.

**Workload:** 10,000 idle interactables, 20,000 points, 100 interactors/sessions, and 20,000 selection score evaluations per run. Three sequential runs completed on Godot 4.7.2 stable and Linux headless. Median candidate selection time was 175.589 ms; median physics interval p95 was 20.752 ms; end-of-run static memory was 139 MiB. Full hardware and per-run details are in the benchmark result.

**Checks:**

- `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --editor --path . --quit` — exit 0 (sandbox TCP bind warnings).
- Three runs of `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://benchmarks/run_benchmarks.gd` — each exit 0.
- Full test runner — exit 0; **437 passed, 0 failed**.
- `git diff --check` — exit 0.

**Limit:** These are headless measurements on one development machine; they are not target hardware performance guarantees.
