# Phase 45 verification — Reliability gate

**Changed files:** `ROADMAP.md`, `tests/run_tests.gd`, `tests/unit/test_reliability_gate.gd`, and this record.

**Coverage:** Deterministic malformed request corpus exercises invalid identifiers and unsafe payload types. Scene removal invalidates a live interaction and verifies terminal notification occurs once and releases channel and ownership resources. Persistence checks explicitly reject unsupported schema 0 (the project starts at schema 1 and has no older format to migrate) and prove malformed records are rejected before any state is applied.

**Checks:**

- Full headless runner: `env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd` — exit 0; **446 passed, 0 failed**.
- Clean addon-only editor import in `/tmp/ais-phase45-export-smoke`: exit 0.
- Godot data pack export using the Linux preset in the isolated addon project: exit 0; generated `ais-addon.pck` (217 KiB).
- `git diff --check` — exit 0.

**Known limits:** Godot emits sandbox TCP listener warnings during headless editor/export startup. The regression runner also reports its existing ObjectDB/resource leak summary on exit; it does not affect the exit code or test results. Schema 0 is unsupported rather than migrated because schema 1 is the first persisted format.

**Acceptance evidence:** Malformed requests are rejected, scene deletion drives the expected terminal callback and releases ownership/channel state, invalid saves do not partially mutate runtime state, and an addon-only project imports and exports successfully.
