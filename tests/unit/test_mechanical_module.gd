extends RefCounted

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	for kind: int in range(AISMechanicalController.MechanismKind.DOOR, AISMechanicalController.MechanismKind.VALVE + 1):
		var mechanism := AISMechanicalController.new()
		mechanism.mechanism_id = StringName("mechanism_%d" % kind)
		mechanism.kind = kind
		var starting_value := 0.0 if kind in [AISMechanicalController.MechanismKind.SWITCH, AISMechanicalController.MechanismKind.LEVER] else 0.25
		mechanism.initial_value = starting_value
		root.add_child(mechanism)
		runner.check(mechanism.validate_configuration().code == &"OK" and is_equal_approx(mechanism.value, starting_value), "mechanism kind initializes a finite bounded state")
		if kind == AISMechanicalController.MechanismKind.SWITCH:
			mechanism.initial_value = 0.0
			mechanism.value = 0.0
			runner.check(mechanism.toggle().code == &"OK" and is_equal_approx(mechanism.value, 1.0), "switch toggles within binary limits")
		elif kind == AISMechanicalController.MechanismKind.LEVER:
			mechanism.minimum_value = 0.0
			mechanism.maximum_value = 1.0
			mechanism.initial_value = 0.0
			mechanism.value = 0.0
			runner.check(mechanism.toggle().code == &"OK" and is_equal_approx(mechanism.value, 1.0), "lever supports binary toggle state")
		else:
			runner.check(mechanism.toggle().code == &"UNSUPPORTED", "continuous mechanism does not accept binary toggle")
		mechanism.free()
	var door := AISMechanicalController.new()
	door.mechanism_id = &"west_door"
	door.kind = AISMechanicalController.MechanismKind.DOOR
	door.minimum_value = -0.5
	door.maximum_value = 2.0
	root.add_child(door)
	var observations: Array = []
	door.host_callback = func(id: StringName, kind: int, previous: float, next: float) -> AISInteractionResult:
		observations.append([id, kind, previous, next])
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")
	var changes: Array[float] = []
	door.value_changed.connect(func(_previous: float, next: float) -> void: changes.append(next))
	runner.check(door.set_value(1.25).code == &"OK" and observations.size() == 1 and changes == [1.25], "door change commits state and notifies the host callback")
	runner.check(door.set_value(2.1).code == &"OUT_OF_RANGE" and is_equal_approx(door.value, 1.25), "mechanical limits reject invalid state without mutation")
	runner.check(door.adjust(1.0, 0.25).code == &"OK" and is_equal_approx(door.value, 1.5), "continuous mechanisms support bounded incremental adjustment")
	door.host_callback = func(_id: StringName, _kind: int, _previous: float, _next: float) -> AISInteractionResult:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"ADAPTER_REJECTED", "host veto")
	runner.check(door.set_value(1.75).code == &"ADAPTER_REJECTED" and is_equal_approx(door.value, 1.5), "host callback can reject a state change before local commit")
	door.host_callback = Callable()
	door.maximum_value = NAN
	runner.check(door.validate_configuration().code == &"INVALID_CONFIGURATION", "non-finite mechanical limits are rejected")
	var source := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/modules/mechanical/mechanical_controller.gd")
	runner.check(not source.contains("AnimationPlayer") and not source.contains("play("), "mechanical module contains no animation playback control")
	root.free()
