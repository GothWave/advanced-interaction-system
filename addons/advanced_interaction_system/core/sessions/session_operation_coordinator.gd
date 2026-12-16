class_name AISSessionOperationCoordinator
extends Node

signal operation_completed(session_id: StringName, operation_id: StringName, result: AISInteractionResult)
signal operation_failed(session_id: StringName, operation_id: StringName, code: StringName, message: String)

var session_manager: AISInteractionSessionManager
var bridge: AISExternalOperationBridge:
	set(value):
		_disconnect_bridge()
		bridge = value
		_connect_bridge()

var _pending: Dictionary = {}
var _sequence := 0
var _generation := 0

func _ready() -> void:
	_connect_bridge()
	if session_manager != null and not session_manager.session_finished.is_connected(_on_session_finished):
		session_manager.session_finished.connect(_on_session_finished)

func _exit_tree() -> void:
	_cancel_all(&"coordinator_exit")
	_disconnect_bridge()
	if session_manager != null and session_manager.session_finished.is_connected(_on_session_finished):
		session_manager.session_finished.disconnect(_on_session_finished)

func request_operation(session_id: StringName, operation_kind: StringName, timeout_seconds: float, semantic_intent: StringName = &"", metadata: Dictionary = {}) -> AISInteractionResult:
	if bridge == null or session_manager == null:
		return _error(&"ADAPTER_UNAVAILABLE", "Bridge and session manager must be installed.")
	var session := session_manager.get_session(session_id)
	if session == null or session.state != AISInteractionSession.State.ACTIVE:
		return _error(&"INVALID_STATE", "External operations require an active session.")
	if not is_finite(timeout_seconds) or timeout_seconds <= 0.0:
		return _error(&"INVALID_ARGUMENT", "Operation timeout must be finite and positive.")
	_sequence += 1
	_generation += 1
	var operation_id := StringName("operation_%d_%d" % [get_instance_id(), _sequence])
	var request := AISExternalOperationRequest.new()
	request.operation_id = operation_id
	request.session_id = session_id
	request.generation = _generation
	request.operation_kind = operation_kind
	request.semantic_intent = semantic_intent
	request.timeout_seconds = timeout_seconds
	request.metadata = metadata.duplicate(true)
	if not request.is_valid():
		return _error(&"INVALID_ARGUMENT", "External operation request is malformed.")
	var now := float(Time.get_ticks_usec()) / 1000000.0
	_pending[operation_id] = {"session_id": session_id, "generation": request.generation, "deadline": now + timeout_seconds}
	session.pending_operations[operation_id] = request.generation
	var dispatch_result := bridge.request_operation(request)
	if dispatch_result == null or not dispatch_result.is_valid() or dispatch_result.code != &"OK":
		_remove_pending(operation_id)
		return dispatch_result if dispatch_result != null and dispatch_result.is_valid() else _error(&"ADAPTER_FAILED", "Bridge returned an invalid dispatch result.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "External operation dispatched.", {"operation_id": operation_id}, &"", session_id)

func tick(realtime_now: float) -> void:
	if not is_finite(realtime_now):
		return
	for operation_id: StringName in _pending.keys().duplicate():
		var entry: Dictionary = _pending[operation_id]
		if realtime_now < entry.deadline:
			continue
		var session_id: StringName = entry.session_id
		_remove_pending(operation_id)
		bridge.cancel_operation(operation_id, &"timeout")
		operation_failed.emit(session_id, operation_id, &"TIMEOUT", "External operation timed out.")

func _connect_bridge() -> void:
	if bridge == null:
		return
	if not bridge.operation_completed.is_connected(_on_operation_completed):
		bridge.operation_completed.connect(_on_operation_completed)
	if not bridge.operation_failed.is_connected(_on_operation_failed):
		bridge.operation_failed.connect(_on_operation_failed)
	if not bridge.operation_cancelled.is_connected(_on_operation_cancelled):
		bridge.operation_cancelled.connect(_on_operation_cancelled)

func _disconnect_bridge() -> void:
	if bridge == null:
		return
	if bridge.operation_completed.is_connected(_on_operation_completed): bridge.operation_completed.disconnect(_on_operation_completed)
	if bridge.operation_failed.is_connected(_on_operation_failed): bridge.operation_failed.disconnect(_on_operation_failed)
	if bridge.operation_cancelled.is_connected(_on_operation_cancelled): bridge.operation_cancelled.disconnect(_on_operation_cancelled)

func _on_operation_completed(operation_id: StringName, result: AISInteractionResult) -> void:
	if not _pending.has(operation_id) or result == null or not result.is_valid():
		return
	var session_id: StringName = _pending[operation_id].session_id
	_remove_pending(operation_id)
	operation_completed.emit(session_id, operation_id, result)

func _on_operation_failed(operation_id: StringName, code: StringName, message: String) -> void:
	if not _pending.has(operation_id) or not AISInteractionTypes.is_valid_result_code(code):
		return
	var session_id: StringName = _pending[operation_id].session_id
	_remove_pending(operation_id)
	operation_failed.emit(session_id, operation_id, code, message)

func _on_operation_cancelled(operation_id: StringName) -> void:
	if _pending.has(operation_id):
		_remove_pending(operation_id)

func _on_session_finished(session: AISInteractionSession, _result: AISInteractionResult) -> void:
	for operation_id: StringName in session.pending_operations.keys().duplicate():
		if bridge != null:
			bridge.cancel_operation(operation_id, &"session_finished")
		_remove_pending(operation_id)

func _remove_pending(operation_id: StringName) -> void:
	if not _pending.has(operation_id):
		return
	var entry: Dictionary = _pending[operation_id]
	var session: AISInteractionSession = session_manager.get_session(entry.session_id) if session_manager != null else null
	if session != null:
		session.pending_operations.erase(operation_id)
	_pending.erase(operation_id)

func _cancel_all(reason: StringName) -> void:
	if bridge != null:
		for operation_id: StringName in _pending.keys():
			bridge.cancel_operation(operation_id, reason)
	_pending.clear()

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
