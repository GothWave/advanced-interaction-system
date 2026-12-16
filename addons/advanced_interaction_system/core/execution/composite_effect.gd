class_name AISCompositeEffect
extends AISInteractionEffect

@export var effects: Array[Resource] = []

func prepare(context: AISInteractionContext) -> AISInteractionResult:
	for resource: Resource in effects:
		if not (resource is AISInteractionEffect):
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Composite effect contains an invalid child.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

func commit(context: AISInteractionContext) -> AISInteractionResult:
	return AISInteractionEffectTransaction.execute(effects, context)

func is_compensatable() -> bool:
	for resource: Resource in effects:
		if not (resource is AISInteractionEffect) or not (resource as AISInteractionEffect).is_compensatable():
			return false
	return true

func compensate(context: AISInteractionContext, commit_result: AISInteractionResult) -> AISInteractionResult:
	var result := AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")
	var reverse := effects.duplicate()
	reverse.reverse()
	for resource: Resource in reverse:
		if not (resource is AISInteractionEffect):
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.FAILED, &"INVALID_CONFIGURATION")
		result = (resource as AISInteractionEffect).compensate(context, commit_result)
		if result == null or not result.is_valid() or result.code != &"OK":
			return result if result != null and result.is_valid() else AISInteractionResult.make(AISInteractionTypes.ResultStatus.FAILED, &"INVALID_RESULT")
	return result
