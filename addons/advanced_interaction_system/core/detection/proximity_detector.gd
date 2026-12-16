class_name AISProximityDetector
extends AISManualDetector

var interaction_world: AISInteractionWorld

func collect_candidates(interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
	if interaction_world != null:
		targets = interaction_world.get_registered_interactables()
	return super.collect_candidates(interactor)
