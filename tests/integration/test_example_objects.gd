extends RefCounted

class EffectCommitter extends RefCounted:
	var context: AISInteractionContext
	func commit(_session: AISInteractionSession) -> AISInteractionResult:
		return AISInteractionEffectTransaction.execute(context.binding.definition.effects, context)

static func run(runner: Object) -> void:
	var examples: Node = (load("res://examples/example_objects.tscn") as PackedScene).instantiate()
	runner.root.add_child(examples)
	await runner.process_frame
	var fixtures: Dictionary = examples.get("fixtures")
	runner.check(fixtures.size() == 7, "example scene creates door, drawer, switch, container, terminal, pickup and vehicle fixtures")
	var names := ["Door", "Drawer", "Switch", "Container", "Terminal", "Pickup", "Vehicle"]
	for name: String in names:
		var fixture: Dictionary = fixtures[name]
		runner.check(fixture.target.get_registered_bindings().size() == 1 and fixture.binding.validate_configuration().code == &"OK", "%s fixture has reproducible binding setup" % name)
	var actor_one := AISInteractorComponent.new()
	var actor_two := AISInteractorComponent.new()
	runner.root.add_child(actor_one)
	runner.root.add_child(actor_two)
	var manager := AISInteractionSessionManager.new()
	runner.root.add_child(manager)
	var progress_executor := AISProgressActionExecutor.new()
	progress_executor.session_manager = manager
	runner.root.add_child(progress_executor)
	var continuous_executor := examples.get_node("DrawerContinuousExecutor") as AISContinuousActionExecutor
	continuous_executor.session_manager = manager
	var instant_executor := AISInstantActionExecutor.new()
	runner.root.add_child(instant_executor)
	var door: Dictionary = fixtures.Door
	var door_context := AISInteractionContext.create(&"example_door", actor_one, door.target, door.binding)
	var door_started := progress_executor.begin(door_context)
	progress_executor.update_input(door_started.session_id, true, 0.25)
	var door_done := progress_executor.update_input(door_started.session_id, true, 0.25)
	runner.check(door_done.code == &"OK" and is_equal_approx(door.mechanism.value, 1.0), "timed door hold completes and opens its mechanical state")
	var drawer: Dictionary = fixtures.Drawer
	var drawer_started := continuous_executor.begin(AISInteractionContext.create(&"example_drawer", actor_one, drawer.target, drawer.binding))
	continuous_executor.update_input(drawer_started.session_id, 0.75)
	runner.check(is_equal_approx(drawer.mechanism.value, 0.75), "continuous drawer input updates bounded travel")
	continuous_executor.complete(drawer_started.session_id)
	for name: String in ["Switch", "Terminal", "Pickup"]:
		var fixture: Dictionary = fixtures[name]
		var outcome := instant_executor.execute(AISInteractionContext.create(StringName("example_%s" % name.to_lower()), actor_one, fixture.target, fixture.binding))
		runner.check(outcome.code == &"OK", "%s fixture instant action commits" % name)
	runner.check(fixtures.Switch.mechanism.value == 1.0 and fixtures.Terminal.target.get_meta("terminal_active") and fixtures.Pickup.target.get_meta("picked_up"), "switch, terminal and pickup outcomes match their fixture descriptions")
	var channels := AISInteractionChannelCoordinator.new()
	channels.session_manager = manager
	runner.root.add_child(channels)
	manager.channel_coordinator = channels
	var cooperative := AISCooperativeSessionCoordinator.new()
	cooperative.session_manager = manager
	runner.root.add_child(cooperative)
	var vehicle: Dictionary = fixtures.Vehicle
	var vehicle_context := AISInteractionContext.create(&"example_vehicle", actor_one, vehicle.target, vehicle.binding)
	var shared := cooperative.begin(vehicle_context, 2)
	cooperative.join(shared.session_id, AISInteractionContext.create(&"example_vehicle_second", actor_two, vehicle.target, vehicle.binding))
	cooperative.mark_ready(shared.session_id, actor_one)
	cooperative.mark_ready(shared.session_id, actor_two)
	var committer := EffectCommitter.new()
	committer.context = vehicle_context
	var vehicle_done := cooperative.commit_if_ready(shared.session_id, Callable(committer, "commit"))
	runner.check(vehicle_done.code == &"OK" and vehicle.target.get_meta("vehicle_occupied"), "vehicle fixture commits only after two-person cooperative readiness")
	manager.cancel_session(door_started.session_id)
	examples.free()
