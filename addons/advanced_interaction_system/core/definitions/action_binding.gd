class_name AISActionBinding
extends Resource

const VALID_OVERRIDE_KEYS: Array[StringName] = [
	&"label",
	&"duration_seconds",
	&"cooldown_seconds",
	&"maximum_uses",
	&"channels",
]

@export var binding_id: StringName = &""
@export var definition: AISInteractionDefinition
@export var point_id: StringName = &""
@export var overrides: Dictionary = {}


func validate_configuration() -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(binding_id):
		return _configuration_error("Binding ID must be a stable non-empty identifier.")
	if point_id != &"" and not AISInteractionTypes.is_valid_identifier(point_id):
		return _configuration_error("Point ID must be empty or a valid stable identifier.")
	if definition == null:
		return _configuration_error("Binding must reference an interaction definition.")
	var definition_result := definition.validate_configuration()
	if definition_result.code != &"OK":
		return definition_result
	if not _overrides_are_valid():
		return _configuration_error("Binding overrides contain an unsupported key or invalid value.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


static func validate_unique_bindings(bindings: Array[AISActionBinding]) -> AISInteractionResult:
	var seen: Dictionary = {}
	for binding: AISActionBinding in bindings:
		if binding == null:
			return _configuration_error("Binding collection contains an empty entry.")
		var result := binding.validate_configuration()
		if result.code != &"OK":
			return result
		if seen.has(binding.binding_id):
			return AISInteractionResult.make(
				AISInteractionTypes.ResultStatus.REJECTED,
				&"DUPLICATE_ID",
				"Binding IDs must be unique within the target."
			)
		seen[binding.binding_id] = true
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


func _overrides_are_valid() -> bool:
	for key: Variant in overrides.keys():
		if typeof(key) != TYPE_STRING and typeof(key) != TYPE_STRING_NAME:
			return false
		var normalized_key := StringName(key)
		if normalized_key not in VALID_OVERRIDE_KEYS:
			return false
		var value: Variant = overrides[key]
		match normalized_key:
			&"label":
				if typeof(value) != TYPE_STRING:
					return false
			&"duration_seconds", &"cooldown_seconds":
				if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
					return false
				if not is_finite(float(value)) or float(value) < 0.0:
					return false
				if normalized_key == &"duration_seconds" and definition.mode == AISInteractionTypes.InteractionMode.HOLD and float(value) <= 0.0:
					return false
			&"maximum_uses":
				if typeof(value) != TYPE_INT or (value != -1 and value < 1):
					return false
			&"channels":
				if typeof(value) != TYPE_ARRAY:
					return false
				var seen_channels: Dictionary = {}
				for channel: Variant in value:
					if not AISInteractionTypes.is_valid_identifier(channel) or seen_channels.has(channel):
						return false
					seen_channels[channel] = true
	return true


static func _configuration_error(reason: String) -> AISInteractionResult:
	return AISInteractionResult.make(
		AISInteractionTypes.ResultStatus.REJECTED,
		&"INVALID_CONFIGURATION",
		reason
	)
