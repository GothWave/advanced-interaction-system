class_name AISInteractionCondition
extends Resource

enum CachePolicy { NEVER, REQUEST_LOCAL }

@export var cache_policy: CachePolicy = CachePolicy.NEVER

func evaluate_in(_evaluation: AISConditionEvaluation) -> AISConditionResult:
	return failure(&"UNSUPPORTED", "Condition must implement evaluate_in().")

static func success() -> AISConditionResult:
	var result := AISConditionResult.new()
	result.passed = true
	return result

static func failure(code: StringName, reason: String, key: StringName = &"", params: Dictionary = {}) -> AISConditionResult:
	var result := AISConditionResult.new()
	result.reason_code = code
	result.message = reason
	result.localization_key = key
	result.parameters = params.duplicate(true)
	return result
