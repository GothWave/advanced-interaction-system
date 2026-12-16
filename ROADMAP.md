# AIS — Development roadmap

## Execution protocol
This roadmap is ordered. Phase N depends on all earlier applicable phases unless explicitly deferred. Do not implement later modules to work around incomplete core contracts. The external controller integration phase requires the actual controller API; if unavailable, retain the fake bridge and mark real integration blocked, never fabricate compatibility. Independent later work may proceed only with a recorded exception; release must disclose excluded integration.

For every task: inspect existing code and contracts; write or update tests; implement the smallest complete change; run headless parse and relevant tests; update documentation; record changed files, commands, exit codes and remaining risks. A failed gate blocks dependent work. Do not claim tests were run when tools or engine are unavailable. Use README.md and ARQUITECTURE.md as normative scope.

## Phase gates
Core milestone: phase 29. Optional single-player modules: phases 30–36. Tooling and hardening: phases 37–45. Networking: phases 46–47. Release: phases 48–50. All numbering is zero-based.

## Phase 00 — Project setup
**Dependencies:** None; establish baseline.

**Implementation tasks**

- [x] 00.01 Pin Godot version after checking host compatibility.
- [x] 00.02 Establish folder layout and naming.
- [x] 00.03 Configure headless test runner and baseline CI.
- [x] 00.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 00.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Clean project imports; runner reports deliberate failure with nonzero exit.

## Phase 01 — Core contracts
**Dependencies:** Phase 00 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 01.01 Define dependency graph.
- [x] 01.02 Specify public interfaces and error codes.
- [x] 01.03 Establish API version policy.
- [x] 01.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 01.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Dependency audit shows no optional or host imports in core.

## Phase 02 — Shared types
**Dependencies:** Phase 01 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 02.01 Implement IDs, enums, structured results and typed payloads.
- [x] 02.02 Validate malformed data.
- [x] 02.03 Document signal payloads.
- [x] 02.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 02.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Invalid values rejected; IDs and results round-trip.

## Phase 03 — Definitions
**Dependencies:** Phase 02 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 03.01 Implement action and binding Resources.
- [x] 03.02 Validate defaults and unique local IDs.
- [x] 03.03 Separate runtime state.
- [x] 03.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 03.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Two objects sharing a definition never share mutable progress.

## Phase 04 — Context
**Dependencies:** Phase 03 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 04.01 Build context factory and reference validation.
- [x] 04.02 Snapshot request payload.
- [x] 04.03 Define capability queries.
- [x] 04.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 04.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Freed participants and malformed requests fail safely.

## Phase 05 — Interactable components
**Dependencies:** Phase 04 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 05.01 Register bindings.
- [x] 05.02 Implement enable/disable and dynamic action changes.
- [x] 05.03 Emit change notifications.
- [x] 05.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 05.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Adding/removing bindings updates queries without stale references.

## Phase 06 — Points and proxies
**Dependencies:** Phase 05 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 06.01 Implement point markers and local overrides.
- [x] 06.02 Resolve collider proxies.
- [x] 06.03 Deduplicate hits.
- [x] 06.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 06.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Multi-door fixture resolves correct point despite multiple colliders.

## Phase 07 — Interactor components
**Dependencies:** Phase 06 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 07.01 Implement public request/query facade.
- [x] 07.02 Configure origins, tags and channels.
- [x] 07.03 Handle disable and exit.
- [x] 07.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 07.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Non-character entity works without camera or input.

## Phase 08 — World services
**Dependencies:** Phase 07 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 08.01 Implement optional scoped registry and explicit service injection.
- [x] 08.02 Handle registration lifecycle.
- [x] 08.03 Isolate worlds.
- [x] 08.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 08.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Two worlds cannot see or mutate each other's state.

## Phase 09 — Detection contracts
**Dependencies:** Phase 08 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 09.01 Define candidate snapshots and detector interface.
- [x] 09.02 Implement update scheduling and filtering.
- [x] 09.03 Validate origin.
- [x] 09.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 09.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Custom detector works without core edits; no global scans.

## Phase 10 — Built-in detectors
**Dependencies:** Phase 09 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 10.01 Implement ray/shape/proximity.
- [x] 10.02 Implement cone/cursor/manual.
- [x] 10.03 Compose and deduplicate with LOS checks.
- [x] 10.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 10.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Physics fixtures cover obstacles, masks, range and missing camera.

## Phase 11 — Selection
**Dependencies:** Phase 10 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 11.01 Implement normalized weighted score.
- [x] 11.02 Deterministic ties and hysteresis.
- [x] 11.03 Manual cycling and target locking.
- [x] 11.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 11.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Equal scores stable; small changes do not flicker; active target locked.

## Phase 12 — Condition framework
**Dependencies:** Phase 11 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 12.01 Implement pure condition interface.
- [x] 12.02 Nested boolean groups.
- [x] 12.03 Structured failures and cache policy.
- [x] 12.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 12.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Truth tables pass; previews cause no state changes.

## Phase 13 — Built-in conditions
**Dependencies:** Phase 12 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 13.01 Implement range/LOS/enabled.
- [x] 13.02 Tags/capabilities/permissions.
- [x] 13.03 Cooldown/use/ownership queries.
- [x] 13.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 13.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Fresh validation rejects stale candidate state.

## Phase 14 — Execution contracts
**Dependencies:** Phase 13 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 14.01 Define modes and effect interfaces.
- [x] 14.02 Define authority and cost hooks.
- [x] 14.03 Specify commit and compensation semantics.
- [x] 14.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 14.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Fake mode and effect integrate without host dependency.

## Phase 15 — Session lifecycle
**Dependencies:** Phase 14 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 15.01 Implement explicit transitions and terminal guard.
- [x] 15.02 Add clock/timeouts and cleanup.
- [x] 15.03 Queue or reject reentrant requests.
- [x] 15.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 15.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Transition matrix tested; each terminal path emits once and cleans up.

## Phase 16 — Instant actions
**Dependencies:** Phase 15 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 16.01 Implement immediate execution.
- [x] 16.02 Validate before commit.
- [x] 16.03 Guard duplicate requests.
- [x] 16.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 16.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** One accepted action commits once; rejection commits nothing.

## Phase 17 — Hold and repeated
**Dependencies:** Phase 16 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 17.01 Implement press/release and elapsed progress.
- [x] 17.02 Count valid edges.
- [x] 17.03 Implement reset/retain/decay policies.
- [x] 17.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 17.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Pause and cancellation behavior match configuration; no duplicate count.

## Phase 18 — Continuous actions
**Dependencies:** Phase 17 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 18.01 Implement typed updates and bounds.
- [x] 18.02 Handle release and explicit completion.
- [x] 18.03 Validate invalid input.
- [x] 18.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 18.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Continuous action stops on deletion or cancellation.

## Phase 19 — Session-based actions
**Dependencies:** Phase 18 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 19.01 Implement asynchronous operation tracking.
- [x] 19.02 Correlate IDs before dispatch.
- [x] 19.03 Enforce timeouts and ignore stale callbacks.
- [x] 19.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 19.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Synchronous, delayed and duplicate callbacks tested.

## Phase 20 — Multi-stage actions
**Dependencies:** Phase 19 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 20.01 Implement stage definitions and transitions.
- [x] 20.02 Stage-local state and validation.
- [x] 20.03 Propagate failure.
- [x] 20.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 20.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Stage order deterministic; failed stage prevents later effects.

## Phase 21 — Effects and chaining
**Dependencies:** Phase 20 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 21.01 Implement composable effects.
- [x] 21.02 Host cost reservation/commit/release.
- [x] 21.03 Guard recursion and document partial failure.
- [x] 21.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 21.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Cycle rejected; irreversible effects never falsely reported rolled back.

## Phase 22 — Cancellation and suspension
**Dependencies:** Phase 21 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 22.01 Implement policies for release/range/LOS/disable.
- [x] 22.02 Suspend/resume clocks.
- [x] 22.03 Define commit interruption behavior.
- [x] 22.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 22.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** All interruption paths terminate or resume predictably.

## Phase 23 — Channels
**Dependencies:** Phase 22 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 23.01 Implement arbitrary channel IDs.
- [x] 23.02 Conflict and release rules.
- [x] 23.03 Expose availability queries.
- [x] 23.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 23.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Independent channels coexist; overlapping channels conflict.

## Phase 24 — Ownership
**Dependencies:** Phase 23 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 24.01 Implement shared/exclusive action/point/object and capacity policies.
- [x] 24.02 Atomic acquisition.
- [x] 24.03 Custom policy contract.
- [x] 24.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 24.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Hierarchical conflicts and partial acquisition rollback tested.

## Phase 25 — Reservations
**Dependencies:** Phase 24 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 25.01 Implement expiry and promotion.
- [x] 25.02 Priority interruption policy.
- [x] 25.03 Cleanup on participant loss.
- [x] 25.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 25.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Expired reservation cannot be promoted; no leaked tokens.

## Phase 26 — Cooldown and usage
**Dependencies:** Phase 25 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 26.01 Implement per-binding runtime counters.
- [x] 26.02 Declared clock policy.
- [x] 26.03 Commit only on configured outcome.
- [x] 26.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 26.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Shared definitions unaffected; failed requests do not consume by default.

## Phase 27 — Persistence
**Dependencies:** Phase 26 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 27.01 Implement schema version and stable resolver.
- [x] 27.02 Validate/migrate records.
- [x] 27.03 Opt-in resumable sessions with fresh tokens.
- [x] 27.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 27.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Round-trip, unknown IDs, corrupt data and no replay tested.

## Phase 28 — External integration
**Dependencies:** Phase 27 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 28.01 Define controller bridge and generic operation contracts.
- [x] 28.02 Implement fake bridge.
- [x] 28.03 Document semantic intent and scoped restrictions.
- [x] 28.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 28.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No animation or movement code; missing/late/failed bridge handled.

## Phase 29 — Core integration gate
**Dependencies:** Phase 28 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 29.01 Exercise full lifecycle with real scenes.
- [x] 29.02 Test deletion/reentrancy/concurrency.
- [x] 29.03 Audit dependency and export boundaries.
- [x] 29.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 29.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Core independently usable; all core tests pass.

## Phase 30 — Input adapter
**Dependencies:** Phase 29 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 30.01 Map configurable host input actions.
- [x] 30.02 Forward edges and values.
- [x] 30.03 Support disabling and multiple interactors.
- [x] 30.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 30.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No mandatory InputMap mutation; core works without adapter.

## Phase 31 — Presentation
**Dependencies:** Phase 30 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 31.01 Implement snapshots and prompt models.
- [x] 31.02 World/screen UI and action menu.
- [x] 31.03 Localization and progress.
- [x] 31.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 31.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Removing UI changes no interaction outcome.

## Phase 32 — Highlighting and audio
**Dependencies:** Phase 31 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 32.01 Implement observer-scoped highlighting.
- [x] 32.02 Restore visuals.
- [x] 32.03 Route optional audio feedback.
- [x] 32.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 32.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Multiple observers and freed targets clean up safely.

## Phase 33 — Physics module
**Dependencies:** Phase 32 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 33.01 Implement bounded grab/carry constraints.
- [x] 33.02 Push/pull/rotate behaviors.
- [x] 33.03 Release on terminal paths.
- [x] 33.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 33.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No lingering constraints or forces after cancellation.

## Phase 34 — Mechanical module
**Dependencies:** Phase 33 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 34.01 Implement door/drawer/switch/lever/valve state behaviors.
- [x] 34.02 Expose host callbacks.
- [x] 34.03 Validate limits.
- [x] 34.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 34.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No AnimationPlayer or animation playback; state remains consistent.

## Phase 35 — Controller integration module
**Dependencies:** Phase 34 gate and relevant earlier contracts.

**Status:** Blocked for concrete controller integration. No target controller addon, source, or public API is present in this project. Keep the Phase 28 fake bridge, do not invent compatibility, and continue only with independent later modules under the execution protocol exception. Release must disclose the excluded controller integration.

**Implementation tasks**

- [ ] 35.01 Inspect actual controller public API.
- [ ] 35.02 Implement host bridge mapping.
- [ ] 35.03 Test alignment/intent/milestones/restrictions.
- [ ] 35.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [ ] 35.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Real controller owns animation and movement; no private API access; blocked if API unavailable.

## Phase 36 — Cooperative module
**Dependencies:** Phase 35 gate and relevant earlier contracts.

**Dependency exception:** Phase 35 concrete controller integration remains blocked as recorded in `docs/verification/phase-35.md`. Cooperative coordination is independent of controller APIs and proceeds under the roadmap execution protocol exception.

**Implementation tasks**

- [x] 36.01 Implement quorum/readiness.
- [x] 36.02 Shared session and participant loss policy.
- [x] 36.03 Timeout and cleanup.
- [x] 36.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 36.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Missing participant prevents commit; all tokens released.

## Phase 37 — Editor foundation
**Dependencies:** Phase 36 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 37.01 Implement plugin registration and teardown.
- [x] 37.02 Expose node/resource creation.
- [x] 37.03 Isolate editor imports.
- [x] 37.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 37.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Enable/disable cleanly; runtime export imports no editor code.

## Phase 38 — Inspectors and gizmos
**Dependencies:** Phase 37 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 38.01 Expose definitions and point settings.
- [x] 38.02 Visualize ranges and directions.
- [x] 38.03 Support undo/redo.
- [x] 38.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 38.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Edits persist and undo correctly; invalid configs warn.

## Phase 39 — Editor tools
**Dependencies:** Phase 38 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 39.01 Implement scene validation.
- [x] 39.02 Create interactable from existing scene.
- [x] 39.03 Report actionable errors.
- [x] 39.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 39.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No destructive scene edits; validation identifies fixture faults.

## Phase 40 — Debug tools
**Dependencies:** Phase 39 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 40.01 Expose candidate scores and failed conditions.
- [x] 40.02 Session/ownership inspection.
- [x] 40.03 Opt-in logging.
- [x] 40.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 40.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Debug disabled has no behavioral effect; no log spam.

## Phase 41 — Demo environments
**Dependencies:** Phase 40 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 41.01 Build independent first/third-person fixtures.
- [x] 41.02 Demonstrate manual and NPC requests.
- [x] 41.03 Use external controller only through bridge.
- [x] 41.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 41.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Demo assets never required by core; no AIS character animation implementation.

## Phase 42 — Example objects
**Dependencies:** Phase 41 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 42.01 Create door/container/switch/terminal/pickup/vehicle fixtures.
- [x] 42.02 Timed and continuous actions.
- [x] 42.03 Cooperative examples.
- [x] 42.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 42.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Every example has reproducible setup and expected result.

## Phase 43 — Benchmarks
**Dependencies:** Phase 42 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 43.01 Create 10k idle/20k point fixtures.
- [x] 43.02 Test 100 interactors and sessions.
- [x] 43.03 Record candidate load and hardware.
- [x] 43.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 43.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Repeatable measurements with frame/physics percentiles and memory.

## Phase 44 — Optimization
**Dependencies:** Phase 43 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 44.01 Profile hotspots.
- [x] 44.02 Reduce allocations and idle processing.
- [x] 44.03 Compare baseline and regression tests.
- [x] 44.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 44.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Measured improvement or documented no-change; semantics preserved.

## Phase 45 — Reliability gate
**Dependencies:** Phase 44 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 45.01 Fuzz malformed requests and scene removal.
- [x] 45.02 Test save migration and callbacks.
- [x] 45.03 Verify cleanup and export.
- [x] 45.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 45.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** No known blocking lifecycle or ownership defects.

## Phase 46 — Networking
**Dependencies:** Phase 45 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 46.01 Implement optional server authority adapter.
- [x] 46.02 Stable ID replication and sequence/dedup.
- [x] 46.03 Disconnect handling.
- [x] 46.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 46.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Clients cannot authorize effects; local mode unaffected.

## Phase 47 — Network tests
**Dependencies:** Phase 46 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 47.01 Test concurrent requests, latency and reordered messages.
- [x] 47.02 Disconnect/reconnect.
- [x] 47.03 Reject forged intents.
- [x] 47.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 47.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Exactly-once authoritative commit and cleanup demonstrated.

## Phase 48 — API stabilization
**Dependencies:** Phase 47 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 48.01 Audit public names and typed signatures.
- [x] 48.02 Document migration/version policy.
- [x] 48.03 Remove accidental public internals.
- [x] 48.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 48.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Public API contract tests pass; breaking changes documented.

## Phase 49 — Documentation
**Dependencies:** Phase 48 gate and relevant earlier contracts.

**Implementation tasks**

- [x] 49.01 Write API reference and integration tutorials.
- [x] 49.02 Document bridge setup and examples.
- [x] 49.03 Document test commands and limitations.
- [x] 49.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 49.91 Review architectural boundaries, update public contract documentation and record verification evidence.

**Acceptance gate:** Fresh reader can install and run without undocumented steps.

## Phase 50 — Release
**Dependencies:** Phase 49 gate and relevant earlier contracts.

**Implementation tasks**

- [ ] 50.01 Approve release license. **MIT is proposed; maintainer approval is pending.**
- [x] 50.01a Confirm engine support: Godot 4.7.2 is pinned and verified.
- [x] 50.02 Package addon only.
- [x] 50.03 Test clean install and export.
- [x] 50.04 Record release evidence.
- [x] 50.90 Add unit/integration coverage for the listed behavior and failure paths; run relevant regression suite.
- [x] 50.91 Review architectural boundaries, update public contract documentation and record verification evidence.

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
