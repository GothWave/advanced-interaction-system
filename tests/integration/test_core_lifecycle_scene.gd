extends RefCounted

class CountEffect extends AISInteractionEffect:
	var commits := 0
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		commits += 1
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func run(runner: Object) -> void:
	var scene := Node3D.new()
	scene.name = "AISCoreLifecycleFixture"
	runner.root.add_child(scene)
	var world := AISInteractionWorld.new()
	scene.add_child(world)
	var target := AISInteractableComponent.new()
	target.name = "Interactable"
	scene.add_child(target)
	var actor := AISInteractorComponent.new()
	actor.name = "Interactor"
	scene.add_child(actor)
	var executor := AISInstantActionExecutor.new()
	scene.add_child(executor)
	var effect := CountEffect.new()
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"scene.open"
	definition.label = "Open"
	definition.effects = [effect]
	var binding := AISActionBinding.new()
	binding.binding_id = &"open_gate"
	binding.definition = definition
	target.register_binding(binding)
	runner.check(world.register_interactor(actor).code == &"OK", "real scene registers its interactor")
	runner.check(world.register_interactable(&"gate", target).code == &"OK", "real scene registers its target by stable ID")
	world.set_request_handler(Callable(executor, "execute"))
	var outcome := actor.request_interaction(binding, target, {"source": "integration_scene"})
	runner.check(outcome.code == &"OK" and effect.commits == 1, "real scene request completes the full validated effect lifecycle")
	runner.check(target.get_binding_runtime_state(&"open_gate").remaining_uses == -1, "real scene leaves unlimited binding state consistent after commit")
	var manager := AISInteractionSessionManager.new()
	scene.add_child(manager)
	var session_definition := AISInteractionDefinition.new()
	session_definition.action_id = &"scene.wait"
	session_definition.label = "Wait"
	session_definition.mode = AISInteractionTypes.InteractionMode.SESSION
	var session_binding := AISActionBinding.new()
	session_binding.binding_id = &"wait_for_signal"
	session_binding.definition = session_definition
	target.register_binding(session_binding)
	var session := manager.start_session(AISInteractionContext.create(&"scene_session", actor, target, session_binding, null, null, world))
	actor.queue_free()
	await runner.process_frame
	manager.tick(0.0, 1.0)
	runner.check(manager.get_session(session.session_id).get_terminal_result().code == &"PARTICIPANT_LOST", "scene participant deletion terminates and cleans up its managed session")
	scene.free()
