class_name AISInteractionPersistenceService
extends RefCounted

const SCHEMA_VERSION := 1

static func serialize_world(world: AISInteractionWorld, session_manager: AISInteractionSessionManager = null) -> Dictionary:
	if world == null or not is_instance_valid(world):
		return {}
	var objects: Array[Dictionary] = []
	for target: AISInteractableComponent in world.get_registered_interactables():
		var object_id := world.get_object_id(target)
		if not AISInteractionTypes.is_valid_identifier(object_id):
			continue
		var bindings: Array[Dictionary] = []
		for binding_id: StringName in target.get_binding_ids():
			var state := target.get_binding_runtime_state(binding_id)
			if state == null:
				continue
			bindings.append({
				"binding_id": String(binding_id),
				"enabled": state.enabled,
				"remaining_uses": state.remaining_uses,
				"cooldown_remaining": state.cooldown_remaining,
			})
		objects.append({"object_id": String(object_id), "bindings": bindings})
	var sessions: Array[Dictionary] = []
	if session_manager != null:
		for session: AISInteractionSession in session_manager.get_all_sessions():
			if session.state != AISInteractionSession.State.ACTIVE or session.context == null:
				continue
			var definition := session.context.binding.definition
			var target := session.context.target as AISInteractableComponent
			var interactor := session.context.interactor as AISInteractorComponent
			if target == null or interactor == null:
				continue
			var object_id := world.get_object_id(target)
			if not definition.resumable or session.context.point != null or not AISInteractionTypes.is_valid_identifier(object_id) or not AISInteractionTypes.is_valid_identifier(interactor.persistent_id):
				continue
			sessions.append({
				"source_session_id": String(session.session_id),
				"object_id": String(object_id),
				"interactor_id": String(interactor.persistent_id),
				"binding_id": String(session.context.binding.binding_id),
				"elapsed_seconds": session.elapsed_seconds,
				"progress": session.progress,
				"count": session.count,
				"stage_index": session.stage_index,
				"stage_states": session.stage_states.duplicate(true),
			})
	return {"schema_version": SCHEMA_VERSION, "objects": objects, "resumable_sessions": sessions}

static func restore_world(world: AISInteractionWorld, data: Variant, session_manager: AISInteractionSessionManager = null) -> AISInteractionResult:
	if world == null or not is_instance_valid(world) or typeof(data) != TYPE_DICTIONARY:
		return _error(&"PERSISTENCE_INVALID", "Persistence input or world is invalid.")
	if data.get("schema_version") != SCHEMA_VERSION:
		return _error(&"PERSISTENCE_VERSION_UNSUPPORTED", "Persistence schema version is unsupported.")
	if typeof(data.get("objects")) != TYPE_ARRAY or typeof(data.get("resumable_sessions", [])) != TYPE_ARRAY:
		return _error(&"PERSISTENCE_INVALID", "Persistence collections are malformed.")
	var prepared: Array[Dictionary] = []
	var seen_objects: Dictionary = {}
	var skipped := 0
	for raw_object: Variant in data.objects:
		if typeof(raw_object) != TYPE_DICTIONARY or typeof(raw_object.get("object_id")) not in [TYPE_STRING, TYPE_STRING_NAME] or typeof(raw_object.get("bindings")) != TYPE_ARRAY:
			return _error(&"PERSISTENCE_INVALID", "Object state record is malformed.")
		var object_id := StringName(raw_object.object_id)
		if not AISInteractionTypes.is_valid_identifier(object_id) or seen_objects.has(object_id):
			return _error(&"PERSISTENCE_INVALID", "Object IDs must be valid and unique.")
		seen_objects[object_id] = true
		var target := world.get_interactable(object_id)
		var seen_bindings: Dictionary = {}
		var entries: Array[Dictionary] = []
		for raw_binding: Variant in raw_object.bindings:
			if typeof(raw_binding) != TYPE_DICTIONARY:
				return _error(&"PERSISTENCE_INVALID", "Binding state record is malformed.")
			var binding_id: Variant = raw_binding.get("binding_id")
			var enabled_value: Variant = raw_binding.get("enabled")
			var uses: Variant = raw_binding.get("remaining_uses")
			var cooldown: Variant = raw_binding.get("cooldown_remaining")
			if typeof(binding_id) not in [TYPE_STRING, TYPE_STRING_NAME] or not AISInteractionTypes.is_valid_identifier(binding_id) or typeof(enabled_value) != TYPE_BOOL or typeof(uses) != TYPE_INT or uses < -1 or typeof(cooldown) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(cooldown)) or cooldown < 0.0 or seen_bindings.has(binding_id):
				return _error(&"PERSISTENCE_INVALID", "Binding state fields are invalid or duplicated.")
			seen_bindings[binding_id] = true
			var binding := _find_binding(target, StringName(binding_id))
			if target == null or binding == null:
				skipped += 1
				continue
			if binding.definition.maximum_uses != -1 and uses > binding.definition.maximum_uses:
				return _error(&"PERSISTENCE_INVALID", "Remaining uses exceed the current definition limit.")
			entries.append({"binding_id": StringName(binding_id), "enabled": enabled_value, "remaining_uses": uses, "cooldown_remaining": float(cooldown)})
		if target == null:
			skipped += 1
		prepared.append({"target": target, "entries": entries})
	var session_records: Array = data.get("resumable_sessions", [])
	var prepared_sessions: Array[Dictionary] = []
	var seen_sessions: Dictionary = {}
	for raw_session: Variant in session_records:
		if typeof(raw_session) != TYPE_DICTIONARY or not _session_record_is_valid(raw_session):
			return _error(&"PERSISTENCE_INVALID", "Resumable session record is malformed.")
		var source_id := StringName(raw_session.source_session_id)
		if seen_sessions.has(source_id):
			return _error(&"PERSISTENCE_INVALID", "Source session IDs must be unique.")
		seen_sessions[source_id] = true
		var target := world.get_interactable(StringName(raw_session.object_id))
		var interactor := world.get_interactor_by_stable_id(StringName(raw_session.interactor_id))
		var binding := _find_binding(target, StringName(raw_session.binding_id))
		if target == null or interactor == null or binding == null or not binding.definition.resumable or binding.point_id != &"" or session_manager == null:
			skipped += 1
			continue
		if float(raw_session.elapsed_seconds) >= binding.definition.timeout_seconds or float(raw_session.progress) > 1.0 or (binding.definition.stages.is_empty() and int(raw_session.stage_index) != 0) or (not binding.definition.stages.is_empty() and int(raw_session.stage_index) >= binding.definition.stages.size()):
			return _error(&"PERSISTENCE_INVALID", "Resumable session progress exceeds its definition bounds.")
		prepared_sessions.append({"target": target, "interactor": interactor, "binding": binding, "record": raw_session})
	var restored := 0
	for object_record: Dictionary in prepared:
		var target: AISInteractableComponent = object_record.target
		if target == null:
			continue
		for entry: Dictionary in object_record.entries:
			var applied := target.restore_binding_runtime_state(entry.binding_id, entry.enabled, entry.remaining_uses, entry.cooldown_remaining)
			if applied.code != &"OK":
				return _error(&"PERSISTENCE_INVALID", "Validated binding state could not be applied.")
			restored += 1
	var resumed := 0
	for item: Dictionary in prepared_sessions:
		var record: Dictionary = item.record
		var context := AISInteractionContext.create(
			StringName("restore_%d_%d" % [item.target.get_instance_id(), resumed]),
			item.interactor,
			item.target,
			item.binding,
			null,
			null,
			world,
			item.interactor._capability_snapshot()
		)
		var start := session_manager.start_session(context)
		if start.code != &"OK":
			skipped += 1
			continue
		var session := session_manager.get_session(start.session_id)
		session.elapsed_seconds = float(record.elapsed_seconds)
		session.progress = float(record.progress)
		session.count = int(record.count)
		session.stage_index = int(record.stage_index)
		session.stage_states = record.stage_states.duplicate(true)
		resumed += 1
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Persistence state restored.", {"restored_bindings": restored, "resumed_sessions": resumed, "skipped_records": skipped})

static func _session_record_is_valid(record: Dictionary) -> bool:
	for field: String in ["source_session_id", "object_id", "interactor_id", "binding_id"]:
		if typeof(record.get(field)) not in [TYPE_STRING, TYPE_STRING_NAME] or not AISInteractionTypes.is_valid_identifier(record[field]):
			return false
	for field: String in ["elapsed_seconds", "progress"]:
		if typeof(record.get(field)) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(record[field])) or record[field] < 0.0:
			return false
	return typeof(record.get("count")) == TYPE_INT and record.count >= 0 and typeof(record.get("stage_index")) == TYPE_INT and record.stage_index >= 0 and typeof(record.get("stage_states")) == TYPE_DICTIONARY and AISInteractionTypes.is_safe_payload_value(record.stage_states)

static func _find_binding(target: AISInteractableComponent, binding_id: StringName) -> AISActionBinding:
	if target == null:
		return null
	for binding: AISActionBinding in target.get_registered_bindings():
		if binding.binding_id == binding_id:
			return binding
	return null

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
