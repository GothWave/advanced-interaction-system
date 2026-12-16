class_name AISLineOfSightCondition
extends AISInteractionCondition

@export_flags_3d_physics var collision_mask: int = 0xFFFFFFFF
var exclude: Array[RID] = []
var proxies: Array[AISInteractionColliderProxy] = []

func evaluate_in(evaluation: AISConditionEvaluation) -> AISConditionResult:
	var context := evaluation.interaction_context
	if context == null or not context.is_valid() or not (context.interactor is AISInteractorComponent) or not (context.target is AISInteractableComponent):
		return failure(&"INVALID_CONTEXT", "LOS condition requires a valid interaction context.")
	var origin := (context.interactor as AISInteractorComponent).detection_origin
	if origin == null or not is_instance_valid(origin):
		return failure(&"ADAPTER_UNAVAILABLE", "LOS condition requires an explicit detection origin.")
	if origin.get_world_3d() == null:
		return failure(&"ADAPTER_UNAVAILABLE", "LOS condition requires an active 3D world.")
	var destination := context.point.global_position if context.point != null else AISInteractionCandidate.world_position_for(context.target)
	var query := PhysicsRayQueryParameters3D.create(origin.global_position, destination, collision_mask, exclude)
	var hit := origin.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return success()
	var resolution := AISInteractionColliderProxy.resolve_hit(hit.collider, proxies)
	if resolution.is_valid() and resolution.target == context.target and (context.point == null or resolution.point == context.point):
		return success()
	return failure(&"OCCLUDED", "Line of sight is blocked.", &"condition.occluded")
