# AIS performance benchmarks

Run the repeatable headless workload from the repository root:

```sh
env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://benchmarks/run_benchmarks.gd
```

The harness creates 10,000 idle interactables, 20,000 interaction points, 100 active interactors/sessions and scores 200 candidates per interactor. It reports setup time, candidate selection time, frame/physics interval percentiles and static memory. Measurements are environment specific and are not performance guarantees.

Recorded three-run baseline: [Phase 43 results](results/phase-43.md).
