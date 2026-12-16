extends Node3D

var fixtures: Dictionary = {}

func _ready() -> void:
	build_fixtures()

func build_fixtures() -> void:
	_add_fixture("Door", AISMechanicalController.MechanismKind.DOOR, &"open_door", AISInteractionTypes.InteractionMode.HOLD, 0.5, _mechanical_effect(1.0))
	_add_fixture("Drawer", AISMechanicalController.MechanismKind.DRAWER, &"move_drawer", AISInteractionTypes.InteractionMode.CONTINUOUS, 0.0, null)
	_add_fixture("Switch", AISMechanicalController.MechanismKind.SWITCH, &"toggle_switch", AISInteractionTypes.InteractionMode.INSTANT, 0.0, _mechanical_effect(1.0))
	_add_fixture("Container", -1, &"open_container", AISInteractionTypes.InteractionMode.HOLD, 0.5, _metadata_effect(&"container_open", true))
	_add_fixture("Terminal", -1, &"activate_terminal", AISInteractionTypes.InteractionMode.INSTANT, 0.0, _metadata_effect(&"terminal_active", true))
	_add_fixture("Pickup", -1, &"collect_pickup", AISInteractionTypes.InteractionMode.INSTANT, 0.0, _metadata_effect(&"picked_up", true))
	_add_fixture("Vehicle", -1, &"enter_vehicle_coop", AISInteractionTypes.InteractionMode.SESSION, 0.0, _metadata_effect(&"vehicle_occupied", true))
	var drawer: Dictionary = fixtures["Drawer"]
	var drawer_mechanism: AISMechanicalController = drawer.mechanism
	var continuous_executor := AISContinuousActionExecutor.new()
	continuous_executor.name = "DrawerContinuousExecutor"
	add_child(continuous_executor)
	continuous_executor.input_updated.connect(func(_session_id: StringName, value: Variant) -> void: drawer_mechanism.set_value(float(value)))

func _add_fixture(object_name: String, mechanism_kind: int, binding_id: StringName, mode: int, duration: float, effect: AISInteractionEffect) -> void:
	var object_node := Node3D.new()
	object_node.name = object_name
	object_node.position = Vector3(float(fixtures.size()) * 1.5, 0.0, 0.0)
	add_child(object_node)
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.position.y = 0.5
	object_node.add_child(mesh)
	var target := AISInteractableComponent.new()
	target.name = "Interactable"
	object_node.add_child(target)
	var mechanism: AISMechanicalController
	if mechanism_kind >= 0:
		mechanism = AISMechanicalController.new()
		mechanism.name = "MechanicalController"
		mechanism.mechanism_id = StringName(object_name.to_snake_case())
		mechanism.kind = mechanism_kind
		target.add_child(mechanism)
	var definition := AISInteractionDefinition.new()
	definition.action_id = StringName("example.%s" % binding_id)
	definition.label = object_name
	definition.mode = mode
	definition.duration_seconds = duration
	if mode == AISInteractionTypes.InteractionMode.CONTINUOUS:
		definition.continuous_minimum = 0.0
		definition.continuous_maximum = 1.0
	if mode == AISInteractionTypes.InteractionMode.SESSION:
		definition.channels = [&"vehicle_driver"]
	if effect != null:
		definition.effects = [effect]
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	target.register_binding(binding)
	fixtures[object_name] = {"node": object_node, "target": target, "binding": binding, "mechanism": mechanism}

func _mechanical_effect(value: float) -> AISExampleStateEffect:
	var effect := AISExampleStateEffect.new()
	effect.use_mechanical_state = true
	effect.mechanical_value = value
	return effect

func _metadata_effect(key: StringName, value: Variant) -> AISExampleStateEffect:
	var effect := AISExampleStateEffect.new()
	effect.state_key = key
	effect.state_value = value
	return effect
