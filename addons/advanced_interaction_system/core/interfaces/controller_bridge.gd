class_name AISControllerBridge
extends Resource

## Narrow host-controller boundary. Core passes semantic intent and safe data;
## the host adapter decides how its controller fulfills that intent.

func execute_intent(_semantic_intent: StringName, _context: Dictionary) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"ADAPTER_UNAVAILABLE", "Controller bridge is not implemented.")

func cancel_intent(_operation_id: StringName, _reason: StringName) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"ADAPTER_UNAVAILABLE", "Controller bridge is not implemented.")
