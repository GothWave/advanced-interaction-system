class_name AISInteractionContext
extends RefCounted

var request_id: StringName = &""
var interactor: Node
var target: Node
var point: Node3D
var binding: AISActionBinding
var world: Node
var _input_payload: AISInteractionPayload
var _capability_snapshot: Dictionary = {}
var _initial_validation_result: AISInteractionResult
var _has_point_reference := false
var _has_world_reference := false


static func create(
	request_id_value: Variant,
	interactor_value: Variant,
	target_value: Variant,
	binding_value: Variant,
	input_value: Variant = null,
	point_value: Variant = null,
	world_value: Variant = null,
	capability_values: Variant = {}
) -> AISInteractionContext:
	var context := AISInteractionContext.new()
	var validation := _validate_values(
		request_id_value,
		interactor_value,
		target_value,
		binding_value,
		input_value,
		point_value,
		world_value,
		capability_values
	)
	context._initial_validation_result = validation
	if validation.code != &"OK":
		return context
	context.request_id = AISInteractionTypes.normalize_identifier(request_id_value)
	context.interactor = interactor_value
	context.target = target_value
	context.binding = binding_value
	context.point = point_value
	context.world = world_value
	context._has_point_reference = point_value != null
	context._has_world_reference = world_value != null
	context._input_payload = _snapshot_payload(input_value)
	context._capability_snapshot = capability_values.duplicate(true)
	return context


func validate_references() -> AISInteractionResult:
	if _initial_validation_result == null:
		return _error(&"INTERNAL_ERROR", "Context factory did not initialize validation state.")
	if _initial_validation_result.code != &"OK":
		return AISInteractionResult.make(
			AISInteractionTypes.ResultStatus.REJECTED,
			_initial_validation_result.code,
			_initial_validation_result.message
		)
	if _node_validation_code(interactor) != &"OK" or _node_validation_code(target) != &"OK":
		return _error(&"STALE_REFERENCE", "Interactor or target is no longer valid.")
	if _has_point_reference and (point == null or _node_validation_code(point) != &"OK"):
		return _error(&"STALE_REFERENCE", "Interaction point is no longer valid.")
	if _has_world_reference and (world == null or _node_validation_code(world) != &"OK"):
		return _error(&"STALE_REFERENCE", "Interaction world is no longer valid.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "Context references are valid.", {}, request_id)


func is_valid() -> bool:
	return validate_references().code == &"OK"


func get_input_payload() -> AISInteractionPayload:
	if _input_payload == null:
		return null
	return AISInteractionPayload.from_variant(_input_payload.value)


func get_capability_snapshot() -> Dictionary:
	return _capability_snapshot.duplicate(true)


func has_capability(capability_id: Variant) -> bool:
	if not AISInteractionTypes.is_valid_identifier(capability_id):
		return false
	var key := StringName(capability_id)
	if _capability_snapshot.has(key):
		return bool(_capability_snapshot[key]) if typeof(_capability_snapshot[key]) == TYPE_BOOL else false
	var string_key := String(capability_id)
	if _capability_snapshot.has(string_key):
		return bool(_capability_snapshot[string_key]) if typeof(_capability_snapshot[string_key]) == TYPE_BOOL else false
	return false


static func _validate_values(
	request_id_value: Variant,
	interactor_value: Variant,
	target_value: Variant,
	binding_value: Variant,
	input_value: Variant,
	point_value: Variant,
	world_value: Variant,
	capability_values: Variant
) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(request_id_value):
		return _error(&"INVALID_ARGUMENT", "Request ID must be a valid stable identifier.")
	var interactor_error := _node_validation_code(interactor_value)
	if interactor_error != &"OK":
		return _error(interactor_error, "Interactor must be a live Node.")
	var target_error := _node_validation_code(target_value)
	if target_error != &"OK":
		return _error(target_error, "Target must be a live Node.")
	if not (binding_value is AISActionBinding):
		return _error(&"INVALID_ARGUMENT", "Binding must be an AISActionBinding.")
	var binding_result: AISInteractionResult = binding_value.validate_configuration()
	if binding_result.code != &"OK":
		return binding_result
	if point_value != null:
		var point_error := _node_validation_code(point_value)
		if point_error != &"OK":
			return _error(point_error, "Point must be a live Node3D.")
		if not (point_value is Node3D):
			return _error(&"INVALID_ARGUMENT", "Point must be a live Node3D.")
		if not target_value.is_ancestor_of(point_value):
			return _error(&"INVALID_ARGUMENT", "Point must be a descendant of the target.")
	elif binding_value.point_id != &"":
		return _error(&"INVALID_ARGUMENT", "Point-scoped binding requires an explicit point reference.")
	if world_value != null:
		var world_error := _node_validation_code(world_value)
		if world_error != &"OK":
			return _error(world_error, "World must be a live Node when supplied.")
	if input_value is AISInteractionPayload:
		if not input_value.is_valid():
			return _error(&"INVALID_ARGUMENT", "Input payload is malformed.")
	elif not AISInteractionTypes.is_safe_payload_value(input_value):
		return _error(&"INVALID_ARGUMENT", "Input must be a supported primitive payload value.")
	if not _capabilities_are_valid(capability_values):
		return _error(&"INVALID_ARGUMENT", "Capability snapshot is malformed.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


static func _capabilities_are_valid(values: Variant) -> bool:
	if typeof(values) != TYPE_DICTIONARY or not AISInteractionTypes.is_safe_payload_value(values):
		return false
	var seen: Dictionary = {}
	for key: Variant in values.keys():
		if not AISInteractionTypes.is_valid_identifier(key) or typeof(values[key]) != TYPE_BOOL:
			return false
		var normalized_key := StringName(key)
		if seen.has(normalized_key):
			return false
		seen[normalized_key] = true
	return true


static func _snapshot_payload(value: Variant) -> AISInteractionPayload:
	if value is AISInteractionPayload:
		return AISInteractionPayload.from_variant(value.value)
	return AISInteractionPayload.from_variant(value)


static func _is_live_node(value: Variant) -> bool:
	return _node_validation_code(value) == &"OK"


static func _node_validation_code(value: Variant) -> StringName:
	if typeof(value) != TYPE_OBJECT:
		return &"INVALID_ARGUMENT"
	if not is_instance_valid(value):
		return &"STALE_REFERENCE"
	if not (value is Node):
		return &"INVALID_ARGUMENT"
	if value.is_queued_for_deletion():
		return &"STALE_REFERENCE"
	return &"OK"


static func _error(code_value: StringName, reason: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code_value, reason)
