class_name AISManualDetector
extends AISInteractionDetector

var targets: Array[AISInteractableComponent] = []
@export var maximum_distance: float = 10.0

func _init() -> void:
	requires_origin = false

func collect_candidates(interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	var output: Array[AISInteractionCandidate] = []
	var origin := interactor.detection_origin
	for target: AISInteractableComponent in targets:
		if target == null or not is_instance_valid(target) or target.is_queued_for_deletion() or not target.enabled:
			continue
		var target_position := AISInteractionCandidate.world_position_for(target)
		var distance := origin.global_position.distance_to(target_position) if origin != null else 0.0
		if distance > maximum_distance:
			continue
		var candidate := AISInteractionCandidate.new()
		candidate.target = target
		candidate.distance = distance
		candidate.detector_id = detector_id
		output.append(candidate)
		if output.size() >= maximum_candidates:
			break
	return output
