class_name AISInteractionSession
extends RefCounted

signal state_changed(session: AISInteractionSession, previous_state: int, state: int)
signal finished(session: AISInteractionSession, result: AISInteractionResult)

enum State { REQUESTED, VALIDATING, PREPARING, ACTIVE, SUSPENDED, COMPLETING, COMPLETED, FAILED, CANCELLED }

var session_id: StringName = &""
var context: AISInteractionContext
var state: State = State.REQUESTED
var timeout_seconds: float = 30.0
var clock_policy: int = AISInteractionTypes.ClockPolicy.GAME_SCALED
var elapsed_seconds: float = 0.0
var progress: float = 0.0
var count: int = 0
var input_pressed: bool = false
var latest_input: Variant = null
var pending_operations: Dictionary = {}
var last_realtime: float = -1.0
var stage_index: int = 0
var stage_commit_count: int = 0
var stage_states: Dictionary = {}
var commit_in_progress: bool = false
var generation: int = 0
var _cleanup_callbacks: Array[Callable] = []
var _terminal_result: AISInteractionResult

func transition(next_state: State) -> AISInteractionResult:
	if _is_terminal(state) or not _can_transition(state, next_state):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "Session transition is not allowed.", {}, &"", session_id)
	var previous := state
	state = next_state
	generation += 1
	if previous == State.SUSPENDED and next_state == State.ACTIVE:
		last_realtime = -1.0
	if not _is_terminal(next_state):
		state_changed.emit(self, previous, state)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Session state changed.", {}, &"", session_id)

func add_cleanup(callback: Callable) -> AISInteractionResult:
	if _is_terminal(state) or not callback.is_valid() or callback.get_argument_count() != 0:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Cleanup callback must be live, zero-argument and added before termination.", {}, &"", session_id)
	_cleanup_callbacks.append(callback)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Cleanup callback registered.", {}, &"", session_id)

func finish(status: int, code: StringName, message: String) -> AISInteractionResult:
	if _is_terminal(state) or status not in [AISInteractionTypes.ResultStatus.COMPLETED, AISInteractionTypes.ResultStatus.FAILED, AISInteractionTypes.ResultStatus.CANCELLED]:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "Session is already terminal or requested status is not terminal.", {}, &"", session_id)
	var next_state := State.COMPLETED if status == AISInteractionTypes.ResultStatus.COMPLETED else (State.CANCELLED if status == AISInteractionTypes.ResultStatus.CANCELLED else State.FAILED)
	if not _can_transition(state, next_state):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "Session cannot terminate from its current state.", {}, &"", session_id)
	var cleanup_errors: Array[StringName] = []
	var callbacks := _cleanup_callbacks.duplicate()
	callbacks.reverse()
	_cleanup_callbacks.clear()
	for callback: Callable in callbacks:
		var outcome: Variant = callback.call()
		if outcome is AISInteractionResult and outcome.code != &"OK":
			cleanup_errors.append(outcome.code)
	if not cleanup_errors.is_empty() and status == AISInteractionTypes.ResultStatus.COMPLETED:
		status = AISInteractionTypes.ResultStatus.FAILED
		next_state = State.FAILED
		code = &"INTERNAL_ERROR"
		message = "Session cleanup failed before completion notification."
	var previous := state
	state = next_state
	generation += 1
	_terminal_result = AISInteractionResult.make(status, code, message, {"cleanup_errors": cleanup_errors}, &"", session_id)
	state_changed.emit(self, previous, state)
	finished.emit(self, _terminal_result)
	return _terminal_result

func get_terminal_result() -> AISInteractionResult:
	return _terminal_result

func set_commit_in_progress(value: bool) -> AISInteractionResult:
	if _is_terminal(state) or (value and state != State.ACTIVE and state != State.COMPLETING):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "Commit guard cannot change in this session state.", {}, &"", session_id)
	commit_in_progress = value
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Commit guard updated.", {}, &"", session_id)

static func _can_transition(from: State, to: State) -> bool:
	match from:
		State.REQUESTED: return to in [State.VALIDATING, State.FAILED, State.CANCELLED]
		State.VALIDATING: return to in [State.PREPARING, State.FAILED, State.CANCELLED]
		State.PREPARING: return to in [State.ACTIVE, State.FAILED, State.CANCELLED]
		State.ACTIVE: return to in [State.SUSPENDED, State.COMPLETING, State.FAILED, State.CANCELLED]
		State.SUSPENDED: return to in [State.ACTIVE, State.FAILED, State.CANCELLED]
		State.COMPLETING: return to in [State.COMPLETED, State.FAILED, State.CANCELLED]
	return false

static func _is_terminal(value: State) -> bool:
	return value in [State.COMPLETED, State.FAILED, State.CANCELLED]
