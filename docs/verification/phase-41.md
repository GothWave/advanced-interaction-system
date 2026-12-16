# Phase 41 verification — Demo environments

**Changed files:** `API_VERSION`, `README.md`, `ROADMAP.md`, `examples/demo_environment.gd`, `examples/demo_count_effect.gd`, first-person and third-person `.tscn` fixtures, `tests/integration/test_demo_environments.gd`, `tests/run_tests.gd`, `docs/contracts/api-changelog.md`, and this record.

**Implementation:** Two standalone scenes create their own world, executor, player camera, NPC interactor, terminal target, and HUD. Pressing E sends the manual request; an NPC request is also scheduled. Controller intent requests use only `AISControllerBridge`; the default bridge reports unavailable because Phase 35 has no real controller API.

**Checks:**

- Main editor import — exit 0 (sandbox TCP bind warnings).
- Full test runner — exit 0; **422 passed, 0 failed**.
- `git diff --check` — exit 0.

**Acceptance evidence:** Integration tests instantiate both fixtures, issue manual and NPC requests, confirm two committed interactions each, and confirm unavailable controller intents do not commit effects. Core source remains independent of demo assets.

**Dependency exception:** Concrete controller integration remains excluded under the recorded Phase 35 exception.
