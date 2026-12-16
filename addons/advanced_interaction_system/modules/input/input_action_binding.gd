class_name AISInputActionBinding
extends Resource

@export var semantic_id: StringName = &""
@export var input_action: StringName = &""

func is_valid() -> bool:
	return AISInteractionTypes.is_valid_identifier(semantic_id) and AISInteractionTypes.is_valid_identifier(input_action)
