class_name AISInteractionCost
extends Resource

func reserve(_context: AISInteractionContext) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "Cost reserve behavior is not implemented.")

func commit(_context: AISInteractionContext, _reservation: AISInteractionResult) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "Cost commit behavior is not implemented.")

func release(_context: AISInteractionContext, _reservation: AISInteractionResult) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Cost reservation released.")
