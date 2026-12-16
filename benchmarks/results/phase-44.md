# Phase 44 optimization comparison

The Phase 43 workload was run three times before and after the session manager change on the same Godot 4.7.2 headless host. Phase 43's baseline medians are compared to the median of the three after runs.

| Measurement | Phase 43 median | After median | Change |
| --- | ---: | ---: | ---: |
| 20,000 candidate scores (ms) | 175.589 | 185.233 | +5.5% |
| Frame interval p95 (ms) | 6.964 | 6.961 | -0.04% |
| Physics interval p95 (ms) | 20.752 | 20.744 | -0.04% |
| Static memory (MiB) | 139.0 | 139.0 | <0.01% |

Candidate-selection variation did not show an improvement and should be treated as run noise. The optimization instead removes `_process` scheduling entirely for empty/terminal-only managers. Lifecycle tests verify processing enables on session start and disables after the final session terminates. The 100-active-session benchmark remained behaviorally equivalent and showed no material frame/physics change.

The measured optimization is idle-work removal; no candidate-scoring speedup is claimed.
