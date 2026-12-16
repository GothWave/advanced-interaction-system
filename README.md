# Advanced Interaction System (AIS)

## Purpose
AIS is a reusable, 3D Godot 4 addon through which players, NPCs, vehicles and other entities discover, select, validate and execute interactions. It is a framework, not a game or character controller. Use typed GDScript, composition over inheritance, zero mandatory third-party dependencies and no mandatory autoloads.

## Requirements and scope
- Support first-person, third-person, top-down and isometric games; manual requests must work without a camera.
- Support instant, hold, repeated, continuous, session-based, custom and multi-stage actions; multiple choices are presentation/selection, not an execution mode.
- Composable ray, shape, proximity, cone, cursor and manual detection; weighted replaceable selection; multiple interaction points and collider proxies.
- Conditions, effects, lifecycle, cancellation, suspension, channels, ownership, reservations, cooldowns, usage limits, timeouts, versioned persistence and structured results.
- Optional input, presentation, highlighting, audio, physical manipulation, mechanical behavior, cooperative, networking and editor modules. Core works without them.
- Multiplayer authority-ready from day one; transport and replication later.

## Non-negotiable animation boundary
AIS owns no animation playback, animation assets, AnimationPlayer/AnimationTree control, skeletal manipulation, IK solver, root motion, character alignment movement or animation transitions. Character animation and movement belong to the external character controller addon. Object animation, when needed, belongs to the host object's own behavior or external animation system. AIS exposes reference transforms, requests external operations and waits for explicit completion/failure/cancellation through an adapter calling the external public API. No hard dependency on a particular controller; no invented external method names. Headless and non-character interactions must work without an adapter. See ARQUITECTURE.md for the contract.

## Responsibility boundaries
| AIS core | Optional AIS modules | Host game / external addons |
|---|---|---|
| Detection, selection, conditions, sessions, ownership, action contracts, persistence data | Input mapping, prompts, outlines, audio, generic physics/mechanics, cooperative coordination, networking adapter, editor tools | Character controller and all animation, camera, inventory, dialogue, quests, AI decisions, save files, game-specific effects |

## Installation target
Copy `addons/advanced_interaction_system/` into a compatible Godot project. Enable the editor plugin if desired. Add an interactor component to the initiating entity and an interactable component to a target; configure actions and optional points. Connect the host input or optional input adapter to the public request API. Configure a controller bridge only for actions requiring character operations. These are intended installation steps, not claims that implementation exists.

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

## Definition of done
A task is complete only when its prerequisites are met, code parses, relevant automated tests pass, negative paths are covered, contracts remain consistent and evidence is recorded. A phase cannot advance with unresolved blocking failures.

## Provisional decisions
Godot 4.x minimum minor version and license remain to be approved (MIT proposed). Benchmark workloads and scoring defaults are starting points, not guarantees. External controller API is not supplied; its concrete bridge must be verified against actual documentation/source. No implementation or tests are claimed by these planning documents.

## Documents
- ARQUITECTURE.md — normative technical design and proposed public contracts.
- ROADMAP.md — ordered implementation and verification gates.
