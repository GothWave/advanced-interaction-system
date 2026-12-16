extends AISControllerBridge

var calls: Array[Dictionary] = []
var cancellations: Array[Dictionary] = []
var next_result := AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

func execute_intent(semantic_intent: StringName, context: Dictionary) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(semantic_intent) or not AISInteractionTypes.is_safe_payload_value(context):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Intent or context is invalid.")
	calls.append({"semantic_intent": semantic_intent, "context": context.duplicate(true)})
	return next_result

func cancel_intent(operation_id: StringName, reason: StringName) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(operation_id) or not AISInteractionTypes.is_valid_identifier(reason):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Operation ID or cancellation reason is invalid.")
	cancellations.append({"operation_id": operation_id, "reason": reason})
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")
