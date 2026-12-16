extends RefCounted

class CountEffect extends AISInteractionEffect:
	var commits := 0
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		commits += 1
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var world := AISInteractionWorld.new()
	root.add_child(world)
	var target := AISInteractableComponent.new()
	root.add_child(target)
	var actor := AISInteractorComponent.new()
	actor.persistent_id = &"player_one"
	root.add_child(actor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	world.register_interactable(&"door_one", target)
	world.register_interactor(actor)
	var uses_definition := _definition(&"door.use", 3, false)
	uses_definition.cooldown_seconds = 2.0
	var uses_binding := _binding(&"use_door", uses_definition)
	var session_definition := _definition(&"door.session", -1, true)
	session_definition.mode = AISInteractionTypes.InteractionMode.SESSION
	var effect := CountEffect.new()
	session_definition.effects = [effect]
	var session_binding := _binding(&"door_session", session_definition)
	target.register_binding(uses_binding)
	target.register_binding(session_binding)
	target.commit_binding_use(uses_binding.binding_id)
	var started := manager.start_session(AISInteractionContext.create(&"persist_live", actor, target, session_binding, null, null, world))
	manager.get_session(started.session_id).progress = 0.4
	manager.get_session(started.session_id).count = 2
	var data := AISInteractionPersistenceService.serialize_world(world, manager)
	runner.check(data.schema_version == 1 and data.objects.size() == 1 and data.resumable_sessions.size() == 1, "serializer records schema, bindings and only opt-in resumable sessions")
	var restored_root := Node.new()
	runner.root.add_child(restored_root)
	var restored_world := AISInteractionWorld.new()
	restored_root.add_child(restored_world)
	var restored_target := AISInteractableComponent.new()
	restored_root.add_child(restored_target)
	var restored_actor := AISInteractorComponent.new()
	restored_actor.persistent_id = &"player_one"
	restored_root.add_child(restored_actor)
	var restored_manager := AISInteractionSessionManager.new()
	restored_root.add_child(restored_manager)
	restored_world.register_interactable(&"door_one", restored_target)
	restored_world.register_interactor(restored_actor)
	var restored_use_binding := _binding(&"use_door", uses_definition)
	var restored_session_binding := _binding(&"door_session", session_definition)
	restored_target.register_binding(restored_use_binding)
	restored_target.register_binding(restored_session_binding)
	var restored := AISInteractionPersistenceService.restore_world(restored_world, data, restored_manager)
	runner.check(restored.code == &"OK" and restored.data.restored_bindings == 2 and restored.data.resumed_sessions == 1, "persistence restores binding state and resumable session")
	runner.check(restored_target.get_binding_runtime_state(&"use_door").remaining_uses == 2, "round trip restores remaining uses")
	var resumed := restored_manager.get_all_sessions()[0]
	runner.check(resumed.session_id != StringName(data.resumable_sessions[0].source_session_id) and is_equal_approx(resumed.progress, 0.4) and resumed.count == 2, "resume creates a fresh session ID and restores primitive progress")
	runner.check(effect.commits == 0, "restoring a resumable session does not replay effects")
	var unknown := data.duplicate(true)
	unknown.objects.append({"object_id": "missing_object", "bindings": [{"binding_id": "gone", "enabled": true, "remaining_uses": 0, "cooldown_remaining": 0.0}]})
	unknown.objects[0].bindings.append({"binding_id": "unknown_binding", "enabled": true, "remaining_uses": 0, "cooldown_remaining": 0.0})
	var unknown_result := AISInteractionPersistenceService.restore_world(restored_world, unknown)
	runner.check(unknown_result.code == &"OK" and unknown_result.data.skipped_records >= 1, "unknown stable object IDs are skipped and reported")
	var corrupt := data.duplicate(true)
	corrupt.objects.append(corrupt.objects[0].duplicate(true))
	runner.check(AISInteractionPersistenceService.restore_world(restored_world, corrupt).code == &"PERSISTENCE_INVALID", "duplicate object records are rejected")
	var unsupported := data.duplicate(true)
	unsupported.schema_version = 99
	runner.check(AISInteractionPersistenceService.restore_world(restored_world, unsupported).code == &"PERSISTENCE_VERSION_UNSUPPORTED", "unsupported schema version is reported")
	var invalid_uses := data.duplicate(true)
	invalid_uses.objects[0].bindings[0].remaining_uses = 999
	runner.check(AISInteractionPersistenceService.restore_world(restored_world, invalid_uses).code == &"PERSISTENCE_INVALID", "corrupt runtime values are rejected before application")
	restored_root.free()
	root.free()

static func _definition(action_id: StringName, maximum_uses: int, resumable: bool) -> AISInteractionDefinition:
	var definition := AISInteractionDefinition.new()
	definition.action_id = action_id
	definition.label = String(action_id)
	definition.maximum_uses = maximum_uses
	definition.resumable = resumable
	return definition

static func _binding(binding_id: StringName, definition: AISInteractionDefinition) -> AISActionBinding:
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
