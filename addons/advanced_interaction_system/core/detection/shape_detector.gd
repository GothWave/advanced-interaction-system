class_name AISShapeDetector
extends AISInteractionDetector

@export var shape: Shape3D
@export var local_transform: Transform3D = Transform3D.IDENTITY
@export_flags_3d_physics var collision_mask: int = 0xFFFFFFFF
@export var exclude: Array[RID] = []
var proxies: Array[AISInteractionColliderProxy] = []

func collect_candidates(interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	var origin := interactor.detection_origin
	if origin == null or shape == null:
		return []
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = origin.global_transform * local_transform
	query.collision_mask = collision_mask
	query.exclude = exclude
	var hits := origin.get_world_3d().direct_space_state.intersect_shape(query, maximum_candidates)
	var output: Array[AISInteractionCandidate] = []
	for hit: Dictionary in hits:
		var resolution := AISInteractionColliderProxy.resolve_hit(hit.collider, proxies)
		if not resolution.is_valid():
			continue
		var candidate := AISInteractionCandidate.new()
		candidate.target = resolution.target
		candidate.point = resolution.point
		candidate.distance = origin.global_position.distance_to(AISInteractionCandidate.world_position_for(resolution.target))
		candidate.detector_id = detector_id
		output.append(candidate)
	return AISInteractionCandidate.deduplicate(output)
