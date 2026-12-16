# Phase 50 verification — Release candidate

**Changed files:** `README.md`, `ROADMAP.md`, `addons/advanced_interaction_system/plugin.cfg`, `scripts/package_addon.sh`, `docs/release/0.2.0.md`, `tests/run_tests.gd`, `tests/unit/test_release_metadata.gd`, and this record. Release artifact: `dist/advanced-interaction-system-0.2.0.zip`.

**Engine:** Godot 4.7.2 is pinned in `GODOT_VERSION`, matches the project's declared 4.7 feature, and passed the clean import/smoke/export checks below.

**Package:** `scripts/package_addon.sh` built a 118 KiB ZIP containing only `addons/advanced_interaction_system/` (189 files). `unzip -t` reports no errors; the archive has no examples, tests, benchmarks, `.gitkeep`, or development tools. SHA-256: `ddeac813aacdd93cc2442f0de80cb19a8bc8b846982649e9f8847bfb004efcc8`.

**Clean install and export:** Unpacked the release ZIP into a new minimal Godot project with the editor plugin disabled. Headless editor import succeeded. A separate runtime smoke interaction committed one effect and printed `CLEAN_INSTALL_SMOKE: PASS`. Godot's Linux data-pack export succeeded and produced `/tmp/ais-release-clean/runtime.pck` (224 KiB). The export is a Godot data pack; no platform executable template was produced.

**Checks:**

- Main headless import and full suite: exit 0; **477 passed, 0 failed**.
- `unzip -t dist/advanced-interaction-system-0.2.0.zip` — exit 0, no compressed-data errors.
- `git diff --check` — exit 0.

**Approval still required:** `ROADMAP.md` Phase 50.01 and the README propose MIT but explicitly say maintainer approval is pending. No license grant or LICENSE file has been added. The ZIP is a reviewable release candidate, not approved for publication. Concrete controller integration remains excluded as recorded in Phase 35.
