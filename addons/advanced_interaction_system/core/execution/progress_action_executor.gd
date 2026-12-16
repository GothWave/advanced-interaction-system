class_name AISProgressActionExecutor
extends Node

@export var session_manager: AISInteractionSessionManager
var authority: AISInteractionAuthority

func begin(context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid() or session_manager == null:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONTEXT", "Progress action requires a valid context and session manager.")
	var definition := context.binding.definition
	if definition.mode not in [AISInteractionTypes.InteractionMode.HOLD, AISInteractionTypes.InteractionMode.REPEATED]:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNSUPPORTED", "Progress executor accepts hold and repeated actions only.")
	var validation := _validate_context(context)
	if validation.code != &"OK":
		return validation
	var started := session_manager.start_session(context, definition.timeout_seconds, definition.clock_policy)
	if started.code != &"OK":
		return started
	var session := session_manager.get_session(started.session_id)
	if definition.mode == AISInteractionTypes.InteractionMode.HOLD:
		session.progress = (context.target as AISInteractableComponent).get_retained_progress(context.binding.binding_id)
	return started

func update_input(session_id: StringName, pressed: bool, delta: float) -> AISInteractionResult:
	if not is_finite(delta) or delta < 0.0:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Input delta must be finite and non-negative.")
	var session := session_manager.get_session(session_id) if session_manager != null else null
	if session == null or session.state != AISInteractionSession.State.ACTIVE:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "Only an active progress session accepts input.")
	var definition := session.context.binding.definition
	if definition.mode == AISInteractionTypes.InteractionMode.REPEATED:
		if pressed and not session.input_pressed:
			session.count += 1
			session.input_pressed = true
			if session.count >= definition.repeat_count:
				return _complete(session)
		elif not pressed:
			session.input_pressed = false
		return _running(session)
	if not pressed:
		if session.input_pressed:
			if not AISInteractionSessionManager._cancellation_is_allowed(session, "Session cancelled: input_released"):
				return session_manager.cancel_session(session_id, &"input_released")
			_apply_progress_policy(session)
			return session_manager.cancel_session(session_id, &"input_released")
		return _running(session)
	session.input_pressed = true
	session.progress = minf(definition.duration_seconds, session.progress + delta)
	if session.progress >= definition.duration_seconds:
		return _complete(session)
	return _running(session)

func release_session(session_id: StringName) -> AISInteractionResult:
	var session := session_manager.get_session(session_id) if session_manager != null else null
	if session == null:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Progress session does not exist.")
	if session.context.binding.definition.mode == AISInteractionTypes.InteractionMode.HOLD:
		if not AISInteractionSessionManager._cancellation_is_allowed(session, "Session cancelled: released"):
			return session_manager.cancel_session(session_id, &"released")
		_apply_progress_policy(session)
	return session_manager.cancel_session(session_id, &"released")

func _complete(session: AISInteractionSession) -> AISInteractionResult:
	var context := session.context
	var valid := _validate_context(context)
	if valid.code != &"OK":
		return session_manager.fail_session(session.session_id, valid.code, valid.message)
	var transition := session_manager.begin_completion(session.session_id)
	if transition.code != &"OK":
		return transition
	session.set_commit_in_progress(true)
	var effects := AISInteractionEffectTransaction.execute(context.binding.definition.effects, context)
	if effects.code != &"OK":
		return session_manager.fail_session(session.session_id, effects.code, effects.message)
	var use_result := (context.target as AISInteractableComponent).commit_binding_use(context.binding.binding_id)
	if use_result.code != &"OK":
		return session_manager.fail_session(session.session_id, &"PARTIAL_COMMIT", "Effects committed but binding state update failed.")
	(context.target as AISInteractableComponent).set_retained_progress(context.binding.binding_id, 0.0)
	return session_manager.complete_session(session.session_id)

func _validate_context(context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Progress action context is stale.")
	var target := context.target as AISInteractableComponent
	if not target.enabled or not target.is_binding_available(context.binding.binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "Binding is not currently available.")
	if authority != null:
		var authorized := authority.validate_request(context)
		if authorized == null or not authorized.is_valid() or authorized.code != &"OK":
			return authorized if authorized != null and authorized.is_valid() else _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAUTHORIZED", "Authority returned an invalid result.")
	for resource: Resource in context.binding.definition.conditions:
		if not (resource is AISInteractionCondition):
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Definition contains a non-condition resource.")
		var condition := AISConditionEvaluation.new(context, false).evaluate(resource as AISInteractionCondition)
		if not condition.passed:
			return _result(AISInteractionTypes.ResultStatus.REJECTED, condition.reason_code, condition.message)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Progress action context is valid.")

func _apply_progress_policy(session: AISInteractionSession) -> void:
	var definition := session.context.binding.definition
	var target := session.context.target as AISInteractableComponent
	var retained := 0.0
	match definition.progress_policy:
		AISInteractionDefinition.ProgressPolicy.RESET: retained = 0.0
		AISInteractionDefinition.ProgressPolicy.RETAIN: retained = session.progress / definition.duration_seconds
		AISInteractionDefinition.ProgressPolicy.DECAY: retained = session.progress / definition.duration_seconds
	target.set_retained_progress(session.context.binding.binding_id, retained)

func _running(session: AISInteractionSession) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.RUNNING, &"OK", "Progress action is active.", {"progress": session.progress, "count": session.count}, &"", session.session_id)

static func _result(status: int, code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(status, code, message)
