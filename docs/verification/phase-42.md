# Phase 42 verification — Example objects

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `examples/example_state_effect.gd`, `examples/example_objects_demo.gd`, `examples/example_objects.tscn`, `examples/README.md`, `tests/integration/test_example_objects.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Fixture scene constructs door, drawer, switch, container, terminal, pickup and vehicle targets with bindings. It demonstrates a timed door hold, continuous drawer values, instant switch/terminal/pickup behavior, and a vehicle action gated on two participant readiness.

**Checks:**

- Main editor import — exit 0 (sandbox TCP bind warnings).
- Full test runner — exit 0; **437 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** Integration test creates every fixture, verifies binding configuration and expected resulting state for timed, continuous, instant and cooperative actions. `examples/README.md` records setup and outcomes.
