extends RefCounted


static func run(runner: Object) -> void:
	_test_definition_validation(runner)
	_test_bindings(runner)
	_test_runtime_state_isolation(runner)


static func _test_definition_validation(runner: Object) -> void:
	var definition := AISInteractionDefinition.new()
	runner.check(
		definition.validate_configuration().code == &"INVALID_CONFIGURATION",
		"definition with missing stable ID and label is rejected"
	)
	definition.action_id = &"door.open"
	definition.label = "Open door"
	runner.check(definition.validate_configuration().code == &"OK", "valid instant definition passes configuration validation")
	definition.mode = AISInteractionTypes.InteractionMode.HOLD
	runner.check(
		definition.validate_configuration().code == &"INVALID_CONFIGURATION",
		"hold definition requires positive duration"
	)
	definition.duration_seconds = 1.25
	runner.check(definition.validate_configuration().code == &"OK", "hold definition with duration validates")
	definition.timeout_seconds = INF
	runner.check(
		definition.validate_configuration().code == &"INVALID_CONFIGURATION",
		"non-finite timeout is rejected"
	)
	definition.timeout_seconds = 30.0
	definition.maximum_uses = 0
	runner.check(
		definition.validate_configuration().code == &"INVALID_CONFIGURATION",
		"zero maximum uses is rejected"
	)
	definition.maximum_uses = 3
	definition.channels = [&"hand", &"hand"]
	runner.check(
		definition.validate_configuration().code == &"INVALID_CONFIGURATION",
		"duplicate channels are rejected"
	)


static func _test_bindings(runner: Object) -> void:
	var definition := _valid_definition()
	var first := AISActionBinding.new()
	first.binding_id = &"front-door.open"
	first.definition = definition
	first.point_id = &"left-handle"
	runner.check(first.validate_configuration().code == &"OK", "binding with valid point and definition validates")
	first.overrides = {"duration_seconds": 2.0, "label": "Open front door"}
	runner.check(first.validate_configuration().code == &"OK", "supported typed overrides validate")
	first.overrides = {"runtime_progress": 0.5}
	runner.check(
		first.validate_configuration().code == &"INVALID_CONFIGURATION",
		"unknown runtime-state override is rejected"
	)
	first.overrides = {}
	var second := AISActionBinding.new()
	second.binding_id = &"back-door.open"
	second.definition = definition
	var bindings: Array[AISActionBinding] = [first, second]
	runner.check(
		AISActionBinding.validate_unique_bindings(bindings).code == &"OK",
		"distinct local binding IDs validate on one target"
	)
	second.binding_id = first.binding_id
	runner.check(
		AISActionBinding.validate_unique_bindings(bindings).code == &"DUPLICATE_ID",
		"duplicate binding IDs on one target are rejected"
	)


static func _test_runtime_state_isolation(runner: Object) -> void:
	var definition := _valid_definition()
	definition.maximum_uses = 4
	var first_binding := AISActionBinding.new()
	first_binding.binding_id = &"door.first"
	first_binding.definition = definition
	var second_binding := AISActionBinding.new()
	second_binding.binding_id = &"door.second"
	second_binding.definition = definition
	var first_state := AISBindingRuntimeState.create(first_binding)
	var second_state := AISBindingRuntimeState.create(second_binding)
	runner.check(
		first_state != null and second_state != null and first_state != second_state,
		"shared definition creates distinct binding runtime state"
	)
	if first_state == null or second_state == null:
		return
	first_state.remaining_uses -= 1
	first_state.retained_progress = 0.75
	first_state.enabled = false
	runner.check(
		second_state.remaining_uses == 4 and second_state.retained_progress == 0.0 and second_state.enabled,
		"mutating one runtime state does not affect another"
	)
	runner.check(
		definition.maximum_uses == 4 and definition.validate_configuration().code == &"OK",
		"runtime progress and enable state never mutate the shared definition"
	)


static func _valid_definition() -> AISInteractionDefinition:
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"door.open"
	definition.label = "Open door"
	return definition
