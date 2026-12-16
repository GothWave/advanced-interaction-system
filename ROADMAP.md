# AIS — Development roadmap

## Execution protocol
This roadmap is ordered. Phase N depends on all earlier applicable phases unless explicitly deferred. Do not implement later modules to work around incomplete core contracts. The external controller integration phase requires the actual controller API; if unavailable, retain the fake bridge and mark real integration blocked, never fabricate compatibility. Independent later work may proceed only with a recorded exception; release must disclose excluded integration.

For every task: inspect existing code and contracts; write or update tests; implement the smallest complete change; run headless parse and relevant tests; update documentation; record changed files, commands, exit codes and remaining risks. A failed gate blocks dependent work. Do not claim tests were run when tools or engine are unavailable. Use README.md and ARQUITECTURE.md as normative scope.

## Phase gates
Core milestone: phase 29. Optional single-player modules: phases 30–36. Tooling and hardening: phases 37–45. Networking: phases 46–47. Release: phases 48–50. All numbering is zero-based.

## Phase 00 — Project setup
**Dependencies:** None; establish baseline.

**Implementation tasks**

- [ ] 00.01 Pin Godot version after checking host compatibility.
- [ ] 00.02 Establish folder layout and naming.
- [ ] 00.03 Configure headless test runner and baseline CI.
- [ ] 00.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 00.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Clean project imports; runner reports deliberate failure with nonzero exit.

## Phase 01 — Core contracts
**Dependencies:** Phase 00 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 01.01 Define dependency graph.
- [ ] 01.02 Specify public interfaces and error codes.
- [ ] 01.03 Establish API version policy.
- [ ] 01.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 01.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Dependency audit shows no optional or host imports in core.

## Phase 02 — Shared types
**Dependencies:** Phase 01 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 02.01 Implement IDs, enums, structured results and typed payloads.
- [ ] 02.02 Validate malformed data.
- [ ] 02.03 Document signal payloads.
- [ ] 02.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 02.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Invalid values rejected; IDs and results round-trip.

## Phase 03 — Definitions
**Dependencies:** Phase 02 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 03.01 Implement action and binding Resources.
- [ ] 03.02 Validate defaults and unique local IDs.
- [ ] 03.03 Separate runtime state.
- [ ] 03.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 03.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Two objects sharing a definition never share mutable progress.

## Phase 04 — Context
**Dependencies:** Phase 03 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 04.01 Build context factory and reference validation.
- [ ] 04.02 Snapshot request payload.
- [ ] 04.03 Define capability queries.
- [ ] 04.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 04.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Freed participants and malformed requests fail safely.

## Phase 05 — Interactable components
**Dependencies:** Phase 04 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 05.01 Register bindings.
- [ ] 05.02 Implement enable/disable and dynamic action changes.
- [ ] 05.03 Emit change notifications.
- [ ] 05.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 05.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Adding/removing bindings updates queries without stale references.

## Phase 06 — Points and proxies
**Dependencies:** Phase 05 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 06.01 Implement point markers and local overrides.
- [ ] 06.02 Resolve collider proxies.
- [ ] 06.03 Deduplicate hits.
- [ ] 06.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 06.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Multi-door fixture resolves correct point despite multiple colliders.

## Phase 07 — Interactor components
**Dependencies:** Phase 06 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 07.01 Implement public request/query facade.
- [ ] 07.02 Configure origins, tags and channels.
- [ ] 07.03 Handle disable and exit.
- [ ] 07.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 07.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Non-character entity works without camera or input.

## Phase 08 — World services
**Dependencies:** Phase 07 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 08.01 Implement optional scoped registry and explicit service injection.
- [ ] 08.02 Handle registration lifecycle.
- [ ] 08.03 Isolate worlds.
- [ ] 08.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 08.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Two worlds cannot see or mutate each other's state.

## Phase 09 — Detection contracts
**Dependencies:** Phase 08 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 09.01 Define candidate snapshots and detector interface.
- [ ] 09.02 Implement update scheduling and filtering.
- [ ] 09.03 Validate origin.
- [ ] 09.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 09.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Custom detector works without core edits; no global scans.

## Phase 10 — Built-in detectors
**Dependencies:** Phase 09 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 10.01 Implement ray/shape/proximity.
- [ ] 10.02 Implement cone/cursor/manual.
- [ ] 10.03 Compose and deduplicate with LOS checks.
- [ ] 10.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 10.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Physics fixtures cover obstacles, masks, range and missing camera.

## Phase 11 — Selection
**Dependencies:** Phase 10 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 11.01 Implement normalized weighted score.
- [ ] 11.02 Deterministic ties and hysteresis.
- [ ] 11.03 Manual cycling and target locking.
- [ ] 11.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 11.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Equal scores stable; small changes do not flicker; active target locked.

## Phase 12 — Condition framework
**Dependencies:** Phase 11 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 12.01 Implement pure condition interface.
- [ ] 12.02 Nested boolean groups.
- [ ] 12.03 Structured failures and cache policy.
- [ ] 12.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 12.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Truth tables pass; previews cause no state changes.

## Phase 13 — Built-in conditions
**Dependencies:** Phase 12 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 13.01 Implement range/LOS/enabled.
- [ ] 13.02 Tags/capabilities/permissions.
- [ ] 13.03 Cooldown/use/ownership queries.
- [ ] 13.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 13.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Fresh validation rejects stale candidate state.

## Phase 14 — Execution contracts
**Dependencies:** Phase 13 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 14.01 Define modes and effect interfaces.
- [ ] 14.02 Define authority and cost hooks.
- [ ] 14.03 Specify commit and compensation semantics.
- [ ] 14.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 14.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Fake mode and effect integrate without host dependency.

## Phase 15 — Session lifecycle
**Dependencies:** Phase 14 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 15.01 Implement explicit transitions and terminal guard.
- [ ] 15.02 Add clock/timeouts and cleanup.
- [ ] 15.03 Queue or reject reentrant requests.
- [ ] 15.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 15.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Transition matrix tested; each terminal path emits once and cleans up.

## Phase 16 — Instant actions
**Dependencies:** Phase 15 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 16.01 Implement immediate execution.
- [ ] 16.02 Validate before commit.
- [ ] 16.03 Guard duplicate requests.
- [ ] 16.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 16.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** One accepted action commits once; rejection commits nothing.

## Phase 17 — Hold and repeated
**Dependencies:** Phase 16 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 17.01 Implement press/release and elapsed progress.
- [ ] 17.02 Count valid edges.
- [ ] 17.03 Implement reset/retain/decay policies.
- [ ] 17.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 17.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Pause and cancellation behavior match configuration; no duplicate count.

## Phase 18 — Continuous actions
**Dependencies:** Phase 17 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 18.01 Implement typed updates and bounds.
- [ ] 18.02 Handle release and explicit completion.
- [ ] 18.03 Validate invalid input.
- [ ] 18.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 18.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Continuous action stops on deletion or cancellation.

## Phase 19 — Session-based actions
**Dependencies:** Phase 18 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 19.01 Implement asynchronous operation tracking.
- [ ] 19.02 Correlate IDs before dispatch.
- [ ] 19.03 Enforce timeouts and ignore stale callbacks.
- [ ] 19.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 19.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Synchronous, delayed and duplicate callbacks tested.

## Phase 20 — Multi-stage actions
**Dependencies:** Phase 19 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 20.01 Implement stage definitions and transitions.
- [ ] 20.02 Stage-local state and validation.
- [ ] 20.03 Propagate failure.
- [ ] 20.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 20.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Stage order deterministic; failed stage prevents later effects.

## Phase 21 — Effects and chaining
**Dependencies:** Phase 20 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 21.01 Implement composable effects.
- [ ] 21.02 Host cost reservation/commit/release.
- [ ] 21.03 Guard recursion and document partial failure.
- [ ] 21.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 21.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Cycle rejected; irreversible effects never falsely reported rolled back.

## Phase 22 — Cancellation and suspension
**Dependencies:** Phase 21 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 22.01 Implement policies for release/range/LOS/disable.
- [ ] 22.02 Suspend/resume clocks.
- [ ] 22.03 Define commit interruption behavior.
- [ ] 22.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 22.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** All interruption paths terminate or resume predictably.

## Phase 23 — Channels
**Dependencies:** Phase 22 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 23.01 Implement arbitrary channel IDs.
- [ ] 23.02 Conflict and release rules.
- [ ] 23.03 Expose availability queries.
- [ ] 23.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 23.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Independent channels coexist; overlapping channels conflict.

## Phase 24 — Ownership
**Dependencies:** Phase 23 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 24.01 Implement shared/exclusive action/point/object and capacity policies.
- [ ] 24.02 Atomic acquisition.
- [ ] 24.03 Custom policy contract.
- [ ] 24.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 24.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Hierarchical conflicts and partial acquisition rollback tested.

## Phase 25 — Reservations
**Dependencies:** Phase 24 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 25.01 Implement expiry and promotion.
- [ ] 25.02 Priority interruption policy.
- [ ] 25.03 Cleanup on participant loss.
- [ ] 25.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 25.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Expired reservation cannot be promoted; no leaked tokens.

## Phase 26 — Cooldown and usage
**Dependencies:** Phase 25 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 26.01 Implement per-binding runtime counters.
- [ ] 26.02 Declared clock policy.
- [ ] 26.03 Commit only on configured outcome.
- [ ] 26.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 26.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Shared definitions unaffected; failed requests do not consume by default.

## Phase 27 — Persistence
**Dependencies:** Phase 26 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 27.01 Implement schema version and stable resolver.
- [ ] 27.02 Validate/migrate records.
- [ ] 27.03 Opt-in resumable sessions with fresh tokens.
- [ ] 27.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 27.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Round-trip, unknown IDs, corrupt data and no replay tested.

## Phase 28 — External integration
**Dependencies:** Phase 27 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 28.01 Define controller bridge and generic operation contracts.
- [ ] 28.02 Implement fake bridge.
- [ ] 28.03 Document semantic intent and scoped restrictions.
- [ ] 28.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 28.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No animation or movement code; missing/late/failed bridge handled.

## Phase 29 — Core integration gate
**Dependencies:** Phase 28 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 29.01 Exercise full lifecycle with real scenes.
- [ ] 29.02 Test deletion/reentrancy/concurrency.
- [ ] 29.03 Audit dependency and export boundaries.
- [ ] 29.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 29.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Core independently usable; all core tests pass.

## Phase 30 — Input adapter
**Dependencies:** Phase 29 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 30.01 Map configurable host input actions.
- [ ] 30.02 Forward edges and values.
- [ ] 30.03 Support disabling and multiple interactors.
- [ ] 30.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 30.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No mandatory InputMap mutation; core works without adapter.

## Phase 31 — Presentation
**Dependencies:** Phase 30 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 31.01 Implement snapshots and prompt models.
- [ ] 31.02 World/screen UI and action menu.
- [ ] 31.03 Localization and progress.
- [ ] 31.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 31.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Removing UI changes no interaction outcome.

## Phase 32 — Highlighting and audio
**Dependencies:** Phase 31 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 32.01 Implement observer-scoped highlighting.
- [ ] 32.02 Restore visuals.
- [ ] 32.03 Route optional audio feedback.
- [ ] 32.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 32.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Multiple observers and freed targets clean up safely.

## Phase 33 — Physics module
**Dependencies:** Phase 32 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 33.01 Implement bounded grab/carry constraints.
- [ ] 33.02 Push/pull/rotate behaviors.
- [ ] 33.03 Release on terminal paths.
- [ ] 33.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 33.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No lingering constraints or forces after cancellation.

## Phase 34 — Mechanical module
**Dependencies:** Phase 33 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 34.01 Implement door/drawer/switch/lever/valve state behaviors.
- [ ] 34.02 Expose host callbacks.
- [ ] 34.03 Validate limits.
- [ ] 34.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 34.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No AnimationPlayer or animation playback; state remains consistent.

## Phase 35 — Controller integration module
**Dependencies:** Phase 34 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 35.01 Inspect actual controller public API.
- [ ] 35.02 Implement host bridge mapping.
- [ ] 35.03 Test alignment/intent/milestones/restrictions.
- [ ] 35.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 35.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Real controller owns animation and movement; no private API access; blocked if API unavailable.

## Phase 36 — Cooperative module
**Dependencies:** Phase 35 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 36.01 Implement quorum/readiness.
- [ ] 36.02 Shared session and participant loss policy.
- [ ] 36.03 Timeout and cleanup.
- [ ] 36.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 36.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Missing participant prevents commit; all tokens released.

## Phase 37 — Editor foundation
**Dependencies:** Phase 36 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 37.01 Implement plugin registration and teardown.
- [ ] 37.02 Expose node/resource creation.
- [ ] 37.03 Isolate editor imports.
- [ ] 37.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 37.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Enable/disable cleanly; runtime export imports no editor code.

## Phase 38 — Inspectors and gizmos
**Dependencies:** Phase 37 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 38.01 Expose definitions and point settings.
- [ ] 38.02 Visualize ranges and directions.
- [ ] 38.03 Support undo/redo.
- [ ] 38.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 38.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Edits persist and undo correctly; invalid configs warn.

## Phase 39 — Editor tools
**Dependencies:** Phase 38 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 39.01 Implement scene validation.
- [ ] 39.02 Create interactable from existing scene.
- [ ] 39.03 Report actionable errors.
- [ ] 39.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 39.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No destructive scene edits; validation identifies fixture faults.

## Phase 40 — Debug tools
**Dependencies:** Phase 39 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 40.01 Expose candidate scores and failed conditions.
- [ ] 40.02 Session/ownership inspection.
- [ ] 40.03 Opt-in logging.
- [ ] 40.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 40.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Debug disabled has no behavioral effect; no log spam.

## Phase 41 — Demo environments
**Dependencies:** Phase 40 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 41.01 Build independent first/third-person fixtures.
- [ ] 41.02 Demonstrate manual and NPC requests.
- [ ] 41.03 Use external controller only through bridge.
- [ ] 41.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 41.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Demo assets never required by core; no AIS character animation implementation.

## Phase 42 — Example objects
**Dependencies:** Phase 41 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 42.01 Create door/container/switch/terminal/pickup/vehicle fixtures.
- [ ] 42.02 Timed and continuous actions.
- [ ] 42.03 Cooperative examples.
- [ ] 42.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 42.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Every example has reproducible setup and expected result.

## Phase 43 — Benchmarks
**Dependencies:** Phase 42 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 43.01 Create 10k idle/20k point fixtures.
- [ ] 43.02 Test 100 interactors and sessions.
- [ ] 43.03 Record candidate load and hardware.
- [ ] 43.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 43.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Repeatable measurements with frame/physics percentiles and memory.

## Phase 44 — Optimization
**Dependencies:** Phase 43 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 44.01 Profile hotspots.
- [ ] 44.02 Reduce allocations and idle processing.
- [ ] 44.03 Compare baseline and regression tests.
- [ ] 44.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 44.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Measured improvement or documented no-change; semantics preserved.

## Phase 45 — Reliability gate
**Dependencies:** Phase 44 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 45.01 Fuzz malformed requests and scene removal.
- [ ] 45.02 Test save migration and callbacks.
- [ ] 45.03 Verify cleanup and export.
- [ ] 45.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 45.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No known blocking lifecycle or ownership defects.

## Phase 46 — Networking
**Dependencies:** Phase 45 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 46.01 Implement optional server authority adapter.
- [ ] 46.02 Stable ID replication and sequence/dedup.
- [ ] 46.03 Disconnect handling.
- [ ] 46.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 46.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Clients cannot authorize effects; local mode unaffected.

## Phase 47 — Network tests
**Dependencies:** Phase 46 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 47.01 Test concurrent requests, latency and reordered messages.
- [ ] 47.02 Disconnect/reconnect.
- [ ] 47.03 Reject forged intents.
- [ ] 47.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 47.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Exactly-once authoritative commit and cleanup demonstrated.

## Phase 48 — API stabilization
**Dependencies:** Phase 47 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 48.01 Audit public names and typed signatures.
- [ ] 48.02 Document migration/version policy.
- [ ] 48.03 Remove accidental public internals.
- [ ] 48.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 48.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Public API contract tests pass; breaking changes documented.

## Phase 49 — Documentation
**Dependencies:** Phase 48 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 49.01 Write API reference and integration tutorials.
- [ ] 49.02 Document bridge setup and examples.
- [ ] 49.03 Document test commands and limitations.
- [ ] 49.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 49.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Fresh reader can install and run without undocumented steps.

## Phase 50 — Release
**Dependencies:** Phase 49 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 50.01 Approve license and engine support.
- [ ] 50.02 Package addon only.
- [ ] 50.03 Test clean install and export.
- [ ] 50.04 Record release evidence.
- [ ] 50.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 50.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** All required gates pass; unresolved optional integrations explicitly excluded.

## Mandatory cross-cutting test matrix
| Area | Required cases |
|---|---|
| Lifecycle | Invalid transition, repeated terminal request, reentrant listener, cancellation during prepare/active/commit, timeout |
| References | Freed interactor, target, point, collider and scene/world unload |
| Controller bridge | No adapter, unsupported intent, rejected request, synchronous callback, delayed callback, duplicate milestone, stale generation, cancellation acknowledgement failure |
| State | Shared Resource isolation, multiple worlds, multiple interactors, pause and time scale |
| Concurrency | Shared/exclusive conflicts, hierarchical locks, atomic acquisition, reservation expiry, channel conflicts |
| Persistence | Duplicate/missing IDs, malformed schema, migrations, committed effects not replayed |
| Packaging | Addon-only installation, optional modules absent, editor disabled, exported runtime |

## Completion record template
```text
Phase/task:
Changed files:
Tests added:
Commands and exit codes:
Acceptance evidence:
Architecture deviations (approval required):
Blockers / deferred work:
Status: pending / in progress / blocked / verified
```

All checkboxes begin unchecked. No implementation, compatibility or benchmark results are asserted by this document.
