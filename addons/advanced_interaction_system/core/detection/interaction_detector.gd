class_name AISInteractionDetector
extends Resource

@export var detector_id: StringName = &"detector"
@export var enabled: bool = true
@export var requires_origin: bool = true
@export_range(1, 4096, 1) var maximum_candidates: int = 64


func validate_for(interactor: AISInteractorComponent) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(detector_id):
		return _configuration_error("Detector ID must be a stable identifier.")
	if maximum_candidates < 1:
		return _configuration_error("Detector candidate limit must be positive.")
	if requires_origin:
		if interactor == null or interactor.detection_origin == null:
			return _configuration_error("This detector requires an explicit detection origin.")
		if not is_instance_valid(interactor.detection_origin) or interactor.detection_origin.is_queued_for_deletion():
			return _configuration_error("Detection origin is no longer valid.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


func collect_candidates(_interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	return []


static func _configuration_error(reason: String) -> AISInteractionResult:
	return AISInteractionResult.make(
		AISInteractionTypes.ResultStatus.REJECTED,
		&"INVALID_CONFIGURATION",
		reason
	)
