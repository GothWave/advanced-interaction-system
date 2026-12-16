extends Node3D

@export var first_person := true

var world: AISInteractionWorld
var primary_interactor: AISInteractorComponent
var npc_interactor: AISInteractorComponent
var target: AISInteractableComponent
var binding: AISActionBinding
var controller_bridge: AISControllerBridge
var _hud: Label

func _ready() -> void:
	_build_environment()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		request_manual_interaction()

func request_manual_interaction() -> AISInteractionResult:
	var result := primary_interactor.request_interaction(binding, target, {"source": "manual_player"})
	_update_hud("Player request: %s" % result.code)
	return result

func request_npc_interaction() -> AISInteractionResult:
	var result := npc_interactor.request_interaction(binding, target, {"source": "npc"})
	_update_hud("NPC request: %s" % result.code)
	return result

func request_controller_intent(intent: StringName) -> AISInteractionResult:
	if controller_bridge == null:
		controller_bridge = AISControllerBridge.new()
	return controller_bridge.execute_intent(intent, {"source": "demo_controller_request"})

func _build_environment() -> void:
	world = AISInteractionWorld.new()
	world.name = "InteractionWorld"
	add_child(world)
	var executor := AISInstantActionExecutor.new()
	executor.name = "InstantExecutor"
	add_child(executor)
	world.set_request_handler(Callable(executor, "execute"))
	var player := CharacterBody3D.new()
	player.name = "Player"
	add_child(player)
	var player_mesh := MeshInstance3D.new()
	player_mesh.mesh = CapsuleMesh.new()
	player_mesh.position.y = 0.9
	player.add_child(player_mesh)
	var camera := Camera3D.new()
	camera.name = "PlayerCamera"
	if first_person:
		camera.position = Vector3(0.0, 1.55, 0.0)
	else:
		camera.position = Vector3(0.0, 3.0, 6.0)
	player.add_child(camera)
	if not first_person:
		camera.look_at(Vector3(0.0, 1.0, 0.0))
	primary_interactor = AISInteractorComponent.new()
	primary_interactor.name = "PlayerInteractor"
	primary_interactor.detection_origin = camera
	player.add_child(primary_interactor)
	var npc := Node3D.new()
	npc.name = "NPC"
	npc.position = Vector3(2.0, 0.0, 0.0)
	add_child(npc)
	var npc_mesh := MeshInstance3D.new()
	npc_mesh.mesh = CapsuleMesh.new()
	npc_mesh.position.y = 0.9
	npc.add_child(npc_mesh)
	npc_interactor = AISInteractorComponent.new()
	npc_interactor.name = "NPCInteractor"
	npc.add_child(npc_interactor)
	var target_node := Node3D.new()
	target_node.name = "DemoTerminal"
	target_node.position = Vector3(0.0, 0.0, -3.0)
	add_child(target_node)
	var target_mesh := MeshInstance3D.new()
	target_mesh.mesh = BoxMesh.new()
	target_mesh.position.y = 0.7
	target_node.add_child(target_mesh)
	target = AISInteractableComponent.new()
	target.name = "TerminalInteractable"
	target_node.add_child(target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"demo.activate_terminal"
	definition.label = "Activate terminal"
	definition.mode = AISInteractionTypes.InteractionMode.INSTANT
	definition.effects = [AISDemoCountEffect.new()]
	binding = AISActionBinding.new()
	binding.binding_id = &"activate_terminal"
	binding.definition = definition
	target.register_binding(binding)
	world.register_interactable(&"demo_terminal", target)
	world.register_interactor(primary_interactor)
	world.register_interactor(npc_interactor)
	_add_floor()
	_add_hud()
	var npc_timer := Timer.new()
	npc_timer.name = "NPCRequestTimer"
	npc_timer.one_shot = true
	npc_timer.wait_time = 2.0
	add_child(npc_timer)
	npc_timer.timeout.connect(request_npc_interaction)
	npc_timer.start()

func _add_floor() -> void:
	var floor := StaticBody3D.new()
	floor.name = "Floor"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(12.0, 0.2, 12.0)
	collision.shape = shape
	collision.position.y = -0.1
	floor.add_child(collision)
	var mesh := MeshInstance3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = shape.size
	mesh.mesh = floor_mesh
	mesh.position.y = -0.1
	floor.add_child(mesh)
	add_child(floor)

func _add_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DemoHUD"
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(16.0, 16.0)
	_hud.text = "Press E to interact. NPC request runs after 2 seconds."
	layer.add_child(_hud)

func _update_hud(message: String) -> void:
	if _hud != null:
		_hud.text = "%s\nCommitted interactions: %d" % [message, int(target.get_meta("demo_interaction_count", 0))]
