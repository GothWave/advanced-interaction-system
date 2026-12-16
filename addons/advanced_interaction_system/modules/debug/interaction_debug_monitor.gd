class_name AISInteractionDebugMonitor
extends Node

signal diagnostic_logged(level: StringName, message: String, data: Dictionary)

@export var enabled := false
@export var logging_enabled := false
@export_range(1, 1000, 1) var maximum_logs_per_minute := 60

var _window_started_msec := 0
var _logs_in_window := 0

func inspect_candidates(candidates: Array[AISInteractionCandidate], selector: AISInteractionSelector, condition_results_by_key: Dictionary = {}) -> Array[Dictionary]:
	if not enabled or selector == null:
		return []
	var rows: Array[Dictionary] = []
	for candidate: AISInteractionCandidate in candidates:
		if candidate == null:
			continue
		var key := candidate.deduplication_key()
		var failures: Array[Dictionary] = []
		var result: Variant = condition_results_by_key.get(key)
		if result is AISConditionResult:
			_collect_condition_failures(result, failures)
		rows.append({
			"target_id": candidate.target_id,
			"candidate_key": key,
			"valid": candidate.is_valid(),
			"score": selector.score(candidate),
			"detector_id": candidate.detector_id,
			"failed_conditions": failures,
		})
	return rows

func inspect_sessions(session_manager: AISInteractionSessionManager) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not enabled or session_manager == null or not is_instance_valid(session_manager):
		return rows
	for session: AISInteractionSession in session_manager.get_all_sessions():
		rows.append({"session_id": session.session_id, "state": session.state, "elapsed_seconds": session.elapsed_seconds, "progress": session.progress, "count": session.count})
	return rows

func inspect_ownership(ownership_coordinator: AISOwnershipCoordinator) -> Dictionary:
	if not enabled or ownership_coordinator == null or not is_instance_valid(ownership_coordinator):
		return {"tokens": [], "reservations": []}
	return ownership_coordinator.get_debug_snapshot()

func log_event(level: StringName, message: String, data: Dictionary = {}) -> bool:
	if not enabled or not logging_enabled or level not in [&"debug", &"info", &"warning", &"error"] or message.is_empty() or not AISInteractionTypes.is_safe_payload_value(data):
		return false
	var now := Time.get_ticks_msec()
	if now - _window_started_msec >= 60000:
		_window_started_msec = now
		_logs_in_window = 0
	if _logs_in_window >= maximum_logs_per_minute:
		return false
	_logs_in_window += 1
	diagnostic_logged.emit(level, message, data.duplicate(true))
	return true

func _collect_condition_failures(result: AISConditionResult, failures: Array[Dictionary]) -> void:
	if not result.passed:
		failures.append({"reason_code": result.reason_code, "message": result.message, "localization_key": result.localization_key})
	for child: AISConditionResult in result.children:
		_collect_condition_failures(child, failures)
