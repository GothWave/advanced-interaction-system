class_name AISCompositeDetector
extends AISInteractionDetector

@export var detectors: Array[AISInteractionDetector] = []

func validate_for(interactor: AISInteractorComponent) -> AISInteractionResult:
	var result := super.validate_for(interactor)
	if result.code != &"OK":
		return result
	var ids: Dictionary = {}
	for detector: AISInteractionDetector in detectors:
		if detector == null or detector == self or ids.has(detector.detector_id):
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Composite detector children must be non-null with unique IDs.")
		ids[detector.detector_id] = true
		if detector.enabled:
			result = detector.validate_for(interactor)
			if result.code != &"OK":
				return result
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

func collect_candidates(interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	var output: Array[AISInteractionCandidate] = []
	for detector: AISInteractionDetector in detectors:
		if detector == null or not detector.enabled:
			continue
		for candidate: AISInteractionCandidate in detector.collect_candidates(interactor):
			candidate.source_detector_ids = [detector.detector_id]
			candidate.detector_id = detector_id
			output.append(candidate)
	return AISInteractionCandidate.deduplicate(output)
