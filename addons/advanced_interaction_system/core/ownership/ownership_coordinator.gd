class_name AISOwnershipCoordinator
extends Node

signal token_acquired(token: AISOwnershipToken)
signal token_released(token_id: StringName)

var session_manager: AISInteractionSessionManager
var custom_policy: AISCustomOwnershipPolicy
var _tokens: Dictionary = {}
var _tokens_by_session: Dictionary = {}
var _reservations: Dictionary = {}
var _reservation_order: Array[StringName] = []
var _sequence := 0
var _reservation_sequence := 0
var _busy := false

func _ready() -> void:
	if session_manager != null and not session_manager.session_finished.is_connected(_on_session_finished):
		session_manager.session_finished.connect(_on_session_finished)

func _exit_tree() -> void:
	if session_manager != null and session_manager.session_finished.is_connected(_on_session_finished):
		session_manager.session_finished.disconnect(_on_session_finished)
	for session_id: StringName in _tokens_by_session.keys().duplicate(): release_session(session_id)

func acquire(context: AISInteractionContext, session_id: StringName, policy: int, capacity: int = 1, custom_policy: AISCustomOwnershipPolicy = null, units: int = 1, priority: float = 0.0) -> AISInteractionResult:
	var request := _request_from_context(context, session_id, policy, capacity, custom_policy, units)
	if request == null: return _error(&"INVALID_ARGUMENT", "Ownership request is invalid.")
	request.priority = priority
	var requests: Array[AISOwnershipRequest] = [request]
	return acquire_many(requests)

func reserve(context: AISInteractionContext, session_id: StringName, policy: int, timeout_seconds: float, priority: float = 0.0, allow_priority_interrupt: bool = false, capacity: int = 1, custom_policy_override: AISCustomOwnershipPolicy = null) -> AISInteractionResult:
	if not is_finite(timeout_seconds) or timeout_seconds <= 0.0 or not is_finite(priority):
		return _error(&"INVALID_ARGUMENT", "Reservation timeout and priority must be finite, with a positive timeout.")
	var request := _request_from_context(context, session_id, policy, capacity, custom_policy_override if custom_policy_override != null else custom_policy)
	if request == null: return _error(&"INVALID_ARGUMENT", "Reservation request is invalid.")
	request.priority = priority
	if allow_priority_interrupt and _interrupt_lower_priority(request):
		if _can_acquire(request, []):
			var immediate: Array[AISOwnershipRequest] = [request]
			return acquire_many(immediate)
	if _can_acquire(request, []):
		var immediate: Array[AISOwnershipRequest] = [request]
		return acquire_many(immediate)
	_reservation_sequence += 1
	var reservation := AISOwnershipReservation.new()
	reservation.reservation_id = StringName("reservation_%d_%d" % [get_instance_id(), _reservation_sequence])
	reservation.request = request
	reservation.deadline = float(Time.get_ticks_usec()) / 1000000.0 + timeout_seconds
	reservation.priority = priority
	reservation.sequence = _reservation_sequence
	reservation.allow_priority_interrupt = allow_priority_interrupt
	_reservations[reservation.reservation_id] = reservation
	_reservation_order.append(reservation.reservation_id)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"RESERVATION_PENDING", "Ownership reservation queued.", {"reservation_id": reservation.reservation_id}, &"", session_id)

func get_reservation(reservation_id: StringName) -> AISOwnershipReservation:
	return _reservations.get(reservation_id) as AISOwnershipReservation

func get_debug_snapshot() -> Dictionary:
	var tokens: Array[Dictionary] = []
	for token: AISOwnershipToken in _tokens.values():
		if token == null or token.released or token.request == null:
			continue
		tokens.append({
			"token_id": token.token_id,
			"owner_session_id": token.request.owner_session_id,
			"scope_key": token.request.scope_key(),
			"policy": token.request.policy,
			"priority": token.request.priority,
		})
	var reservations: Array[Dictionary] = []
	for reservation_id: StringName in _reservation_order:
		var reservation := get_reservation(reservation_id)
		if reservation == null or reservation.request == null:
			continue
		reservations.append({
			"reservation_id": reservation.reservation_id,
			"owner_session_id": reservation.request.owner_session_id,
			"scope_key": reservation.request.scope_key(),
			"priority": reservation.priority,
			"deadline": reservation.deadline,
			"expired": reservation.expired,
		})
	return {"tokens": tokens, "reservations": reservations}

func tick(realtime_now: float) -> void:
	if not is_finite(realtime_now): return
	for reservation_id: StringName in _reservation_order.duplicate():
		var reservation := get_reservation(reservation_id)
		if reservation == null: continue
		if session_manager != null and not _session_is_live(reservation.request.owner_session_id):
			_remove_reservation(reservation_id)
		elif not reservation.promoted and realtime_now >= reservation.deadline:
			reservation.expired = true
			_remove_reservation(reservation_id)
	_promote_waiters(realtime_now)

func acquire_many(requests: Array[AISOwnershipRequest]) -> AISInteractionResult:
	if _busy: return _error(&"BUSY", "Ownership coordinator rejects reentrant acquisition.")
	if requests.is_empty(): return _error(&"INVALID_ARGUMENT", "At least one ownership request is required.")
	for request: AISOwnershipRequest in requests:
		if request == null or not request.is_valid() or (session_manager != null and not _session_is_live(request.owner_session_id)):
			return _error(&"INVALID_ARGUMENT", "Ownership request is malformed or its session is missing.")
		if not _can_acquire(request, requests): return _error(&"BUSY", "Ownership scope conflicts with an existing or requested reservation.")
	_busy = true
	var created: Array[AISOwnershipToken] = []
	for request: AISOwnershipRequest in requests:
		_sequence += 1
		var token := AISOwnershipToken.new()
		token.token_id = StringName("owner_%d_%d" % [get_instance_id(), _sequence])
		token.request = request
		_tokens[token.token_id] = token
		var owned: Array[StringName] = []
		if _tokens_by_session.has(request.owner_session_id):
			for existing_id: StringName in _tokens_by_session[request.owner_session_id]: owned.append(existing_id)
		owned.append(token.token_id)
		_tokens_by_session[request.owner_session_id] = owned
		created.append(token)
	for token: AISOwnershipToken in created: token_acquired.emit(token)
	_busy = false
	var token_ids: Array[StringName] = []
	for token: AISOwnershipToken in created: token_ids.append(token.token_id)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "Ownership acquired atomically.", {"token_ids": token_ids}, &"", requests[0].owner_session_id)

func is_available(context: AISInteractionContext) -> bool:
	var request := _request_from_context(context, &"ownership_query", AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT)
	return request != null and _can_acquire(request, [])

func release(token_id: StringName) -> AISInteractionResult:
	if not _tokens.has(token_id): return _error(&"NOT_FOUND", "Ownership token does not exist.")
	var token: AISOwnershipToken = _tokens[token_id]
	token.released = true
	token.generation += 1
	_tokens.erase(token_id)
	if _tokens_by_session.has(token.request.owner_session_id):
		_tokens_by_session[token.request.owner_session_id].erase(token_id)
		if _tokens_by_session[token.request.owner_session_id].is_empty(): _tokens_by_session.erase(token.request.owner_session_id)
	token_released.emit(token_id)
	_promote_waiters(float(Time.get_ticks_usec()) / 1000000.0)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Ownership token released.")

func release_session(session_id: StringName) -> void:
	if not _tokens_by_session.has(session_id): return
	for token_id: StringName in _tokens_by_session[session_id].duplicate(): release(token_id)

func _can_acquire(request: AISOwnershipRequest, batch: Array[AISOwnershipRequest]) -> bool:
	for token: AISOwnershipToken in _tokens.values():
		if token.released or token.request.target_instance_id != request.target_instance_id: continue
		if not _policies_allow(token.request, request): return false
	for other: AISOwnershipRequest in batch:
		if other == request or other.owner_session_id == request.owner_session_id or other.target_instance_id != request.target_instance_id: continue
		if not _policies_allow(other, request): return false
	return true

func _policies_allow(existing: AISOwnershipRequest, requested: AISOwnershipRequest) -> bool:
	if existing.policy == AISInteractionTypes.ConcurrencyPolicy.CUSTOM and existing.custom_policy != null:
		return existing.custom_policy.allows(existing, requested)
	if requested.policy == AISInteractionTypes.ConcurrencyPolicy.CUSTOM and requested.custom_policy != null:
		return requested.custom_policy.allows(existing, requested)
	if existing.policy == AISInteractionTypes.ConcurrencyPolicy.SHARED and requested.policy == AISInteractionTypes.ConcurrencyPolicy.SHARED: return true
	if existing.policy == AISInteractionTypes.ConcurrencyPolicy.LIMITED_CAPACITY and requested.policy == AISInteractionTypes.ConcurrencyPolicy.LIMITED_CAPACITY and existing.scope_key() == requested.scope_key():
		return existing.capacity == requested.capacity and _capacity_used(existing.scope_key()) + requested.units <= requested.capacity
	if existing.policy == AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT or requested.policy == AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT: return false
	if existing.policy == AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_POINT or requested.policy == AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_POINT:
		return existing.point_id != &"" and requested.point_id != &"" and existing.point_id != requested.point_id
	if existing.policy == AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_ACTION or requested.policy == AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_ACTION: return existing.binding_id != requested.binding_id
	if existing.policy == AISInteractionTypes.ConcurrencyPolicy.LIMITED_CAPACITY or requested.policy == AISInteractionTypes.ConcurrencyPolicy.LIMITED_CAPACITY:
		return existing.scope_key() != requested.scope_key()
	return false

func _capacity_used(scope: String) -> int:
	var used := 0
	for token: AISOwnershipToken in _tokens.values():
		if token.request.scope_key() == scope: used += token.request.units
	return used

static func _scopes_overlap(a: AISOwnershipRequest, b: AISOwnershipRequest) -> bool:
	if a.target_instance_id != b.target_instance_id: return false
	if a.point_id != &"" and b.point_id != &"" and a.point_id != b.point_id: return false
	if a.binding_id != &"" and b.binding_id != &"" and a.binding_id != b.binding_id: return false
	return true

static func _request_from_context(context: AISInteractionContext, session_id: StringName, policy: int, capacity: int = 1, custom_policy: AISCustomOwnershipPolicy = null, units: int = 1) -> AISOwnershipRequest:
	if context == null or not context.is_valid() or not (context.target is AISInteractableComponent): return null
	var request := AISOwnershipRequest.new()
	request.target_instance_id = context.target.get_instance_id()
	request.point_id = context.point.point_id if context.point is AISInteractionPoint3D else &""
	request.binding_id = context.binding.binding_id
	request.owner_session_id = session_id
	request.policy = policy
	request.capacity = capacity
	request.units = units
	request.custom_policy = custom_policy
	return request if request.is_valid() else null

func _on_session_finished(session: AISInteractionSession, _result: AISInteractionResult) -> void:
	for reservation_id: StringName in _reservations.keys().duplicate():
		var reservation := get_reservation(reservation_id)
		if reservation != null and reservation.request.owner_session_id == session.session_id:
			_remove_reservation(reservation_id, true)
	release_session(session.session_id)

func _session_is_live(session_id: StringName) -> bool:
	var session := session_manager.get_session(session_id) if session_manager != null else null
	return session != null and not AISInteractionSession._is_terminal(session.state)

func _interrupt_lower_priority(request: AISOwnershipRequest) -> bool:
	var interrupted := false
	for token: AISOwnershipToken in _tokens.values().duplicate():
		if token.request.target_instance_id != request.target_instance_id or _policies_allow(token.request, request): continue
		if token.request.priority >= request.priority: continue
		if session_manager != null and session_manager.get_session(token.request.owner_session_id) != null:
			var result := session_manager.cancel_session(token.request.owner_session_id, &"priority_preempted")
			interrupted = interrupted or result.code == &"CANCELLED"
	return interrupted

func _promote_waiters(now: float) -> void:
	var waiting: Array[AISOwnershipReservation] = []
	for reservation_id: StringName in _reservation_order:
		var reservation := get_reservation(reservation_id)
		if reservation != null and not reservation.promoted and not reservation.expired:
			waiting.append(reservation)
	waiting.sort_custom(func(a: AISOwnershipReservation, b: AISOwnershipReservation) -> bool:
			if a.priority == b.priority: return a.sequence < b.sequence
			return a.priority > b.priority
	)
	for reservation: AISOwnershipReservation in waiting:
		if now >= reservation.deadline:
			reservation.expired = true
			_remove_reservation(reservation.reservation_id)
			continue
		if session_manager != null and not _session_is_live(reservation.request.owner_session_id):
			_remove_reservation(reservation.reservation_id, true)
			continue
		if not _can_acquire(reservation.request, []): continue
		var one: Array[AISOwnershipRequest] = [reservation.request]
		var acquired := acquire_many(one)
		if acquired.code == &"OK":
			reservation.promoted = true
			reservation.token_id = acquired.data.token_ids[0]
			_remove_reservation(reservation.reservation_id)

func _remove_reservation(reservation_id: StringName, erase_record: bool = false) -> void:
	_reservation_order.erase(reservation_id)
	if erase_record:
		_reservations.erase(reservation_id)

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
