class_name AISInteractionAuthority
extends Resource

func validate_request(_context: AISInteractionContext) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "Request authorized.")
