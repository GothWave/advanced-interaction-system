# Phase 43 benchmark baseline

**Environment:** Godot 4.7.2 stable, Linux headless, AMD Ryzen 5 5600G with Radeon Graphics, 12 logical processors, 31 GiB reported host RAM. Three sequential runs, 120 process and physics intervals per run. Static memory is the Godot process monitor at the end of each run.

| Measurement | Run 1 | Run 2 | Run 3 | Median |
| --- | ---: | ---: | ---: | ---: |
| 10,000 idle interactables setup (ms) | 47.024 | 47.942 | 46.930 | 47.024 |
| 20,000 point setup (ms) | 57.233 | 56.794 | 57.207 | 57.207 |
| 100 session setup (ms) | 15.665 | 16.082 | 15.937 | 15.937 |
| 20,000 candidate scores (ms) | 172.345 | 175.928 | 175.589 | 175.589 |
| Frame interval mean (ms) | 6.745 | 6.746 | 6.746 | 6.746 |
| Frame interval p95 (ms) | 6.977 | 6.964 | 6.961 | 6.964 |
| Physics interval mean (ms) | 16.617 | 16.560 | 16.675 | 16.617 |
| Physics interval p95 (ms) | 20.752 | 20.741 | 20.752 | 20.752 |
| Static memory at end (MiB) | 139.0 | 139.0 | 139.0 | 139.0 |

Each run held 10,000 idle objects, 20,000 points, 100 interactors, 100 active sessions and scored 200 candidates per interactor. The frame/physics interval measurements include this workload. Small timing variation is visible; results describe this headless host only and do not imply a target frame-rate guarantee.
