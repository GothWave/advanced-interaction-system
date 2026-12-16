# AIS core API contract

Status: stabilized pre-1.0 contract at API version 0.2.0. The normative scope remains in `README.md` and `ARQUITECTURE.md`; integration examples follow in the public API reference.

## Dependency direction

```text
Host game ───────────────► AIS public API
Optional AIS modules ────► AIS core public API
AIS editor tools ────────► AIS runtime metadata + Godot editor APIs
AIS core ────────────────► Godot runtime APIs only
Controller bridge ───────► AIS bridge contract + host controller's public API
```

- Core does not load or name optional modules, editor APIs, a host game's classes, or a controller addon.
- Optional modules depend on core contracts. Core never imports optional modules.
- Editor code is isolated from runtime code. Runtime scenes and exported games do not need editor scripts.
- Host code may depend on AIS public contracts; AIS core does not call into host code directly. Host-specific behavior is supplied through explicit interfaces/callbacks.
- The controller bridge is an optional host implementation. AIS defines no controller-specific method names or assets.
- No mandatory autoload, third-party runtime dependency, global scan, or shared mutable world state is introduced.

The current `core/` tree has no runtime scripts. `tests/unit/test_core_dependency_boundary.gd` checks the boundary as scripts are added, and the CI runner executes that check.

Shared IDs, enums, results, and payloads live in `core/types/` and are implemented in Phase 02. Signal argument types and ordering are specified in `signal-payloads.md`.

Action definitions and bindings are Resources under `core/definitions/`. Definitions hold configuration only; cooldown deadlines, remaining uses, enable state, and retained progress belong to a distinct `AISBindingRuntimeState` instance per binding instance. Bindings have unique target-local IDs, optional point IDs, and a whitelist of typed overrides (`label`, `duration_seconds`, `cooldown_seconds`, `maximum_uses`, `channels`).

`AISInteractionContext.create(...)` captures the request ID, live participants, binding, optional point/world, typed input snapshot, and boolean capability snapshot. `validate_references()` rechecks Nodes before use, so an otherwise valid context becomes stale after a participant is freed. A point-scoped binding requires a point descendant of the target. Context accessors return copies of payload/capability data.

`AISInteractableComponent` owns its binding registry and one `AISBindingRuntimeState` per registered binding. Registration validates before mutation; duplicate IDs are rejected. `get_available_actions(context)` returns a fresh ordered snapshot filtered by context identity, component/binding enable state, basic definition validity, and remaining uses. Conditions and cooldown clocks join the availability filter in their dependency phases. `actions_changed(component, binding_ids)` contains currently enabled and unexhausted binding IDs.

`AISInteractionPoint3D` owns a stable target-local point ID, local transform, range, angle and priority. A binding with a point ID appears only when context names that point. `AISInteractionColliderProxy` is a Node component that maps a concrete physics collider to an interactable and optional point. Detectors supply explicit proxy collections; there is no parent-depth assumption or global registry. Resolutions deduplicate on target instance plus point ID, so separate colliders on one point resolve once while distinct points remain distinct.

`AISInteractorComponent` owns optional origin, tags, capabilities, permissions, channels, candidate snapshot, selection and an injectable request service. The origin is required only for camera/origin-dependent detectors; explicit `request_interaction(binding, target, payload, point)` never reads hardware input or requires a camera. A handler receives one validated `AISInteractionContext` and must return an `AISInteractionResult`. Until execution/session services are implemented, session update/release/cancel/suspend/resume calls return `NOT_FOUND` for unknown sessions.

`AISInteractionWorld` is an optional scene-scoped registry. Hosts explicitly register live interactors and interactables; target registration requires a host-supplied stable object ID. Registrations use weak references and disconnect on manual removal or `tree_exiting`. IDs and request handlers are local to one world. A component already claimed by another world is rejected; identical object IDs in separate worlds are independent. No autoload or scene-wide scan is required.

`AISInteractionDetector` is a replaceable Resource contract. It validates against the interactor and explicit origin, then returns candidate snapshots; custom detectors extend this contract without editing core. An interactor schedules detectors at its configured interval on physics ticks, caps candidate counts, validates results, and deduplicates on target/point identity. Manual requests bypass discovery. Candidate snapshots carry target/point references, optional stable target ID, distance, angle, priority, direct-hit state, detector provenance and primitive details.

Built-in detectors are `AISRayDetector`, `AISShapeDetector`, `AISProximityDetector`, `AISConeDetector`, `AISCursorDetector`, `AISManualDetector`, and `AISCompositeDetector`. Ray/shape/cursor queries require explicit collider proxies; proximity uses an explicitly supplied target list or an `AISInteractionWorld` registry; manual detection uses an explicitly supplied target list. Cursor detection requires a host-supplied `Camera3D` and safely reports `ADAPTER_UNAVAILABLE` when it is missing. Composite detection merges child detector results and preserves their source IDs while deduplicating target/point pairs. Physics detector configuration is supplied explicitly by the host; core performs no global scene scan.

`AISInteractionSelector` scores normalized distance, angle, priority and direct-hit metrics using configurable weights. Stable target/point IDs break equal-score ties; configurable hysteresis retains a near-equal current target. `AISInteractorComponent.selector` enables automatic selection from the latest candidate snapshot, `set_selection_locked()` pins a valid current candidate, and `cycle_selection(direction)` supports manual cycling. Selection is a discovery convenience and does not authorize requests.

Conditions extend `AISInteractionCondition.evaluate_in(AISConditionEvaluation)` and return `AISConditionResult` values with pass state, reason/localization fields, safe parameters and nested child outcomes. `AISConditionGroup` supports short-circuiting `ALL`, `ANY` and single-child `NOT` trees; cyclic trees are rejected. Evaluations are read-only by contract. `REQUEST_LOCAL` cache entries live only within one `AISConditionEvaluation`; the default is no cache, and previews use the same pure evaluation path.

Built-in conditions include `AISRangeCondition`, `AISLineOfSightCondition`, `AISEnabledCondition`, `AISIdentityCondition` for tags/capabilities/permissions, `AISAvailabilityCondition` for runtime enabled/use/cooldown state, and `AISOwnershipCondition` for an injected `is_available(context)` query. LOS uses explicit collider proxies. Ownership and physics dependencies report unavailable outcomes when their services or scene context are absent.

Execution adapters are host-neutral Resources: `AISInteractionMode` defines validate/begin/update/release; `AISInteractionEffect` defines prepare/commit/compensate; `AISInteractionAuthority` validates requests; and `AISInteractionCost` reserves, commits and releases host costs. `AISInteractionEffectTransaction` prepares all effects before committing in definition order. On a failed commit it compensates prior effects in reverse order when supported. It reports `PARTIAL_COMMIT` if any prior effect is irreversible or compensation fails; AIS does not claim rollback for irreversible host actions.

`AISInteractionSessionManager` owns session state. Sessions follow requested → validating → preparing → active, with explicit suspend/resume and completing transitions. The terminal guard allows one completed, failed or cancelled outcome. Cleanup callbacks run in reverse registration order before terminal signals; invalid transitions and reentrant manager operations return structured errors. Game-scaled and realtime clocks enforce finite timeouts.

`AISInteractionPersistenceService` serializes schema version 1 using world object IDs and per-interactor `persistent_id` values. It records binding enable/use/cooldown state and only active sessions whose definitions set `resumable`. Restore validates records before applying them, skips unknown IDs, and creates new session IDs after current bindings resolve. It does not replay effects. Save storage and object creation/resolution remain host responsibilities; sessions involving points or missing stable IDs are omitted.

`AISControllerBridge.execute_intent(semantic_intent, context)` is a generic, host implemented boundary. The context is safe payload data; the bridge returns a structured result and can cancel a scoped operation. AIS does not infer controller methods or manipulate controller internals. Projects must supply and verify their own adapter against the chosen controller API.

`AISInstantActionExecutor` accepts instant-mode contexts only. It revalidates references, target and binding availability, authority and all configured conditions before reserving costs or committing effects. It commits binding uses and cooldown deadlines after successful effects. Request IDs are idempotent: a repeated completed request returns its stored result without repeating side effects; in-flight reentrancy returns `BUSY`. If cost commit fails after effects succeed, the executor reports `PARTIAL_COMMIT`.

`AISProgressActionExecutor` handles hold and repeated modes through sessions. Hold progress advances only while active and pressed; suspension pauses it. Releasing an incomplete hold applies its definition's reset, retain or linear time-decay policy. Repeated actions count rising press edges and commit once after `repeat_count`; a held input cannot count twice. Conditions, authority and binding availability are revalidated before effects commit.

`AISContinuousActionExecutor` accepts only finite scalar or Vector2/3/4 values matching the definition's exact bound type and per-component minimum/maximum. Invalid values do not replace the session's latest input. Updates never commit effects; `complete(session_id)` revalidates and commits once, while explicit cancellation or participant deletion ends the session and rejects later updates.

`AISExternalOperationBridge` and `AISSessionOperationCoordinator` handle session-scoped asynchronous work. The coordinator registers a unique operation ID and generation before dispatch, ignores duplicate/late callbacks after resolution or cancellation, cancels pending work on session termination, and enforces finite realtime operation deadlines. Adapters return dispatch acceptance through `request_operation()` and signal eventual completion/failure separately.

`AISInteractionStage` defines a stable stage ID, stage-local conditions/effects and primitive metadata. `AISMultiStageExecutor` validates the ordered stage list before starting, owns a defensive stage-state dictionary per session stage, revalidates before each advancement, and commits effects in definition order. A failed later stage stops subsequent effects and returns `PARTIAL_COMMIT` if earlier stages already committed.

`AISCompositeEffect` composes child effects in order. `AISInteractionChainService` submits follow-up contexts through an injected host/executor handler and carries an `AISInteractionChainContext` with visited target/binding pairs and a maximum depth. Cycles and excessive depth fail before dispatch. Chained effects remain subject to the same validation and partial-commit rules as direct actions.

Cancellation triggers map to the definition's `INPUT_RELEASE`, `RANGE_EXIT`, `LOS_LOSS` and `DISABLED` flags. Explicit user cancellation remains available independently of those trigger flags. Suspension pauses both game-scaled and realtime timeout accumulation; resume continues with remaining time. Session managers return `BUSY` for cancellation during a commit, so irreversible work is never interrupted mid-commit.

`AISInteractionChannelCoordinator` atomically reserves arbitrary definition channel IDs for sessions in stable sorted order. Any conflict rejects the full request without partial ownership. Independent channels may run concurrently; availability/owner queries expose current reservations. Session terminal cleanup releases every channel it owns.

`AISOwnershipCoordinator` supports shared, exclusive action, exclusive point, exclusive object, limited-capacity and custom policy requests. Object locks conflict with descendant action/point scopes; point locks conflict on the same point; action locks conflict on the same binding. `acquire_many()` validates all scopes before creating any token, preventing partial acquisition. Tokens are session-owned and released on every terminal path.

`reserve()` queues conflicting ownership requests with a finite realtime deadline and priority. Released scopes promote the highest-priority live waiter, preserving FIFO order for ties. Expired, cancelled or participant-lost reservations are removed before promotion. Priority interruption is opt-in and cancels only lower-priority owners; the default never interrupts an active session.

Cooldown and remaining-use counters live in per-binding `AISBindingRuntimeState`, so bindings that share a definition never share mutable counters. Successful execution decrements finite uses and starts cooldown; rejected requests and failed effects leave both untouched. Realtime cooldowns use monotonic deadlines; game-scaled cooldowns count processed game time and pause with the scene.

## Public surface

Public names use the `AIS` prefix. The signatures below are the implemented public surface. Methods beginning with `_` are internal implementation details. Query methods return snapshots and do not mutate gameplay state. Requests return structured results, including rejected requests, rather than ambiguous booleans.

### Interactor

| Method | Contract |
|---|---|
| `query_candidates() -> Array[AISInteractionCandidate]` | Return the current candidate snapshot. |
| `query_actions(target: AISInteractableComponent, point: AISInteractionPoint3D = null) -> Array[AISActionBinding]` | Return actions visible to this interactor at an optional point. |
| `get_selected_target() -> AISInteractableComponent` | Return the selected target or `null`. |
| `set_selected_target(target: AISInteractableComponent) -> AISInteractionResult` | Set or clear selection after reference validation. |
| `set_selection_locked(value: bool) -> AISInteractionResult` | Lock or unlock the current valid selection. |
| `cycle_selection(direction: int) -> AISInteractionResult` | Move selection in candidate order. |
| `request_interaction(binding: AISActionBinding, target: AISInteractableComponent, payload: Variant = null, point: AISInteractionPoint3D = null) -> AISInteractionResult` | Submit an explicit validated request; bypass discovery only. |
| `update_interaction(session_id: StringName, input_value: Variant) -> AISInteractionResult` | Submit mode input through the installed session service. |
| `release_interaction(session_id: StringName) -> AISInteractionResult` | Report release to the installed session service. |
| `cancel_interaction(session_id: StringName, reason: StringName = &"requested") -> AISInteractionResult` | Request session cancellation. |
| `suspend_interaction(session_id: StringName) -> AISInteractionResult` | Request session suspension. |
| `resume_interaction(session_id: StringName) -> AISInteractionResult` | Request session resumption. |
| `set_enabled(value: bool) -> AISInteractionResult` | Enable or disable the interactor. |

### Interactable

| Method | Contract |
|---|---|
| `register_binding(binding: AISActionBinding) -> AISInteractionResult` | Register a binding with a unique local ID. |
| `remove_binding(binding_id: StringName) -> AISInteractionResult` | Remove a binding and invalidate dependent snapshots. |
| `set_binding_enabled(binding_id: StringName, value: bool) -> AISInteractionResult` | Change instance-owned binding availability. |
| `get_available_actions(context: AISInteractionContext) -> Array[AISActionBinding]` | Evaluate visibility without effects or reservation. |
| `get_binding_runtime_state(binding_id: StringName) -> AISBindingRuntimeState` | Return a copied runtime-state snapshot or `null`. |
| `set_enabled(value: bool) -> AISInteractionResult` | Enable or disable this target. |

### Services

| Method | Contract |
|---|---|
| `start_session(context: AISInteractionContext, timeout_seconds: float = 30.0, clock_policy: int = GAME_SCALED) -> AISInteractionResult` | Start a validated managed session. |
| `cancel_session(session_id: StringName, reason: StringName = &"requested") -> AISInteractionResult` | Cancel a session and run terminal cleanup. |
| `acquire(context: AISInteractionContext, session_id: StringName, policy: int, capacity: int = 1, custom_policy: AISCustomOwnershipPolicy = null, units: int = 1, priority: float = 0.0) -> AISInteractionResult` | Acquire configured ownership for a session. |
| `reserve(context: AISInteractionContext, session_id: StringName, policy: int, timeout_seconds: float, priority: float = 0.0, allow_priority_interrupt: bool = false, capacity: int = 1, custom_policy_override: AISCustomOwnershipPolicy = null) -> AISInteractionResult` | Queue a finite-lived ownership reservation. |
| `serialize_world(world: AISInteractionWorld, session_manager: AISInteractionSessionManager = null) -> Dictionary` | Serialize stable world and opt-in session state in schema 1. |
| `restore_world(world: AISInteractionWorld, data: Variant, session_manager: AISInteractionSessionManager = null) -> AISInteractionResult` | Validate and restore schema 1 state without replaying effects. |
| `connect_peer(peer_id: int, interactor_id: Variant) -> AISInteractionResult` | Bind an authenticated peer to a registered interactor on the server. |
| `process_intent(peer_id: int, sequence: int, interactor_id: Variant, object_id: Variant, binding_id: Variant, input_payload: Variant = null) -> AISInteractionResult` | Resolve and authorize a stable-ID intent; deduplicate its sequence. |
| `disconnect_peer(peer_id: int) -> AISInteractionResult` | Remove peer authority and cancel its active sessions. |

Concrete signatures are audited by `tests/unit/test_public_api_contract.gd`. Any breaking contract edit is called out in its phase record and reflected in `API_VERSION`.

## Structured result codes

Every public operation that can fail returns a result with a stable code, optional human-readable diagnostic, and optional primitive data. `OK` means the operation was accepted/completed as stated by its result status; it does not imply that an asynchronous session has completed. Rejection and failure codes must not be represented as success with an empty payload.

| Code | Meaning |
|---|---|
| `OK` | Operation succeeded or request was accepted, as indicated by result status. |
| `INVALID_ARGUMENT` | Missing, malformed, or out-of-range argument. |
| `INVALID_CONFIGURATION` | Definition or scene configuration is invalid; affected feature is disabled safely. |
| `INVALID_STATE` | Operation is not valid in the current lifecycle state. |
| `NOT_FOUND` | Stable object, binding, session, point, or token could not be resolved. |
| `DUPLICATE_ID` | A local or persistent ID conflicts with an existing ID. |
| `STALE_REFERENCE` | A referenced participant was freed, replaced, or invalidated. |
| `DISABLED` | Interactor, target, or binding is disabled. |
| `UNAVAILABLE` | Required action or service is unavailable. |
| `UNSUPPORTED` | Requested operation or schema is not supported. |
| `CONDITION_FAILED` | A fresh condition check rejected the request. |
| `OUT_OF_RANGE` | A configured spatial or numeric range was exceeded. |
| `UNAUTHORIZED` | Identity, permission, or authority validation rejected the request. |
| `CONFLICT` | Exclusive ownership or channel policy conflicts with another owner. |
| `CAPACITY_EXCEEDED` | A configured capacity limit has been reached. |
| `BUSY` | Service cannot accept the operation now and no queue policy applies. |
| `TIMEOUT` | A declared finite timeout expired. |
| `CANCELLED` | The request/session was cancelled. |
| `PARTICIPANT_LOST` | A required participant left or became invalid. |
| `ADAPTER_UNAVAILABLE` | A required optional or external adapter is absent. |
| `ADAPTER_REJECTED` | An adapter explicitly rejected an operation. |
| `ADAPTER_FAILED` | An accepted adapter operation failed or could not be confirmed. |
| `PERSISTENCE_INVALID` | Serialized data is malformed or violates schema invariants. |
| `PERSISTENCE_VERSION_UNSUPPORTED` | Serialized schema version cannot be migrated or read. |
| `INTERNAL_ERROR` | Unexpected internal failure; include a diagnostic suitable for logs. |

Condition-specific details use a condition result with a reason code and localization key; they do not create a second unrelated top-level error vocabulary. Terminal interaction status remains separate from the code explaining its outcome.

## Shared value constraints

Stable identifiers are ASCII strings/StringNames of 1–128 characters. They begin with a letter or digit and may then contain letters, digits, `_`, `.`, `:`, `/`, and `-`. Empty optional identifiers are permitted only when a request/session ID is not yet assigned. Payloads accept null, booleans, integers, finite floats, strings/StringNames, finite 2D/3D/4D vectors, integer vectors, colors, arrays, and dictionaries with string/StringName keys. Object references, callables, signals, non-finite numeric components, containers over 256 entries, and nesting deeper than 16 levels are rejected. Payload and result dictionaries are deep-copied when constructed and serialized.

## API version policy

`API_VERSION` records the current contract version (`0.2.0`). The first published contract baseline was `0.1.0`; the pre-1.0 API remains versioned under the compatibility rules below.

- Before `1.0.0`, a breaking contract change increments MINOR and resets PATCH; compatible additions, clarifications, and fixes increment PATCH. Consumers must pin the exact minor version during this period.
- At `1.0.0`, stable semantic versioning begins: breaking changes increment MAJOR, compatible additions increment MINOR, and compatible fixes/documentation clarifications increment PATCH.
- A phase that changes a public method, signal, result code, serialized schema, or required behavior records the change and version update. Internal refactors do not change the public API version.
- Phase 48 established the public surface; 0.x compatibility remains explicit until 1.0.0. Breaking changes before 1.0 increment MINOR and reset PATCH; additions and fixes increment PATCH.

## Persistence migration policy

The first save format is schema 1. No schema 0 migration exists; schema 0 or any unrecognized version returns `PERSISTENCE_VERSION_UNSUPPORTED`. Hosts should preserve the original save until restore succeeds. Future schema changes must add a version-specific migration that converts to a fully validated current-schema value before applying any runtime state. Restore remains transactional for malformed or unsupported data, skips unknown stable object/binding IDs with a report, and never replays effects. See `docs/verification/phase-45.md` for the current evidence.
