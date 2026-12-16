class_name AISConditionEvaluation
extends RefCounted

var interaction_context: AISInteractionContext
var preview: bool = true
var _request_cache: Dictionary = {}

func _init(context: AISInteractionContext = null, is_preview: bool = true) -> void:
	interaction_context = context
	preview = is_preview

func evaluate(condition: AISInteractionCondition) -> AISConditionResult:
	if condition == null:
		return AISInteractionCondition.failure(&"INVALID_CONDITION", "Condition cannot be null.")
	if interaction_context != null and not interaction_context.is_valid():
		return AISInteractionCondition.failure(&"STALE_REFERENCE", "Interaction context is no longer valid.")
	if condition.cache_policy == AISInteractionCondition.CachePolicy.REQUEST_LOCAL and _request_cache.has(condition.get_instance_id()):
		return (_request_cache[condition.get_instance_id()] as AISConditionResult).snapshot()
	var result := condition.evaluate_in(self)
	if result == null or not result.is_valid():
		return AISInteractionCondition.failure(&"INVALID_RESULT", "Condition returned an invalid result.")
	if condition.cache_policy == AISInteractionCondition.CachePolicy.REQUEST_LOCAL:
		_request_cache[condition.get_instance_id()] = result.snapshot()
	return result.snapshot()
