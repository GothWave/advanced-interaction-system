class_name AISCursorDetector
extends AISInteractionDetector

var camera: Camera3D
var proxies: Array[AISInteractionColliderProxy] = []
@export var maximum_distance: float = 100.0
@export_flags_3d_physics var collision_mask: int = 0xFFFFFFFF
@export var exclude: Array[RID] = []

func _init() -> void:
	requires_origin = false

func validate_for(interactor: AISInteractorComponent) -> AISInteractionResult:
	if camera == null or not is_instance_valid(camera):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"ADAPTER_UNAVAILABLE", "Cursor detection requires an explicit camera.")
	return super.validate_for(interactor)

func collect_candidates(interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	if not validate_for(interactor).code == &"OK":
		return []
	var viewport := camera.get_viewport()
	if viewport == null:
		return []
	var mouse := viewport.get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var end := origin + camera.project_ray_normal(mouse) * maximum_distance
	var query := PhysicsRayQueryParameters3D.create(origin, end, collision_mask, exclude)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return []
	var resolution := AISInteractionColliderProxy.resolve_hit(hit.collider, proxies)
	if resolution.code != &"OK":
		return []
	var candidate := AISInteractionCandidate.new()
	candidate.target = resolution.target
	candidate.point = resolution.point
	candidate.distance = origin.distance_to(hit.position)
	candidate.direct_hit = true
	candidate.detector_id = detector_id
	return [candidate]
