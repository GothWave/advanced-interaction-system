class_name AISInteractionEffect
extends Resource

func prepare(_context: AISInteractionContext) -> AISInteractionResult:
	return _result(&"OK", "Effect is prepared.")

func commit(_context: AISInteractionContext) -> AISInteractionResult:
	return _result(&"UNAVAILABLE", "Effect commit behavior is not implemented.")

func compensate(_context: AISInteractionContext, _commit_result: AISInteractionResult) -> AISInteractionResult:
	return _result(&"UNAVAILABLE", "Effect does not provide compensation.")

func is_compensatable() -> bool:
	return false

static func _result(code: StringName, message: String) -> AISInteractionResult:
	var status := AISInteractionTypes.ResultStatus.COMPLETED if code == &"OK" else AISInteractionTypes.ResultStatus.REJECTED
	return AISInteractionResult.make(status, code, message)
