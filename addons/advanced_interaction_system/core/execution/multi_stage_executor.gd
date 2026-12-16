class_name AISMultiStageExecutor
extends Node

@export var session_manager: AISInteractionSessionManager
var authority: AISInteractionAuthority

func begin(context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid() or session_manager == null:
		return _error(&"INVALID_CONTEXT", "Multi-stage action needs a valid context and session manager.")
	var stages := _stages(context.binding.definition)
	if stages.is_empty():
		return _error(&"INVALID_CONFIGURATION", "Definition must contain at least one valid stage.")
	var validation := _validate_context(context)
	if validation.code != &"OK":
		return validation
	var ids: Dictionary = {}
	for stage: AISInteractionStage in stages:
		var stage_validation := stage.validate_configuration()
		if stage_validation.code != &"OK":
			return stage_validation
		if ids.has(stage.stage_id):
			return _error(&"DUPLICATE_ID", "Stage IDs must be unique within a definition.")
		ids[stage.stage_id] = true
	var started := session_manager.start_session(context, context.binding.definition.timeout_seconds, context.binding.definition.clock_policy)
	if started.code != &"OK":
		return started
	var session := session_manager.get_session(started.session_id)
	session.stage_states[0] = {}
	var stage_result := _validate_stage(session, stages[0])
	if stage_result.code != &"OK":
		session_manager.fail_session(session.session_id, stage_result.code, stage_result.message)
		return stage_result
	return started

func set_stage_value(session_id: StringName, key: StringName, value: Variant) -> AISInteractionResult:
	var session := session_manager.get_session(session_id) if session_manager != null else null
	if session == null or session.state != AISInteractionSession.State.ACTIVE or not AISInteractionTypes.is_valid_identifier(key) or not AISInteractionTypes.is_safe_payload_value(value):
		return _error(&"INVALID_ARGUMENT", "Stage state requires an active session, valid key and safe value.")
	if not session.stage_states.has(session.stage_index):
		session.stage_states[session.stage_index] = {}
	var state: Dictionary = session.stage_states[session.stage_index]
	state[key] = value
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Stage-local state updated.")

func get_stage_state(session_id: StringName) -> Dictionary:
	var session := session_manager.get_session(session_id) if session_manager != null else null
	if session == null or not session.stage_states.has(session.stage_index):
		return {}
	return session.stage_states[session.stage_index].duplicate(true)

func advance(session_id: StringName) -> AISInteractionResult:
	var session := session_manager.get_session(session_id) if session_manager != null else null
	if session == null or session.state != AISInteractionSession.State.ACTIVE:
		return _error(&"INVALID_STATE", "Only an active multi-stage session can advance.")
	var stages := _stages(session.context.binding.definition)
	if session.stage_index >= stages.size():
		return _error(&"INVALID_STATE", "Session stage index is invalid.")
	var stage: AISInteractionStage = stages[session.stage_index]
	var validation := _validate_stage(session, stage)
	if validation.code != &"OK":
		return _fail_stage(session, validation)
	session.set_commit_in_progress(true)
	var effects := AISInteractionEffectTransaction.execute(stage.effects, session.context)
	session.set_commit_in_progress(false)
	if effects.code != &"OK":
		return _fail_stage(session, effects)
	session.stage_commit_count += 1
	session.stage_index += 1
	if session.stage_index >= stages.size():
		var fresh := _validate_context(session.context)
		if fresh.code != &"OK":
			return _fail_stage(session, fresh)
		var use_result := (session.context.target as AISInteractableComponent).commit_binding_use(session.context.binding.binding_id)
		if use_result.code != &"OK":
			return _fail_stage(session, _error(&"PARTIAL_COMMIT", "Stages committed but binding state update failed."))
		session_manager.begin_completion(session_id)
		return session_manager.complete_session(session_id)
	session.stage_states[session.stage_index] = {}
	var next_validation := _validate_stage(session, stages[session.stage_index])
	if next_validation.code != &"OK":
		return _fail_stage(session, next_validation)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.RUNNING, &"OK", "Advanced to next stage.", {"stage_index": session.stage_index}, &"", session_id)

func cancel(session_id: StringName, reason: StringName = &"requested") -> AISInteractionResult:
	return session_manager.cancel_session(session_id, reason) if session_manager != null else _error(&"UNAVAILABLE", "Session manager is unavailable.")

func _validate_context(context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid():
		return _error(&"STALE_REFERENCE", "Multi-stage context is stale.")
	var target := context.target as AISInteractableComponent
	if not target.enabled or not target.is_binding_available(context.binding.binding_id):
		return _error(&"UNAVAILABLE", "Binding is not available.")
	if authority != null:
		var result := authority.validate_request(context)
		if result == null or not result.is_valid() or result.code != &"OK":
			return result if result != null and result.is_valid() else _error(&"UNAUTHORIZED", "Authority returned an invalid result.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

func _validate_stage(session: AISInteractionSession, stage: AISInteractionStage) -> AISInteractionResult:
	var context_result := _validate_context(session.context)
	if context_result.code != &"OK":
		return context_result
	for condition: AISInteractionCondition in stage.conditions:
		var result := AISConditionEvaluation.new(session.context, false).evaluate(condition)
		if not result.passed:
			var failure_code := result.reason_code if result.reason_code != &"" else &"CONDITION_FAILED"
			return _error(failure_code, result.message)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

func _fail_stage(session: AISInteractionSession, failure: AISInteractionResult) -> AISInteractionResult:
	var code := &"PARTIAL_COMMIT" if session.stage_commit_count > 0 else failure.code
	return session_manager.fail_session(session.session_id, code, failure.message)

func _stages(definition: AISInteractionDefinition) -> Array[AISInteractionStage]:
	var output: Array[AISInteractionStage] = []
	for entry: Resource in definition.stages:
		if not (entry is AISInteractionStage):
			return []
		output.append(entry as AISInteractionStage)
	return output

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
