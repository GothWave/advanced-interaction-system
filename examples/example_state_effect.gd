class_name AISExampleStateEffect
extends AISInteractionEffect

@export var state_key: StringName = &""
@export var state_value: Variant = true
@export var use_mechanical_state := false
@export_range(0.0, 1.0, 0.001) var mechanical_value := 1.0

func commit(context: AISInteractionContext) -> AISInteractionResult:
	var target := context.target as AISInteractableComponent
	if target == null or not is_instance_valid(target):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Example target is no longer available.")
	if use_mechanical_state:
		var mechanism := target.get_node_or_null("MechanicalController") as AISMechanicalController
		if mechanism == null:
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Mechanical controller is missing.")
		return mechanism.set_value(mechanical_value)
	if not AISInteractionTypes.is_valid_identifier(state_key) or not AISInteractionTypes.is_safe_payload_value(state_value):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Example state effect is invalid.")
	target.set_meta(state_key, state_value)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Example state changed.", {"key": state_key, "value": state_value})
