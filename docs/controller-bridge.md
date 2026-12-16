# Controller bridge integration

AIS never plays animations, moves a character, aligns a root transform, or names methods from an external controller. A project supplies a host adapter that is verified against the controller's real public API. No concrete controller addon/API is present in this repository; the Phase 35 integration remains blocked and is excluded from the demos and release claims.

## Choose a boundary

| Contract | Use it for | Host responsibility |
|---|---|---|
| `AISControllerBridge` | A synchronous semantic operation that can return its outcome immediately. | Map the semantic intent and safe dictionary to the real controller API; return a structured result. |
| `AISExternalOperationBridge` | An operation that starts now and completes, fails, or cancels later. | Dispatch a request, retain its operation ID, and emit exactly one terminal signal when the controller reports its outcome. |

Do not return a fabricated success when the controller cannot perform a required operation. Return `ADAPTER_UNAVAILABLE`, `ADAPTER_REJECTED`, or a specific failure result before AIS commits dependent effects.

## Asynchronous adapter shape

```gdscript
extends AISExternalOperationBridge

func request_operation(request: AISExternalOperationRequest) -> AISInteractionResult:
	if not request.is_valid():
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT")
	# Ask the host's verified controller adapter to start request.semantic_intent.
	# Save request.operation_id with the controller operation for later correlation.
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK")

func cancel_operation(operation_id: StringName, reason: StringName) -> AISInteractionResult:
	# Request cancellation through the host's verified controller API.
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK")

func on_host_operation_completed(operation_id: StringName) -> void:
	operation_completed.emit(operation_id, AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK"))
```

The adapter must correlate late/duplicate callbacks by `operation_id`; the AIS coordinator ignores callbacks after resolution, cancellation, session termination, or timeout. A dispatch result with code `OK` means only that the request was accepted for processing. The terminal signal carries the eventual outcome.

## Wire it to a session

1. Create an `AISInteractionSessionManager` and add it to the scene.
2. Create an `AISSessionOperationCoordinator`; assign `session_manager` and the host `AISExternalOperationBridge` before adding the coordinator to the scene.
3. Start a validated session through the manager and call `request_operation(session_id, operation_kind, timeout_seconds, semantic_intent, metadata)`.
4. Listen for `operation_completed` or `operation_failed`, then let the owning action/effect decide whether to commit or fail.
5. On cancellation or session termination, the coordinator calls the adapter's `cancel_operation` and invalidates pending callbacks.

Metadata must contain safe primitive values. Never pass a Node, controller object, Callable, animation asset, or other live engine object through the bridge. Keep those references inside the host adapter.

## Verify a real integration

Before adding a concrete adapter, inspect the installed controller addon's public source/docs and record supported operations, cancellation behavior, synchronous callback behavior, completion milestones, and failure modes. Add integration tests against that installed addon, including missing API, rejection, late callback, duplicate callback, timeout, disconnect, and cancellation acknowledgement failure. Until that evidence exists, use the generic fake bridge in tests and keep controller-specific actions unavailable.
