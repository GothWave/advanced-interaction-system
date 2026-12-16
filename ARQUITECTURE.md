# AIS — Technical architecture

Status: normative design specification. Core contracts are implemented at the stabilized pre-1.0 API; concrete external controller integration remains gated on the actual controller API. README.md defines scope; ROADMAP.md defines implementation order.

## 1. Dependency structure
Host game → public AIS API; optional modules → core; editor → runtime metadata; controller bridge → AIS contract + actual external controller API. Core never imports optional modules, editor classes or the external controller. A scene-scoped InteractionWorld may supply shared services; independent worlds must not share mutable state. Standalone components can use explicitly supplied services without an autoload.

```
addons/advanced_interaction_system/
  plugin.cfg, plugin.gd
  core/{types,components,definitions,context,detection,selection,conditions,execution,effects,sessions,concurrency,ownership,persistence,validation,events,interfaces}/
  modules/{input,presentation,highlighting,audio,physics,mechanical,cooperative,networking,controller_integration}/
  editor/{inspectors,gizmos,docks,tools,validation}/
  assets/  # no animation assets
examples/
tests/{unit,integration,regression,performance,fixtures}/
benchmarks/
docs/
```
Use AIS-prefixed global class names to avoid collisions. Names below omit prefix for readability. Keep public contracts separate from implementation details.

## 2. Scene model
```
World (Node3D)
  InteractionWorld (optional service scope)
  Character (host-owned)
    InteractorComponent (Node)
    DetectionOrigin (Marker3D)
    ControllerBridge (host implementation, optional)
  Door (host-owned Node3D)
    MeshInstance3D
    StaticBody3D / CollisionShape3D
    InteractableComponent (Node)
      InteractionPoint3D (Marker3D)
```
An interactable may expose actions directly or through multiple points. A point has a stable local ID, transform, range, angle, priority and action bindings. Collider proxies explicitly resolve physics hits to an interactable/point; deduplicate by target and point, not collider. No assumed parent depth. Interactors have explicit origins, capabilities, tags, permissions, channels and detector/selector references. Multiple interactors per entity are legal. Disabled or freed participants are invalidated safely.

## 3. Data model
| Type | Storage | Fields / invariants |
|---|---|---|
| InteractionDefinition | Resource | stable action ID, label/localization key, icon, mode, duration/count, condition tree, effects, stage definitions, cancellation/time/concurrency policies, cooldown, use limit, channels, metadata; no runtime state |
| ActionBinding | Resource/config | definition reference, binding ID, point ID or object scope, optional overrides; unique within target |
| InteractionContext | RefCounted | request ID, interactor, target, point, binding, world, input payload, capability snapshot; references validated before use |
| Candidate | RefCounted | target/point identity, distance, angle, ray hit, detector provenance, priority; deduplicated |
| ConditionResult | RefCounted | passed, reason code, localization key, parameters |
| InteractionResult | RefCounted | request/session ID, status, reason, data; exactly one terminal result per accepted session |
| InteractionSession | RefCounted | ID, context, state, stage, elapsed, progress, count, tokens, pending operation IDs, terminal guard |
| TargetRuntimeState | instance-owned | enabled bindings, cooldown deadlines, remaining uses, retained progress; never in definition |
| Reservation / OwnershipToken | service-owned | owner/session, scope key, capacity units, expiry, generation, released flag |

IDs: persistent object IDs supplied by host, local point/binding IDs stable within object, session/request IDs unique within world. Runtime instance IDs may be used for ephemeral lookup only. No external database required. Godot Resources hold definitions; dictionaries with primitive values hold serialized state.

## 4. Public API contracts
Use structured return objects rather than ambiguous booleans. Document argument types, error codes and signal ordering when implementing.
- Interactor: `query_candidates()`, `get_selected_target()`, `query_actions(target)`, `request_interaction(binding, target, payload)`, `update_interaction(session_id, input)`, `release_interaction(session_id)`, `cancel_interaction(session_id, reason)`, `suspend_interaction(session_id)`, `resume_interaction(session_id)`, `set_enabled(value)`.
- Interactable: `register_binding(binding)`, `remove_binding(id)`, `set_binding_enabled(id, enabled)`, `get_available_actions(context)`, `set_enabled(value)`.
- Services: `validate_request(context, policy)`, `try_acquire(scope, owner)`, `reserve(scope, owner, timeout)`, `release(token)`, `serialize_state()`, `restore_state(data, resolver)`.
- Signals and their payloads are specified in `docs/contracts/signal-payloads.md`. Terminal-specific signal precedes finished; state and cleanup are committed before terminal notification. No terminal signal fires twice. Query APIs return snapshots, not mutable internal collections.
- Manual requests bypass discovery only; explicit authorized bypass policy names any other skipped checks. Authority, identity and cleanup cannot be bypassed.

## 5. Detection and selection
Detector contract: collect candidates from explicit origin/context using physics queries on appropriate physics ticks. Implement ray, shape cast, proximity, cone (broad phase then angular filter), cursor (camera projection supplied by host), manual and composite detectors. Configurable masks, exclusions, range, update rate and line-of-sight policy. Respect per-point limits. Missing camera disables only camera-dependent detection. Resolve proxies and discard invalid references. No world-wide per-frame scan.
Selector contract: score normalized metrics and choose stable winner. Proposed score = weighted mean of distance desirability (30), angle (40), priority (15), direct hit (15); zero total weights uses deterministic tie-break. Define normalization/clamping, stable IDs for ties, configurable hysteresis margin and manual cycling. Lock active target by default. Visibility of unavailable actions is configurable; selection does not authorize execution. Revalidate on request even if candidate cache is stale.

## 6. Conditions, effects and execution
Conditions are pure evaluations of context; nested AND/OR/NOT with deterministic short-circuit and structured reasons. Built-ins: enabled, distance, LOS, tags, capabilities, permissions, cooldown, uses, ownership availability. Cache only with explicit invalidation or bounded lifetime; authoritative checks fresh at execution. Host implements inventory/quest conditions. Effects have explicit execution and optional compensation contracts; irreversible effects cannot be promised rollback. Costs use host reserve/commit/release interfaces. Preview never reserves or applies effects.
Modes: instant commits once; hold advances on configured clock while held; repeated counts valid press edges; continuous accepts typed numeric/vector input and updates until explicit end; session waits for external completion; custom mode implements same lifecycle. Multi-stage composition sequences modes and conditions with stage-local state. Chaining submits new validated requests with depth/visited guards; no unbounded recursion. Multiple-choice UI selects binding, not mode.

## 7. Lifecycle and time
Requested → Validating → Preparing → Active → Completing → Completed. Active ↔ Suspended. Nonterminal states may fail/cancel according to policy; invalid requests produce structured rejection. Preparing acquires channels/ownership and optionally waits for external operations. Completing revalidates required conditions and commits effects/costs according to documented order. A terminal guard prevents duplicate commitment; queue or reject reentrant transitions. Cancellation during irreversible commit is deferred or rejected explicitly. Cleanup releases only session-owned resources, disconnects callbacks and invalidates operation generations before notifying listeners. Handle participant deletion, scene exit, timeout, disable, adapter failure and exceptions represented as error results. No indefinite waiting: finite configurable external-operation timeout. Hold progress reset by default; optional retained/decaying state keyed by binding and interactor. Clock policy explicitly selects game-scaled or real elapsed time and pause behavior; cooldowns and reservation expiry use declared clocks. Suspension stops progress by default.

## 8. External character controller integration — mandatory boundary
AIS does not play animations, manipulate AnimationPlayer/AnimationTree, implement IK, root motion, character movement or alignment. It also does not own object animation playback. Generic mechanical behaviors may change mechanical state/physics transforms, but must not become animation controllers.

Define a replaceable `CharacterControllerBridge` interface with proposed AIS-side operations:
- `supports_operation(kind)` → bool.
- `request_operation(operation_request)` → accepted/rejected result plus operation ID. Request includes session ID, operation kind (alignment, animation intent, IK target, restriction), semantic intent ID, reference transforms, timeout and metadata. No hardcoded external animation clip names in core.
- `cancel_operation(operation_id, reason)` → acknowledgement; idempotent.
- `release_restriction(token)` → releases only the associated external restriction.
- Events `operation_completed(id, result)`, `operation_failed(id, reason)`, `operation_cancelled(id)`, optional semantic milestone event. Correlate by session and generation; ignore late/duplicate events. Register correlation before invoking an API that might complete synchronously.

Concrete bridge maps these AIS contracts to the actual external character controller's public API. The controller addon owns execution, animations, alignment, IK, movement and transitions. Host maps semantic intents to controller-specific assets/settings. AIS may wait for a milestone before committing an effect, but never plays a clip itself. Required unsupported operations fail before effects; optional operations may be skipped only by explicit policy. No bridge is needed for non-character actions. Cancellation requests external cleanup; AIS cannot guarantee the external controller honors it, so report failure and release AIS-owned state. Use a fake bridge for tests; actual integration requires real controller API inspection. Do not invent method names or access private controller internals.

Example: door action requests alignment and semantic `open_door` intent → bridge calls controller API → controller emits milestone → AIS commits door effect once → controller completes → AIS releases scoped restrictions and finishes. If object animation is desired, host door behavior handles it independently and reports completion via the generic external-operation contract.

## 9. Concurrency and authority
Policies: shared, exclusive action, exclusive point, exclusive object, limited capacity, cooperative, custom. Hierarchical conflict checks must account for object-wide vs point/action locks. Channels are arbitrary IDs, not hardcoded hands. Acquire all required resources atomically in stable order or release partial acquisitions. Reservation expiry, promotion and release are explicit and idempotent. Cooperative sessions require participant quorum, readiness, timeout and participant-loss policy. Priority interruption is opt-in; never interrupt irreversible commit. Authority interface validates requests before state mutation; local authority default. Later server validates identity, range, conditions, ownership and effects; clients submit intents, not trusted results. Replication uses stable IDs, sequence numbers and deduplication; disconnect cleans reservations and sessions. Transport is optional.

The optional networking adapter is server-side and transport-neutral. A transport endpoint passes its authenticated peer ID with an intent containing stable interactor/object/binding IDs, a monotonic per-peer sequence and a safe primitive payload. The server resolves IDs in its scoped world and runs the ordinary instant executor with server authority validation before effects. Duplicate sequences replay the cached structured result; unknown or stale sequences are rejected. Each connection receives a fresh request-ID generation so a reconnect cannot collide with an executor's earlier idempotency cache. Disconnect removes the peer mapping, cached responses and active sessions for its interactor. The adapter does not provide a transport or replicate arbitrary scene state; projects remain responsible for peer authentication and transport RPC configuration.

## 10. Persistence schema
```
{schema_version: 1, objects: [{object_id, bindings: [{binding_id,
 enabled, remaining_uses, cooldown_remaining, retained_progress}]}],
 resumable_sessions: []}
```
Only serializable primitives and stable IDs; no Node references or live tokens. Host owns save files and object resolver. Restore validates schema, duplicates, ranges, unknown IDs and migrations before applying; report skipped records. Restore sessions only for explicitly resumable modes with fresh validation, new tokens and external operation renegotiation. Never replay committed effects. Default excludes unfinished sessions. Document clock semantics for offline elapsed time.

## 11. Optional modules
Input adapter maps host-configured actions to press/release/update; no mandatory InputMap edits. Presentation observes snapshots/signals, supports world/screen prompts, localized labels, unavailable reasons, menus and progress. Highlighting restores original visual state and supports multiple observers. Audio reacts to lifecycle events. Physics module uses bounded forces/constraints and releases them on all terminal paths; mechanical module provides doors, drawers, switches, valves and levers via state/physics or host callbacks, not animation playback. Cooperative and networking modules use public core services. Editor plugin offers inspectors, gizmos, creation tools, validation and debug views; no runtime editor dependency.

## 12. Reliability and verification
Unit-test pure policies; integration-test real scenes and physics ticks; regression-test every fixed bug. Test synchronous/late bridge callbacks, missing bridge, cancellation, freed nodes, simultaneous requests, duplicate IDs, resource sharing, pause, save migration and reentrancy. Use a dependency-free headless test runner with nonzero failure exit; pin engine version before implementing CI. Proposed benchmark workloads: 10k idle objects, 20k points, 100 active interactors, 100 sessions, 200 nearby candidates/interactor. Record hardware, engine, tick rates, frame/physics percentiles and memory; no performance guarantees until measured. Runtime diagnostics opt-in; no per-frame log spam. Verify clean addon-only installation and export.
