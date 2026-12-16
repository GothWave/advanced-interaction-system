class_name AISRangeCondition
extends AISInteractionCondition

@export_range(0.0, 10000.0, 0.01) var maximum_distance: float = 3.0

func evaluate_in(evaluation: AISConditionEvaluation) -> AISConditionResult:
	var context := evaluation.interaction_context
	if context == null or not context.is_valid() or not (context.interactor is AISInteractorComponent) or not (context.target is AISInteractableComponent):
		return failure(&"INVALID_CONTEXT", "Range condition requires a valid interaction context.")
	var origin := (context.interactor as AISInteractorComponent).detection_origin
	if origin == null or not is_instance_valid(origin):
		return failure(&"ADAPTER_UNAVAILABLE", "Range condition requires an explicit detection origin.")
	var position := context.point.global_position if context.point != null else AISInteractionCandidate.world_position_for(context.target)
	var distance := origin.global_position.distance_to(position)
	if distance > maximum_distance:
		return failure(&"OUT_OF_RANGE", "Target is outside the configured range.", &"condition.out_of_range", {"distance": distance, "maximum": maximum_distance})
	return success()
