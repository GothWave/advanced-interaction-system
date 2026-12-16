# AIS signal payloads

Signals are emitted only after their observable state has been committed. Query collections passed to observers are snapshots; listeners must not mutate AIS internal state through them. `Node3D` references may be `null` where indicated. Every terminal-specific signal is emitted at most once and before `interaction_finished`.

| Signal | Typed arguments | Ordering / meaning |
|---|---|---|
| `candidates_changed` | `(interactor: AISInteractorComponent, candidates: Array[AISInteractionCandidate])` | After a candidate snapshot changes; collection is a deep snapshot with live participant references. |
| `target_changed` | `(interactor: AISInteractorComponent, previous_target: Node3D, target: Node3D)` | After selected target changes; either target may be `null`. |
| `actions_changed` | `(interactable: AISInteractableComponent, binding_ids: Array[StringName])` | After binding registration, removal, or availability changes. |
| `interaction_requested` | `(context: AISInteractionContext, result: AISInteractionResult)` | Once per submitted request, including rejected requests. |
| `enabled_changed` | `(interactor: AISInteractorComponent, enabled: bool)` | After interactor enabled state changes. Disabling clears selection; session cleanup is connected when session services are implemented. |
| `interaction_started` | `(session_id: StringName, context: AISInteractionContext)` | After validation/preparation succeeds and the session becomes active. |
| `progress_changed` | `(session_id: StringName, progress: float)` | Progress is finite and clamped to `[0.0, 1.0]`. |
| `stage_changed` | `(session_id: StringName, previous_stage: int, current_stage: int)` | After the new stage is committed. Initial stage uses `previous_stage = -1`. |
| `interaction_suspended` | `(session_id: StringName, reason: StringName)` | After progress is paused and state becomes suspended. |
| `interaction_resumed` | `(session_id: StringName)` | After fresh validation and state becomes active. |
| `interaction_completed` | `(session_id: StringName, result: AISInteractionResult)` | Terminal-specific signal; effects and cleanup are committed first. |
| `interaction_failed` | `(session_id: StringName, result: AISInteractionResult)` | Terminal-specific signal; cleanup is committed first. |
| `interaction_cancelled` | `(session_id: StringName, result: AISInteractionResult)` | Terminal-specific signal; cleanup is committed first. |
| `interaction_finished` | `(session_id: StringName, result: AISInteractionResult)` | Exactly once after one terminal-specific signal. |

Terminal result status is `COMPLETED`, `FAILED`, or `CANCELLED`; the stable result code explains the outcome. A rejected request has no session and still emits `interaction_requested` with a `REJECTED` result. No signal promises that an optional presentation, input, or controller adapter is installed.
