extends RefCounted

static func run(runner: Object) -> void:
	_test_malformed_request_fuzz(runner)
	_test_scene_removal_releases_resources(runner)
	_test_persistence_rejects_without_partial_mutation(runner)


static func _test_malformed_request_fuzz(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var actor := AISInteractorComponent.new()
	var target := AISInteractableComponent.new()
	root.add_child(actor)
	root.add_child(target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"reliability.fuzz"
	definition.label = "Reliability fuzz"
	var binding := AISActionBinding.new()
	binding.binding_id = &"reliability_fuzz"
	binding.definition = definition
	var invalid_ids: Array[Variant] = [null, false, 0, -1, 1.5, "", "bad id", [], {}, Vector2.ZERO]
	var invalid_payloads: Array[Variant] = [Node.new(), Resource.new(), Vector2(INF, 0.0), Callable(), RID()]
	var rejected := 0
	for index in range(invalid_ids.size()):
		var invalid_id: Variant = invalid_ids[index]
		var invalid_id_context := AISInteractionContext.create(invalid_id, actor, target, binding)
		if invalid_id_context.validate_references().code == &"INVALID_ARGUMENT":
			rejected += 1
	for index in range(invalid_payloads.size()):
		var invalid_payload: Variant = invalid_payloads[index]
		var invalid_payload_context := AISInteractionContext.create(StringName("fuzz_payload_%d" % index), actor, target, binding, invalid_payload)
		if invalid_payload_context.validate_references().code == &"INVALID_ARGUMENT":
			rejected += 1
		if invalid_payload is Node:
			invalid_payload.free()
	runner.check(rejected == invalid_ids.size() + invalid_payloads.size(), "malformed request fuzz corpus is rejected without crashing")
	root.free()


static func _test_scene_removal_releases_resources(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var channels := AISInteractionChannelCoordinator.new()
	channels.session_manager = manager
	root.add_child(channels)
	manager.channel_coordinator = channels
	var ownership := AISOwnershipCoordinator.new()
	ownership.session_manager = manager
	root.add_child(ownership)
	manager.ownership_coordinator = ownership
	var target := AISInteractableComponent.new()
	var actor := AISInteractorComponent.new()
	root.add_child(target)
	root.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"reliability.removal"
	definition.label = "Removal"
	definition.mode = AISInteractionTypes.InteractionMode.SESSION
	definition.channels = [&"reliability_channel"]
	definition.concurrency_policy = AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT
	var binding := AISActionBinding.new()
	binding.binding_id = &"reliability_removal"
	binding.definition = definition
	target.register_binding(binding)
	var started := manager.start_session(AISInteractionContext.create(&"removal_request", actor, target, binding))
	var session_id := started.session_id
	var finished_count: Array[bool] = []
	manager.session_finished.connect(func(_session: AISInteractionSession, _result: AISInteractionResult) -> void: finished_count.append(true))
	runner.check(started.code == &"OK" and channels.get_channel_owner(&"reliability_channel") == session_id and not ownership.get_debug_snapshot().tokens.is_empty(), "session holds channel and ownership before participant removal")
	actor.queue_free()
	await runner.process_frame
	manager.tick(0.0, 0.0)
	runner.check(manager.get_session(session_id).get_terminal_result().code == &"PARTICIPANT_LOST", "removed participant terminates its live session")
	runner.check(channels.get_channel_owner(&"reliability_channel") == &"" and ownership.get_debug_snapshot().tokens.is_empty(), "participant removal releases channel and ownership resources")
	manager.cancel_session(session_id)
	runner.check(finished_count.size() == 1, "duplicate terminal callback is suppressed after scene removal")
	root.free()


static func _test_persistence_rejects_without_partial_mutation(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var world := AISInteractionWorld.new()
	var target := AISInteractableComponent.new()
	root.add_child(world)
	root.add_child(target)
	world.register_interactable(&"reliability_object", target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"reliability.persist"
	definition.label = "Persistence"
	definition.maximum_uses = 5
	var binding := AISActionBinding.new()
	binding.binding_id = &"reliability_persist"
	binding.definition = definition
	target.register_binding(binding)
	var malformed := {"schema_version": 0, "objects": [], "resumable_sessions": []}
	runner.check(AISInteractionPersistenceService.restore_world(world, malformed).code == &"PERSISTENCE_VERSION_UNSUPPORTED", "legacy schema without a migration is rejected explicitly")
	var record := AISInteractionPersistenceService.serialize_world(world)
	record.objects.append({"object_id": "broken", "bindings": "not-an-array"})
	var result := AISInteractionPersistenceService.restore_world(world, record)
	runner.check(result.code == &"PERSISTENCE_INVALID" and target.get_binding_runtime_state(binding.binding_id).remaining_uses == 5, "invalid save is rejected before any runtime state is applied")
	root.free()
