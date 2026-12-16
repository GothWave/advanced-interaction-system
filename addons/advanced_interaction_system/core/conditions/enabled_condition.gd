class_name AISEnabledCondition
extends AISInteractionCondition

func evaluate_in(evaluation: AISConditionEvaluation) -> AISConditionResult:
	var context := evaluation.interaction_context
	if context == null or not context.is_valid():
		return failure(&"INVALID_CONTEXT", "Enabled condition requires a valid context.")
	if context.interactor is AISInteractorComponent and not (context.interactor as AISInteractorComponent).enabled:
		return failure(&"DISABLED", "Interactor is disabled.")
	if context.target is AISInteractableComponent and not (context.target as AISInteractableComponent).enabled:
		return failure(&"DISABLED", "Target is disabled.")
	return success()
