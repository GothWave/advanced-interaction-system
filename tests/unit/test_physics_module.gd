extends RefCounted

static func run(runner: Object) -> void:
	var root := Node3D.new()
	runner.root.add_child(root)
	var controller := AISPhysicsInteractionController.new()
	root.add_child(controller)
	var body := RigidBody3D.new()
	body.mass = 1.0
	root.add_child(body)
	var anchor := Node3D.new()
	anchor.position = Vector3(1.0, 0.0, 0.0)
	root.add_child(anchor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var actor := AISInteractorComponent.new()
	var target := AISInteractableComponent.new()
	root.add_child(actor)
	root.add_child(target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"physics.grab"
	definition.label = "Grab"
	definition.mode = AISInteractionTypes.InteractionMode.SESSION
	var binding := AISActionBinding.new()
	binding.binding_id = &"grab"
	binding.definition = definition
	target.register_binding(binding)
	var session_start := manager.start_session(AISInteractionContext.create(&"physics_grab", actor, target, binding))
	var session := manager.get_session(session_start.session_id)
	runner.check(controller.begin_grab(body, anchor, session).code == &"OK" and controller.is_grabbing(), "bounded grab begins and registers terminal cleanup")
	var force := AISPhysicsInteractionController.calculate_spring_force(Vector3.ZERO, Vector3(100.0, 0.0, 0.0), Vector3.ZERO, 100.0, 0.0, 12.0)
	runner.check(is_equal_approx(force.length(), 12.0), "spring force is clamped to its configured maximum")
	runner.check(AISPhysicsInteractionController.calculate_spring_force(Vector3.ZERO, Vector3.ONE, Vector3.ZERO, 1.0, 0.0, 0.0) == Vector3.ZERO, "invalid force limit cannot create unbounded force")
	manager.cancel_session(session.session_id)
	runner.check(not controller.is_grabbing() and not controller.is_physics_processing(), "session cancellation releases grab force processing")
	var push_result := controller.apply_push(body, Vector3.RIGHT, 100.0)
	await runner.physics_frame
	runner.check(push_result.code == &"OK" and body.linear_velocity.length() <= controller.max_impulse + 0.01, "push impulse is bounded")
	body.linear_velocity = Vector3.ZERO
	var pull_result := controller.apply_pull(body, Vector3.RIGHT, 1.0)
	await runner.physics_frame
	runner.check(pull_result.code == &"OK" and body.linear_velocity.x < 0.0, "pull applies force toward the supplied source direction")
	runner.check(controller.apply_rotate(body, Vector3.UP, 100.0).code == &"OK", "rotation torque uses the bounded torque path")
	var distant := RigidBody3D.new()
	distant.position = Vector3(10.0, 0.0, 0.0)
	root.add_child(distant)
	runner.check(controller.begin_grab(distant, anchor).code == &"OUT_OF_RANGE", "grab rejects bodies beyond configured range")
	controller.release_grab()
	runner.check(not controller.is_physics_processing(), "explicit release stops all ongoing constraint forces")
	root.free()
