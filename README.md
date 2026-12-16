# Advanced Interaction System (AIS)

## Purpose
AIS is a reusable, 3D Godot 4 addon through which players, NPCs, vehicles and other entities discover, select, validate and execute interactions. It is a framework, not a game or character controller. Use typed GDScript, composition over inheritance, zero mandatory third-party dependencies and no mandatory autoloads.

## Requirements and scope
- Support first-person, third-person, top-down and isometric games; manual requests must work without a camera.
- Support instant, hold, repeated, continuous, session-based, custom and multi-stage actions; multiple choices are presentation/selection, not an execution mode.
- Composable ray, shape, proximity, cone, cursor and manual detection; weighted replaceable selection; multiple interaction points and collider proxies.
- Conditions, effects, lifecycle, cancellation, suspension, channels, ownership, reservations, cooldowns, usage limits, timeouts, versioned persistence and structured results.
- Optional input, presentation, highlighting, audio, physical manipulation, mechanical behavior, cooperative, networking and editor modules. Core works without them.
- Optional server authority validates stable-ID intents; the host supplies authenticated transport and replication.

## Non-negotiable animation boundary
AIS owns no animation playback, animation assets, AnimationPlayer/AnimationTree control, skeletal manipulation, IK solver, root motion, character alignment movement or animation transitions. Character animation and movement belong to the external character controller addon. Object animation, when needed, belongs to the host object's own behavior or external animation system. AIS exposes reference transforms, requests external operations and waits for explicit completion/failure/cancellation through an adapter calling the external public API. No hard dependency on a particular controller; no invented external method names. Headless and non-character interactions must work without an adapter. See ARQUITECTURE.md for the contract.

## Responsibility boundaries
| AIS core | Optional AIS modules | Host game / external addons |
|---|---|---|
| Detection, selection, conditions, sessions, ownership, action contracts, persistence data | Input mapping, prompts, outlines, audio, generic physics/mechanics, cooperative coordination, networking adapter, editor tools | Character controller and all animation, camera, inventory, dialogue, quests, AI decisions, save files, game-specific effects |

## Installation target
Copy `addons/advanced_interaction_system/` into a Godot 4.7.2 project. The editor plugin is optional. Run `examples/quickstart_demo.tscn` to see the minimal world/interactor/interactable/request setup. See [Getting started](docs/getting-started.md) for install and setup steps and [Controller bridge integration](docs/controller-bridge.md) for the generic async boundary.

## Development rules
1. Follow ROADMAP.md in dependency order. Implement one bounded task at a time; inspect existing code before editing.
2. Treat ARQUITECTURE.md as the contract. Record proposed deviations and obtain approval for scope or public API changes; do not silently rewrite requirements.
3. Use typed GDScript, explicit dependencies, small testable modules and stable public interfaces. No circular dependencies, mandatory globals, host-specific assumptions or speculative abstractions.
4. Definitions are immutable by runtime convention; all mutable state is instance/session scoped. Never mutate shared Resources to track progress.
5. Conditions and previews have no gameplay side effects. Revalidate and acquire ownership before effects. No duplicate effects or terminal notifications.
6. Every termination path cleans up owned tokens, connections and pending external operations exactly once. Handle freed nodes, reentrancy and stale callbacks.
7. Never read hardware input in core. Never implement animation or character movement in AIS. Optional modules and editor code cannot be runtime prerequisites.
8. Avoid global per-frame scans and unnecessary allocations. Benchmark before optimization; do not claim unmeasured performance.
9. Invalid configuration must report actionable errors and disable affected functionality safely; do not swallow failures.
10. Each task requires tests, documentation updates and actual verification. Do not mark unrun tests as passing. Report commands, results, blockers and remaining risks.
11. Keep examples and test fixtures outside the distributed runtime. Test clean installation and exported runtime without editor dependencies.

## Development setup
- The project is pinned to Godot `4.7.2` in `GODOT_VERSION`; this matches the version used to check the existing project configuration.
- Run the dependency-free headless suite with `godot --headless --path . --script res://tests/run_tests.gd`.
- Verify the runner's nonzero failure behavior with `godot --headless --path . --script res://tests/run_tests.gd -- --self-test-failure`.
- GitHub Actions imports the project and runs both checks on pushes and pull requests.
- Phase 00 setup and verification evidence is recorded in `docs/verification/phase-00.md`.
- The stabilized pre-1.0 public contracts, result codes and API version policy are in `docs/contracts/core-api.md` (`API_VERSION` 0.2.0).
- Shared runtime value types are implemented under `addons/advanced_interaction_system/core/types/`; signal signatures are documented in `docs/contracts/signal-payloads.md`.
- Action definitions, bindings and instance-owned runtime state are under `addons/advanced_interaction_system/core/definitions/`.
- Request context creation and snapshot/reference validation are under `addons/advanced_interaction_system/core/context/`.
- Interactable binding registration and action queries are implemented in `addons/advanced_interaction_system/core/components/interactable_component.gd`.
- Point markers and explicit collider resolution are implemented under `addons/advanced_interaction_system/core/components/`.
- The request/query facade is implemented in `addons/advanced_interaction_system/core/components/interactor_component.gd`; manual requests need no camera or input adapter.
- Optional world-scoped registration and service injection are implemented in `addons/advanced_interaction_system/core/components/interaction_world.gd`.
- Detection candidates, custom and built-in detectors are under `addons/advanced_interaction_system/core/detection/`; physics queries use explicit collider proxies and scoped target lists.
- Candidate selection is provided by `AISInteractionSelector` in `core/selection/`, with weighted scoring, stable ties, hysteresis and manual cycling.
- Pure condition resources and nested boolean groups are under `core/conditions/`; request-local caching is scoped to one evaluation.
- Built-in conditions cover range, visibility, participant state and identity, binding availability, and injected ownership queries.
- Execution contracts provide injectable modes, authority and cost services, with explicit effect preparation and compensation outcomes.
- Optional server authority accepts transport-authenticated intents by stable interactor, object and binding IDs, enforces per-peer sequence deduplication, and clears that peer's sessions on disconnect. Offline/local execution remains independent of networking.
- `AISInteractionSessionManager` owns explicit session transitions, terminal guards, cleanup callbacks, reentrancy rejection and configurable timeouts.
- `AISInstantActionExecutor` validates requests before effects and makes repeated request IDs idempotent.
- `AISProgressActionExecutor` supports hold progress, suspend/resume, progress retention policies and repeated press-edge counting.
- `AISInteractionPersistenceService` serializes stable object IDs, binding runtime state and explicitly resumable sessions; the host owns save files and object resolution.
- `AISControllerBridge` carries safe semantic intents across a narrow host boundary. No specific controller API is assumed; projects provide the adapter for their controller.
- Optional `AISInputAdapter` maps host `InputMap` actions to semantic press/release/value signals for an assigned interactor; it never edits project input settings.
- Optional presentation modules build prompt snapshots and provide world-space labels and screen action menus with localization fallbacks and progress bars. Views emit selection intent and do not execute actions.
- Optional highlighting and audio modules track observer requests, restore original material overlays after cleanup, and route sounds from session lifecycle events.
- Optional physics interactions provide range bounded spring grabs/carries and capped push, pull and rotation impulses, with session and node teardown cleanup.
- Optional mechanical controllers provide bounded door, drawer, switch, lever and valve state with host callbacks; they do not play animations.
- Optional cooperative sessions gate host commits on participant quorum/readiness and release session reservations on completion, timeout or participant loss.
- The optional editor plugin registers custom AIS nodes, provides a definition resource creator, and removes its registrations and dialog on teardown.
- AIS inspectors report configuration validity, point gizmos draw range and direction, and a selection tool edits point range through Godot undo/redo.
- Editor tools validate scenes with path-specific repair suggestions and can attach an interactable to a selected node through undo/redo.
- The optional debug monitor snapshots candidate scores, condition failures, sessions and ownership, with logging disabled by default and rate limited when enabled.
- `examples/first_person_demo.tscn` and `examples/third_person_demo.tscn` build standalone request fixtures; both support manual player and NPC requests. Controller specific actions remain unavailable until a real API is supplied.
- `examples/example_objects.tscn` builds door, drawer, switch, container, terminal, pickup and vehicle fixtures with timed, continuous and cooperative action examples.
- Repeatable headless performance workload and environment-specific baseline are documented under `benchmarks/`.
- Session managers now schedule frame processing only while at least one session is active.
- `AISContinuousActionExecutor` validates typed bounded updates and commits only on explicit completion.
- `AISSessionOperationCoordinator` correlates async adapter callbacks before dispatch and ignores stale results after timeout or cancellation.
- `AISMultiStageExecutor` advances ordered stage resources with isolated per-stage state and stops on validation or effect failure.
- `AISCompositeEffect` and `AISInteractionChainService` support ordered effects and bounded, cycle-checked follow-up actions.
- Session interruption policies gate automatic cancellation causes, pause timeout clocks during suspension, and reject cancellation during commit.
- `AISInteractionChannelCoordinator` reserves arbitrary channels atomically and releases them with the owning session.
- `AISOwnershipCoordinator` enforces hierarchical action, point, object, shared, capacity and injected custom policies.
- Ownership reservations support expiry, priority-ordered promotion, opt-in interruption and cleanup on session loss.
- Cooldowns and use limits are isolated per binding and commit only after successful actions, following each definition's clock policy.

## Definition of done
A task is complete only when its prerequisites are met, code parses, relevant automated tests pass, negative paths are covered, contracts remain consistent and evidence is recorded. A phase cannot advance with unresolved blocking failures.

## Release decisions and limits
Godot 4.7.2 is the verified engine version. The repository proposes MIT licensing, pending maintainer approval. Benchmark results are environment-specific and are not performance guarantees. The external controller API is not supplied; concrete controller integration remains excluded until its actual documentation or source is available. See [Phase 35 status](docs/verification/phase-35.md).

## Documents
- ARQUITECTURE.md — normative technical design and public contracts.
- ROADMAP.md — ordered implementation and verification gates.
- docs/contracts/core-api.md — dependency rules, structured result codes and API version policy.
- docs/getting-started.md — clean installation and first interaction.
- docs/controller-bridge.md — synchronous and asynchronous host bridge contracts and limitations.
- docs/contracts/core-api.md — typed public API surface and version/save migration policy.
- docs/verification/ — phase acceptance evidence.
