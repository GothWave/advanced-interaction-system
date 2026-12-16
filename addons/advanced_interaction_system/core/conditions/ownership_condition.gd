class_name AISOwnershipCondition
extends AISInteractionCondition

var query_service: Object

func evaluate_in(evaluation: AISConditionEvaluation) -> AISConditionResult:
	var context := evaluation.interaction_context
	if context == null or not context.is_valid():
		return failure(&"INVALID_CONTEXT", "Ownership condition requires a valid context.")
	if query_service == null or not is_instance_valid(query_service) or not query_service.has_method("is_available"):
		return failure(&"ADAPTER_UNAVAILABLE", "Ownership query service is unavailable.")
	var outcome: Variant = query_service.call("is_available", context)
	if typeof(outcome) != TYPE_BOOL:
		return failure(&"INVALID_RESULT", "Ownership query service returned a non-boolean value.")
	if not outcome:
		return failure(&"OWNERSHIP_UNAVAILABLE", "Required ownership is unavailable.")
	return success()
