class_name AISInstantActionExecutor
extends Node

var authority: AISInteractionAuthority
var costs: Array[AISInteractionCost] = []
var _completed_requests: Dictionary = {}
var _in_flight: Dictionary = {}
var _executing := false

func execute(context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONTEXT", "Instant execution requires a valid context.")
	if _completed_requests.has(context.request_id):
		return AISInteractionResult.from_dictionary(_completed_requests[context.request_id])
	if _executing or _in_flight.has(context.request_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"BUSY", "Executor rejects reentrant requests.")
	_executing = true
	_in_flight[context.request_id] = true
	var outcome := _execute_once(context)
	_in_flight.erase(context.request_id)
	_completed_requests[context.request_id] = outcome.to_dictionary()
	_executing = false
	return outcome

func _execute_once(context: AISInteractionContext) -> AISInteractionResult:
	if context.binding.definition.mode != AISInteractionTypes.InteractionMode.INSTANT:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNSUPPORTED", "This executor accepts instant actions only.")
	if not context.is_valid():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Context became stale before execution.")
	var target := context.target as AISInteractableComponent
	if not target.enabled or not target.is_binding_available(context.binding.binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "Binding is disabled, exhausted or on cooldown.")
	if authority != null:
		var authorization := authority.validate_request(context)
		if authorization == null or not authorization.is_valid() or authorization.code != &"OK":
			return authorization if authorization != null and authorization.is_valid() else _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAUTHORIZED", "Authority returned an invalid result.")
	for resource: Resource in context.binding.definition.conditions:
		if not (resource is AISInteractionCondition):
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Definition contains a non-condition resource.")
		var condition_result := AISConditionEvaluation.new(context, false).evaluate(resource as AISInteractionCondition)
		if not condition_result.passed:
			return _result(AISInteractionTypes.ResultStatus.REJECTED, condition_result.reason_code if condition_result.reason_code != &"" else &"CONDITION_FAILED", condition_result.message)
	var reservations: Array[Dictionary] = []
	for cost: AISInteractionCost in costs:
		if cost == null:
			_release_reservations(context, reservations)
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Cost list contains an empty entry.")
		var reserved := cost.reserve(context)
		if reserved == null or not reserved.is_valid() or reserved.code != &"OK":
			_release_reservations(context, reservations)
			return reserved if reserved != null and reserved.is_valid() else _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_RESULT", "Cost reservation returned an invalid result.")
		reservations.append({"cost": cost, "reservation": reserved})
	var effects := AISInteractionEffectTransaction.execute(context.binding.definition.effects, context)
	if effects.code != &"OK":
		_release_reservations(context, reservations)
		return effects
	for entry: Dictionary in reservations:
		var cost_commit: AISInteractionResult = entry.cost.commit(context, entry.reservation)
		if cost_commit == null or not cost_commit.is_valid() or cost_commit.code != &"OK":
			return _result(AISInteractionTypes.ResultStatus.FAILED, &"PARTIAL_COMMIT", "Effects committed but a reserved cost could not be committed.")
	var use_result := target.commit_binding_use(context.binding.binding_id)
	if use_result.code != &"OK":
		return _result(AISInteractionTypes.ResultStatus.FAILED, &"PARTIAL_COMMIT", "Effects committed but binding runtime state could not be updated.")
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Instant action committed.")

func _release_reservations(context: AISInteractionContext, reservations: Array[Dictionary]) -> void:
	var reverse := reservations.duplicate()
	reverse.reverse()
	for entry: Dictionary in reverse:
		entry.cost.release(context, entry.reservation)

static func _result(status: int, code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(status, code, message)
