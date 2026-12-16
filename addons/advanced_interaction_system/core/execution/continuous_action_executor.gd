class_name AISContinuousActionExecutor
extends Node

signal input_updated(session_id: StringName, value: Variant)

@export var session_manager: AISInteractionSessionManager
var authority: AISInteractionAuthority

func begin(context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid() or session_manager == null:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONTEXT", "Continuous action requires a valid context and session manager.")
	if context.binding.definition.mode != AISInteractionTypes.InteractionMode.CONTINUOUS:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNSUPPORTED", "Continuous executor accepts continuous mode only.")
	var validation := _validate_context(context)
	if validation.code != &"OK":
		return validation
	return session_manager.start_session(context, context.binding.definition.timeout_seconds, context.binding.definition.clock_policy)

func update_input(session_id: StringName, value: Variant) -> AISInteractionResult:
	var session := session_manager.get_session(session_id) if session_manager != null else null
	if session == null or session.state != AISInteractionSession.State.ACTIVE:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "Only an active continuous session accepts input.")
	var validation := _validate_context(session.context)
	if validation.code != &"OK":
		return session_manager.fail_session(session_id, validation.code, validation.message)
	if not _input_is_in_bounds(session.context.binding.definition, value):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Continuous input must match its declared type and bounds.")
	session.latest_input = value
	input_updated.emit(session_id, value)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.RUNNING, &"OK", "Continuous input updated.", {"value": value}, &"", session_id)

func complete(session_id: StringName) -> AISInteractionResult:
	var session := session_manager.get_session(session_id) if session_manager != null else null
	if session == null or session.state != AISInteractionSession.State.ACTIVE:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "Continuous session is not active.")
	var validation := _validate_context(session.context)
	if validation.code != &"OK":
		return session_manager.fail_session(session_id, validation.code, validation.message)
	var transition := session_manager.begin_completion(session_id)
	if transition.code != &"OK":
		return transition
	session.set_commit_in_progress(true)
	var effects := AISInteractionEffectTransaction.execute(session.context.binding.definition.effects, session.context)
	if effects.code != &"OK":
		return session_manager.fail_session(session_id, effects.code, effects.message)
	var use_result := (session.context.target as AISInteractableComponent).commit_binding_use(session.context.binding.binding_id)
	if use_result.code != &"OK":
		return session_manager.fail_session(session_id, &"PARTIAL_COMMIT", "Effects committed but binding state update failed.")
	return session_manager.complete_session(session_id)

func cancel(session_id: StringName, reason: StringName = &"requested") -> AISInteractionResult:
	return session_manager.cancel_session(session_id, reason) if session_manager != null else _result(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Session manager is unavailable.")

func _validate_context(context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Continuous action context is stale.")
	var target := context.target as AISInteractableComponent
	if not target.enabled or not target.is_binding_available(context.binding.binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "Binding is not currently available.")
	if authority != null:
		var result := authority.validate_request(context)
		if result == null or not result.is_valid() or result.code != &"OK":
			return result if result != null and result.is_valid() else _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAUTHORIZED", "Authority returned an invalid result.")
	for resource: Resource in context.binding.definition.conditions:
		if not (resource is AISInteractionCondition):
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Definition contains a non-condition resource.")
		var condition := AISConditionEvaluation.new(context, false).evaluate(resource as AISInteractionCondition)
		if not condition.passed:
			return _result(AISInteractionTypes.ResultStatus.REJECTED, condition.reason_code, condition.message)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Continuous context is valid.")

static func _input_is_in_bounds(definition: AISInteractionDefinition, value: Variant) -> bool:
	if typeof(value) != typeof(definition.continuous_minimum) or not AISInteractionTypes.is_safe_payload_value(value):
		return false
	var minimum := definition.continuous_minimum
	var maximum := definition.continuous_maximum
	match typeof(value):
		TYPE_INT, TYPE_FLOAT:
			return is_finite(float(value)) and value >= minimum and value <= maximum
		TYPE_VECTOR2:
			return value.is_finite() and value.x >= minimum.x and value.x <= maximum.x and value.y >= minimum.y and value.y <= maximum.y
		TYPE_VECTOR3:
			return value.is_finite() and value.x >= minimum.x and value.x <= maximum.x and value.y >= minimum.y and value.y <= maximum.y and value.z >= minimum.z and value.z <= maximum.z
		TYPE_VECTOR4:
			return value.is_finite() and value.x >= minimum.x and value.x <= maximum.x and value.y >= minimum.y and value.y <= maximum.y and value.z >= minimum.z and value.z <= maximum.z and value.w >= minimum.w and value.w <= maximum.w
	return false

static func _result(status: int, code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(status, code, message)
