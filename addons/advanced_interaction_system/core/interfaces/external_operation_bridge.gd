class_name AISExternalOperationBridge
extends Resource

signal operation_completed(operation_id: StringName, result: AISInteractionResult)
signal operation_failed(operation_id: StringName, code: StringName, message: String)
signal operation_cancelled(operation_id: StringName)

func request_operation(_request: AISExternalOperationRequest) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"ADAPTER_UNAVAILABLE", "External operation bridge is not implemented.")

func cancel_operation(_operation_id: StringName, _reason: StringName) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "External cancellation requested.")
