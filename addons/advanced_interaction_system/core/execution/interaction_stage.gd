class_name AISInteractionStage
extends Resource

@export var stage_id: StringName = &""
@export var conditions: Array[AISInteractionCondition] = []
@export var effects: Array[Resource] = []
@export var metadata: Dictionary = {}

func validate_configuration() -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(stage_id):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Stage ID must be a valid stable identifier.")
	if not AISInteractionTypes.is_safe_payload_value(metadata):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Stage metadata must contain only safe primitive values.")
	for condition: AISInteractionCondition in conditions:
		if condition == null:
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Stage condition list contains an empty entry.")
	for effect: Resource in effects:
		if not (effect is AISInteractionEffect):
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Stage effects must implement AISInteractionEffect.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")
