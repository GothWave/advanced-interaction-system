class_name AISRayDetector
extends AISInteractionDetector

@export_range(0.01, 10000.0, 0.01) var cast_distance: float = 3.0
@export_flags_3d_physics var collision_mask: int = 0xFFFFFFFF
@export var exclude: Array[RID] = []
var proxies: Array[AISInteractionColliderProxy] = []
@export var require_line_of_sight: bool = true

func collect_candidates(interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	var origin := interactor.detection_origin
	if origin == null or not is_instance_valid(origin):
		return []
	var start := origin.global_position
	var end := start - origin.global_basis.z.normalized() * cast_distance
	var query := PhysicsRayQueryParameters3D.create(start, end, collision_mask, exclude)
	var hits := origin.get_world_3d().direct_space_state.intersect_ray(query)
	if hits.is_empty():
		return []
	var resolution := AISInteractionColliderProxy.resolve_hit(hits.collider, proxies)
	if not resolution.is_valid():
		return []
	var candidate := AISInteractionCandidate.new()
	candidate.target = resolution.target
	candidate.point = resolution.point
	candidate.distance = start.distance_to(hits.position)
	candidate.direct_hit = true
	candidate.detector_id = detector_id
	return [candidate]
