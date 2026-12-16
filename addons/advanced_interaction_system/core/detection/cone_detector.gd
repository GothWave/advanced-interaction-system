class_name AISConeDetector
extends AISProximityDetector

@export_range(0.0, 180.0, 0.1) var half_angle_degrees: float = 45.0

func collect_candidates(interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	var origin := interactor.detection_origin
	if origin == null:
		return []
	var forward := -origin.global_basis.z.normalized()
	var filtered: Array[AISInteractionCandidate] = []
	for candidate: AISInteractionCandidate in super.collect_candidates(interactor):
		var direction := (AISInteractionCandidate.world_position_for(candidate.target) - origin.global_position).normalized()
		candidate.angle_degrees = rad_to_deg(acos(clampf(forward.dot(direction), -1.0, 1.0)))
		if candidate.angle_degrees <= half_angle_degrees:
			filtered.append(candidate)
	return filtered
