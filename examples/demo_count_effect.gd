class_name AISDemoCountEffect
extends AISInteractionEffect

func commit(context: AISInteractionContext) -> AISInteractionResult:
	var target := context.target as AISInteractableComponent
	if target == null:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Demo target is no longer available.")
	var total: int = int(target.get_meta("demo_interaction_count", 0)) + 1
	target.set_meta("demo_interaction_count", total)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Demo interaction committed.", {"count": total})
