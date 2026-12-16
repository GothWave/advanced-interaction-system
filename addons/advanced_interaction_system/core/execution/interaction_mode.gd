class_name AISInteractionMode
extends Resource

func validate_definition(_definition: AISInteractionDefinition) -> AISInteractionResult:
	return _result(&"OK", "Mode configuration is valid.")

func begin(_context: AISInteractionContext) -> AISInteractionResult:
	return _result(&"UNAVAILABLE", "Mode begin behavior is not implemented.")

func update(_context: AISInteractionContext, _input: Variant, _delta: float) -> AISInteractionResult:
	return _result(&"UNAVAILABLE", "Mode update behavior is not implemented.")

func release(_context: AISInteractionContext) -> AISInteractionResult:
	return _result(&"UNAVAILABLE", "Mode release behavior is not implemented.")

static func _result(code: StringName, message: String) -> AISInteractionResult:
	var status := AISInteractionTypes.ResultStatus.COMPLETED if code == &"OK" else AISInteractionTypes.ResultStatus.REJECTED
	return AISInteractionResult.make(status, code, message)
