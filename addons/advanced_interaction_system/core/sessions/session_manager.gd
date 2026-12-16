class_name AISInteractionSessionManager
extends Node

signal session_started(session: AISInteractionSession)
signal session_finished(session: AISInteractionSession, result: AISInteractionResult)

var _sessions: Dictionary = {}
var _sequence := 0
var _dispatching := false
var channel_coordinator: AISInteractionChannelCoordinator
var ownership_coordinator: AISOwnershipCoordinator

func _ready() -> void:
	_refresh_processing()

func _process(delta: float) -> void:
	tick(delta, float(Time.get_ticks_usec()) / 1000000.0)

func start_session(context: AISInteractionContext, timeout_seconds: float = 30.0, clock_policy: int = AISInteractionTypes.ClockPolicy.GAME_SCALED) -> AISInteractionResult:
	if _dispatching:
		return _error(&"BUSY", "Session manager rejects reentrant starts.")
	if context == null or not context.is_valid():
		return _error(&"INVALID_CONTEXT", "Cannot start a session with an invalid context.")
	if not is_finite(timeout_seconds) or timeout_seconds <= 0.0 or clock_policy not in [AISInteractionTypes.ClockPolicy.GAME_SCALED, AISInteractionTypes.ClockPolicy.REALTIME]:
		return _error(&"INVALID_ARGUMENT", "Session timeout or clock policy is invalid.")
	_dispatching = true
	_sequence += 1
	var session := AISInteractionSession.new()
	session.session_id = StringName("session_%d_%d" % [get_instance_id(), _sequence])
	session.context = context
	session.timeout_seconds = timeout_seconds
	session.clock_policy = clock_policy
	session.finished.connect(_on_session_finished)
	_sessions[session.session_id] = session
	_refresh_processing()
	if channel_coordinator != null and not context.binding.definition.channels.is_empty():
		var channel_result := channel_coordinator.acquire_channels(session.session_id, context.binding.definition.channels)
		if channel_result.code != &"OK":
			_sessions.erase(session.session_id)
			_refresh_processing()
			_dispatching = false
			return channel_result
	if ownership_coordinator != null:
		var ownership_result := ownership_coordinator.acquire(context, session.session_id, context.binding.definition.concurrency_policy, context.binding.definition.capacity, ownership_coordinator.custom_policy, 1, context.binding.definition.ownership_priority)
		if ownership_result.code != &"OK":
			if channel_coordinator != null: channel_coordinator.release_session(session.session_id)
			_sessions.erase(session.session_id)
			_refresh_processing()
			_dispatching = false
			return ownership_result
	session.transition(AISInteractionSession.State.VALIDATING)
	session.transition(AISInteractionSession.State.PREPARING)
	session.transition(AISInteractionSession.State.ACTIVE)
	session_started.emit(session)
	_dispatching = false
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "Session started.", {}, &"", session.session_id)

func suspend_session(session_id: StringName) -> AISInteractionResult:
	return _transition_session(session_id, AISInteractionSession.State.SUSPENDED)

func resume_session(session_id: StringName) -> AISInteractionResult:
	return _transition_session(session_id, AISInteractionSession.State.ACTIVE)

func begin_completion(session_id: StringName) -> AISInteractionResult:
	return _transition_session(session_id, AISInteractionSession.State.COMPLETING)

func complete_session(session_id: StringName) -> AISInteractionResult:
	return _finish_session(session_id, AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Session completed.")

func fail_session(session_id: StringName, code: StringName, message: String) -> AISInteractionResult:
	return _finish_session(session_id, AISInteractionTypes.ResultStatus.FAILED, code, message)

func cancel_session(session_id: StringName, reason: StringName = &"requested") -> AISInteractionResult:
	return _finish_session(session_id, AISInteractionTypes.ResultStatus.CANCELLED, &"CANCELLED", "Session cancelled: %s" % reason)

func get_session(session_id: StringName) -> AISInteractionSession:
	return _sessions.get(session_id) as AISInteractionSession


func get_all_sessions() -> Array[AISInteractionSession]:
	var output: Array[AISInteractionSession] = []
	for session: AISInteractionSession in _sessions.values():
		output.append(session)
	return output

func tick(game_delta: float, realtime_now: float) -> void:
	if not is_finite(game_delta) or game_delta < 0.0 or not is_finite(realtime_now):
		return
	for session_id: StringName in _sessions.keys().duplicate():
		var session := get_session(session_id)
		if session == null or AISInteractionSession._is_terminal(session.state):
			continue
		if session.context == null or not session.context.is_valid():
			_finish_session(session_id, AISInteractionTypes.ResultStatus.FAILED, &"PARTICIPANT_LOST", "Session participant was removed.")
			continue
		if session.state == AISInteractionSession.State.SUSPENDED:
			session.last_realtime = -1.0
			continue
		var delta := game_delta
		if session.clock_policy == AISInteractionTypes.ClockPolicy.REALTIME:
			if session.last_realtime < 0.0:
				session.last_realtime = realtime_now
				delta = 0.0
			else:
				delta = maxf(0.0, realtime_now - session.last_realtime)
				session.last_realtime = realtime_now
		session.elapsed_seconds += delta
		if session.elapsed_seconds >= session.timeout_seconds:
			_finish_session(session_id, AISInteractionTypes.ResultStatus.FAILED, &"TIMEOUT", "Session timed out.")

func _transition_session(session_id: StringName, next_state: AISInteractionSession.State) -> AISInteractionResult:
	if _dispatching:
		return _error(&"BUSY", "Session manager rejects reentrant transitions.")
	var session := get_session(session_id)
	if session == null:
		return _error(&"NOT_FOUND", "Session does not exist.")
	_dispatching = true
	var result := session.transition(next_state)
	_dispatching = false
	return result

func _finish_session(session_id: StringName, status: int, code: StringName, message: String) -> AISInteractionResult:
	if _dispatching:
		return _error(&"BUSY", "Session manager rejects reentrant termination.")
	var session := get_session(session_id)
	if session == null:
		return _error(&"NOT_FOUND", "Session does not exist.")
	if session.commit_in_progress and status == AISInteractionTypes.ResultStatus.CANCELLED:
		return _error(&"BUSY", "Cancellation is rejected while a commit is in progress.")
	if status == AISInteractionTypes.ResultStatus.CANCELLED and not _cancellation_is_allowed(session, message):
		return _error(&"UNAVAILABLE", "Cancellation cause is disabled by the action policy.")
	_dispatching = true
	var result := session.finish(status, code, message)
	_dispatching = false
	return result

static func _cancellation_is_allowed(session: AISInteractionSession, message: String) -> bool:
	var policy: int = session.context.binding.definition.cancellation_policy
	if message.contains("input_released") or message.contains("released"):
		return (policy & AISInteractionTypes.CancellationPolicy.INPUT_RELEASE) != 0
	if message.contains("range_exit"):
		return (policy & AISInteractionTypes.CancellationPolicy.RANGE_EXIT) != 0
	if message.contains("los_loss") or message.contains("los_lost"):
		return (policy & AISInteractionTypes.CancellationPolicy.LOS_LOSS) != 0
	if message.contains("disabled"):
		return (policy & AISInteractionTypes.CancellationPolicy.DISABLED) != 0
	return true

func _on_session_finished(session: AISInteractionSession, result: AISInteractionResult) -> void:
	session_finished.emit(session, result)
	_refresh_processing()

func _refresh_processing() -> void:
	var has_active_sessions := false
	for session: AISInteractionSession in _sessions.values():
		if session != null and not AISInteractionSession._is_terminal(session.state):
			has_active_sessions = true
			break
	set_process(has_active_sessions)

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
