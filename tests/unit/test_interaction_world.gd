extends RefCounted


static func run(runner: Object) -> void:
	var world_a := AISInteractionWorld.new()
	var world_b := AISInteractionWorld.new()
	runner.root.add_child(world_a)
	runner.root.add_child(world_b)
	var interactor_a := AISInteractorComponent.new()
	var interactor_b := AISInteractorComponent.new()
	var target_a := AISInteractableComponent.new()
	var target_b := AISInteractableComponent.new()
	runner.root.add_child(interactor_a)
	runner.root.add_child(interactor_b)
	runner.root.add_child(target_a)
	runner.root.add_child(target_b)
	var binding_a := _make_binding(&"door.open.a")
	var binding_b := _make_binding(&"door.open.b")
	target_a.register_binding(binding_a)
	target_b.register_binding(binding_b)
	runner.check(world_a.register_interactor(interactor_a).code == &"OK", "interactor registers in first world")
	runner.check(world_b.register_interactor(interactor_b).code == &"OK", "interactor registers in second world")
	runner.check(world_a.register_interactable(&"door:front", target_a).code == &"OK", "target registers by stable ID")
	runner.check(world_b.register_interactable(&"door:front", target_b).code == &"OK", "same stable ID is allowed in independent worlds")
	runner.check(world_a.get_interactable(&"door:front") == target_a, "first world resolves its own target")
	runner.check(world_b.get_interactable(&"door:front") == target_b, "second world resolves its own target")
	runner.check(
		world_b.register_interactable(&"door:other", target_a).code == &"CONFLICT",
		"same target cannot be registered in two worlds"
	)
	runner.check(
		world_a.register_interactable(&"door:front", target_b).code == &"DUPLICATE_ID",
		"duplicate target ID in one world is rejected"
	)
	runner.check(
		world_a.register_interactor(interactor_a).code == &"OK",
		"re-registering the same interactor is idempotent"
	)
	runner.check(
		world_b.register_interactor(interactor_a).code == &"CONFLICT",
		"same interactor cannot be registered in two worlds"
	)
	runner.check(
		interactor_a.request_interaction(binding_b, target_b).code == &"UNAUTHORIZED",
		"interactor cannot request across world scopes"
	)

	var handled_worlds: Array[Node] = []
	var handler := func(context: AISInteractionContext) -> AISInteractionResult:
		handled_worlds.append(context.world)
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "scoped service")
	runner.check(world_a.set_request_handler(handler).code == &"OK", "world accepts explicit request handler")
	runner.check(
		interactor_a.request_interaction(binding_a, target_a).status == AISInteractionTypes.ResultStatus.ACCEPTED,
		"world injects its service into registered interactor"
	)
	runner.check(handled_worlds.size() == 1 and handled_worlds[0] == world_a, "context carries its registered world scope")
	runner.check(
		world_b.set_request_handler(func(_context: AISInteractionContext, _extra: Variant) -> AISInteractionResult: return AISInteractionResult.new()).code == &"INVALID_ARGUMENT",
		"world rejects handler with incompatible signature"
	)
	runner.check(world_a.unregister_interactor(interactor_a).code == &"OK", "interactor can be explicitly unregistered")
	runner.check(world_a.unregister_interactable(&"door:front").code == &"OK", "target can be explicitly unregistered")
	runner.check(
		interactor_a.request_interaction(binding_a, target_a).code == &"UNAVAILABLE",
		"unregistering clears the world-owned request handler"
	)
	runner.check(
		world_a.unregister_interactor(interactor_a).code == &"NOT_FOUND",
		"unknown unregistration returns not found"
	)
	runner.check(world_a.get_interactable(&"door:front") == null, "unregistered target is no longer visible")

	var transient_target := AISInteractableComponent.new()
	runner.root.add_child(transient_target)
	runner.check(world_a.register_interactable(&"transient", transient_target).code == &"OK", "transient target registers")
	transient_target.free()
	runner.check(
		world_a.get_interactable(&"transient") == null,
		"tree-exit callback removes freed target registration"
	)
	var transient_interactor := AISInteractorComponent.new()
	runner.root.add_child(transient_interactor)
	runner.check(world_a.register_interactor(transient_interactor).code == &"OK", "transient interactor registers")
	var transient_id := transient_interactor.get_instance_id()
	transient_interactor.free()
	runner.check(
		world_a.get_interactor(transient_id) == null,
		"tree-exit callback removes freed interactor registration"
	)
	var not_in_tree := AISInteractableComponent.new()
	runner.check(
		world_a.register_interactable(&"detached", not_in_tree).code == &"INVALID_ARGUMENT",
		"detached target cannot enter a scoped registry"
	)
	not_in_tree.free()
	world_a.free()
	world_b.free()
	runner.check(
		interactor_b._get_world_scope() == null and target_b._get_world_scope() == null,
		"world teardown releases component scope ownership"
	)
	interactor_a.free()
	interactor_b.free()
	target_a.free()
	target_b.free()


static func _make_binding(binding_id: StringName) -> AISActionBinding:
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"door.open"
	definition.label = "Open door"
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
