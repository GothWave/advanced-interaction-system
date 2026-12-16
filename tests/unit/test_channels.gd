extends RefCounted

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var target := AISInteractableComponent.new()
	root.add_child(target)
	var actor := AISInteractorComponent.new()
	root.add_child(actor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var coordinator := AISInteractionChannelCoordinator.new()
	coordinator.session_manager = manager
	root.add_child(coordinator)
	manager.channel_coordinator = coordinator
	var first_channels: Array[StringName] = [&"left_hand", &"door"]
	var left_channel: Array[StringName] = [&"free_channel", &"left_hand"]
	var right_channel: Array[StringName] = [&"right_hand"]
	var first_binding := _binding(&"channel_first", first_channels)
	var second_binding := _binding(&"channel_second", left_channel)
	var third_binding := _binding(&"channel_third", right_channel)
	target.register_binding(first_binding)
	target.register_binding(second_binding)
	target.register_binding(third_binding)
	var first := manager.start_session(AISInteractionContext.create(&"channel_context_1", actor, target, first_binding))
	var second := manager.start_session(AISInteractionContext.create(&"channel_context_2", actor, target, second_binding))
	var third := manager.start_session(AISInteractionContext.create(&"channel_context_3", actor, target, third_binding))
	runner.check(first.code == &"OK", "session atomically acquires multiple arbitrary channels")
	runner.check(second.code == &"BUSY", "overlapping channel reservations conflict")
	runner.check(coordinator.are_available([&"free_channel"]), "failed multi-channel acquisition does not leave a partial reservation")
	runner.check(third.code == &"OK", "independent channels coexist")
	runner.check(not coordinator.are_available([&"left_hand"]) and not coordinator.are_available([&"right_hand"]) and coordinator.are_available([&"right_hand"], third.session_id), "channel availability query reflects independent active owners")
	manager.begin_completion(first.session_id)
	manager.complete_session(first.session_id)
	runner.check(coordinator.are_available([&"left_hand", &"door"]), "terminal session cleanup releases all channels")
	var acquired := manager.start_session(AISInteractionContext.create(&"channel_context_4", actor, target, second_binding))
	runner.check(acquired.code == &"OK" and coordinator.get_channel_owner(&"left_hand") == acquired.session_id, "released channel can be acquired by a new session")
	manager.cancel_session(acquired.session_id)
	manager.cancel_session(third.session_id)
	root.free()

static func _binding(binding_id: StringName, channels: Array[StringName]) -> AISActionBinding:
	var definition := AISInteractionDefinition.new()
	definition.action_id = binding_id
	definition.label = String(binding_id)
	definition.channels = channels
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
