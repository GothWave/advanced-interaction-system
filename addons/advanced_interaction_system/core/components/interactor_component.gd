class_name AISInteractorComponent
extends Node

signal candidates_changed(interactor: AISInteractorComponent, candidates: Array[AISInteractionCandidate])
signal detection_failed(interactor: AISInteractorComponent, detector_id: StringName, result: AISInteractionResult)
signal target_changed(interactor: AISInteractorComponent, previous_target: AISInteractableComponent, target: AISInteractableComponent)
signal interaction_requested(context: AISInteractionContext, result: AISInteractionResult)
signal enabled_changed(interactor: AISInteractorComponent, enabled: bool)

var _origin_was_set := false
@export var detection_origin: Node3D:
	set(value):
		detection_origin = value
		_origin_was_set = value != null
@export var tags: Array[StringName] = []
@export var capabilities: Array[StringName] = []
@export var permissions: Array[StringName] = []
@export var channels: Array[StringName] = []
@export var persistent_id: StringName = &""
@export var detectors: Array[AISInteractionDetector] = []:
	set(value):
		detectors = value.duplicate()
		_detector_elapsed = 0.0
		_refresh_physics_process()
@export var selector: AISInteractionSelector
@export_range(0.001, 10.0, 0.001) var detection_interval: float = 0.05
@export_range(1, 4096, 1) var maximum_candidates: int = 128
@export var enabled: bool = true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if is_node_ready():
			if not enabled:
				_set_selected_target(null)
				if not _candidate_snapshot.is_empty():
					_candidate_snapshot.clear()
					var empty_snapshot: Array[AISInteractionCandidate] = []
					candidates_changed.emit(self, empty_snapshot)
			enabled_changed.emit(self, enabled)
			_refresh_physics_process()

var _candidate_snapshot: Array[AISInteractionCandidate] = []
var _selected_target: AISInteractableComponent
var _request_handler: Callable
var _request_sequence := 0
var _world_scope: Node
var _detector_elapsed := 0.0
var _selection_locked := false


func _ready() -> void:
	_origin_was_set = detection_origin != null
	var validation := validate_configuration()
	if validation.code != &"OK":
		push_warning("AISInteractorComponent configuration: %s" % validation.message)
	_refresh_physics_process()


func _physics_process(delta: float) -> void:
	if not enabled or detectors.is_empty():
		return
	_detector_elapsed += delta
	if _detector_elapsed < detection_interval:
		return
	_detector_elapsed = fposmod(_detector_elapsed, detection_interval)
	refresh_candidates()


func _refresh_physics_process() -> void:
	set_physics_process(is_inside_tree() and enabled and not detectors.is_empty())


func _exit_tree() -> void:
	if enabled:
		set_enabled(false)
	_request_handler = Callable()
	_candidate_snapshot.clear()
	_selected_target = null


func validate_configuration() -> AISInteractionResult:
	if _origin_was_set and (detection_origin == null or not is_instance_valid(detection_origin)):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Detection origin is no longer valid.")
	if detection_origin != null and detection_origin.is_queued_for_deletion():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Detection origin is queued for deletion.")
	if not _has_unique_valid_ids(tags):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Tags must be valid unique identifiers.")
	if not _has_unique_valid_ids(capabilities):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Capabilities must be valid unique identifiers.")
	if not _has_unique_valid_ids(permissions):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Permissions must be valid unique identifiers.")
	if not _has_unique_valid_ids(channels):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Channels must be valid unique identifiers.")
	if not is_finite(detection_interval) or detection_interval <= 0.0:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Detection interval must be finite and positive.")
	if maximum_candidates < 1:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Maximum candidates must be positive.")
	var detector_ids: Array[StringName] = []
	for detector: AISInteractionDetector in detectors:
		if detector == null:
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Detector list contains an empty entry.")
		if not AISInteractionTypes.is_valid_identifier(detector.detector_id):
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Detector ID must be a valid identifier.")
		if detector.detector_id in detector_ids:
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"DUPLICATE_ID", "Detector IDs must be unique per interactor.")
		detector_ids.append(detector.detector_id)
		if detector.enabled:
			var detector_result := detector.validate_for(self)
			if detector_result.code != &"OK":
				return detector_result
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactor configuration is valid.")


func set_request_handler(handler: Callable) -> AISInteractionResult:
	if handler.is_valid() and handler.get_argument_count() != 1:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Request handler must accept one context argument.")
	_request_handler = handler
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Request handler updated.")


func query_candidates() -> Array[AISInteractionCandidate]:
	var snapshot: Array[AISInteractionCandidate] = []
	for candidate: AISInteractionCandidate in _candidate_snapshot:
		snapshot.append(candidate.snapshot())
	return snapshot


func update_candidate_snapshot(candidates: Array[AISInteractionCandidate]) -> AISInteractionResult:
	if candidates.size() > maximum_candidates:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Candidate snapshot exceeds configured maximum.")
	for candidate: AISInteractionCandidate in candidates:
		if candidate == null or not candidate.is_valid():
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Candidate snapshot contains an invalid candidate.")
	var unique := AISInteractionCandidate.deduplicate(candidates)
	_candidate_snapshot = unique
	candidates_changed.emit(self, query_candidates())
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Candidate snapshot updated.")


func refresh_candidates() -> AISInteractionResult:
	if not enabled:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"DISABLED", "Interactor is disabled.")
	var collected: Array[AISInteractionCandidate] = []
	var first_error: AISInteractionResult
	for detector: AISInteractionDetector in detectors:
		if detector == null or not detector.enabled:
			continue
		var detector_result := detector.validate_for(self)
		if detector_result.code != &"OK":
			detection_failed.emit(self, detector.detector_id, detector_result)
			if first_error == null:
				first_error = detector_result
			continue
		var detected: Array[AISInteractionCandidate] = detector.collect_candidates(self)
		if detected.size() > detector.maximum_candidates:
			var limit_error := _result(AISInteractionTypes.ResultStatus.REJECTED, &"CAPACITY_EXCEEDED", "Detector exceeded its candidate limit.")
			detection_failed.emit(self, detector.detector_id, limit_error)
			if first_error == null:
				first_error = limit_error
			continue
		for candidate: AISInteractionCandidate in detected:
			if candidate == null or not candidate.is_valid() or candidate.detector_id != detector.detector_id:
				var candidate_error := _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Detector returned a malformed candidate or mismatched detector ID.")
				detection_failed.emit(self, detector.detector_id, candidate_error)
				if first_error == null:
					first_error = candidate_error
				continue
			collected.append(candidate)
	if collected.size() > maximum_candidates:
		collected.resize(maximum_candidates)
		if first_error == null:
			first_error = _result(AISInteractionTypes.ResultStatus.REJECTED, &"CAPACITY_EXCEEDED", "Interactor candidate limit was reached.")
	var update_result := update_candidate_snapshot(collected)
	if update_result.code != &"OK":
		return update_result
	if selector != null:
		var selected := selector.select(query_candidates(), _current_selected_candidate(), _selection_locked)
		_set_selected_target(selected.target if selected != null else null)
	return first_error if first_error != null else update_result


func set_selection_locked(value: bool) -> AISInteractionResult:
	_selection_locked = value
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Selection lock updated.")


func cycle_selection(direction: int) -> AISInteractionResult:
	if selector == null:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "No selector is installed.")
	var selected := selector.cycle(query_candidates(), direction, _current_selected_candidate())
	_set_selected_target(selected.target if selected != null else null)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Selection cycled.")


func _current_selected_candidate() -> AISInteractionCandidate:
	if _selected_target == null or not is_instance_valid(_selected_target):
		return null
	for candidate: AISInteractionCandidate in _candidate_snapshot:
		if candidate.target == _selected_target:
			return candidate
	return null


func get_selected_target() -> AISInteractableComponent:
	if _selected_target == null or not is_instance_valid(_selected_target) or _selected_target.is_queued_for_deletion():
		return null
	return _selected_target


func set_selected_target(target: AISInteractableComponent) -> AISInteractionResult:
	if target != null and (not is_instance_valid(target) or target.is_queued_for_deletion()):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Selected target is no longer valid.")
	if target != null and not (target is AISInteractableComponent):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Selected target must be interactable.")
	_set_selected_target(target)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Selected target updated.")


func query_actions(
	target: AISInteractableComponent,
	point: AISInteractionPoint3D = null
) -> Array[AISActionBinding]:
	var available: Array[AISActionBinding] = []
	if not enabled or target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		return available
	if not _share_world_with(target):
		return available
	if not target.enabled:
		return available
	var seen: Dictionary = {}
	for binding: AISActionBinding in target.get_registered_bindings():
		var context := AISInteractionContext.create(
			_next_request_id("query"), self, target, binding, null, point, null, _capability_snapshot()
		)
		if not context.is_valid():
			continue
		for action: AISActionBinding in target.get_available_actions(context):
			if seen.has(action.binding_id):
				continue
			seen[action.binding_id] = true
			available.append(action)
	return available


func request_interaction(
	binding: AISActionBinding,
	target: AISInteractableComponent,
	payload: Variant = null,
	point: AISInteractionPoint3D = null
) -> AISInteractionResult:
	var context := AISInteractionContext.create(
		_next_request_id("request"), self, target, binding, payload, point, _world_scope, _capability_snapshot()
	)
	var result: AISInteractionResult
	if not enabled:
		result = _result(AISInteractionTypes.ResultStatus.REJECTED, &"DISABLED", "Interactor is disabled.")
	elif not _share_world_with(target):
		result = _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAUTHORIZED", "Interactor and target belong to different world scopes.")
	elif context.validate_references().code != &"OK":
		result = context.validate_references()
	elif not target.enabled:
		result = _result(AISInteractionTypes.ResultStatus.REJECTED, &"DISABLED", "Target is disabled.")
	elif not _contains_binding(target.get_available_actions(context), binding.binding_id):
		result = _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "Binding is not registered or available in this context.")
	elif not _request_handler.is_valid():
		result = _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "No request service is installed.")
	else:
		var handler_result: Variant = _request_handler.call(context)
		if handler_result is AISInteractionResult and handler_result.is_valid():
			result = handler_result
		else:
			result = _result(AISInteractionTypes.ResultStatus.FAILED, &"INTERNAL_ERROR", "Request handler returned an invalid result.")
	interaction_requested.emit(context, result)
	return result


func update_interaction(session_id: StringName, _input_value: Variant) -> AISInteractionResult:
	return _session_unavailable(session_id)


func release_interaction(session_id: StringName) -> AISInteractionResult:
	return _session_unavailable(session_id)


func cancel_interaction(session_id: StringName, _reason: StringName = &"requested") -> AISInteractionResult:
	return _session_unavailable(session_id)


func suspend_interaction(session_id: StringName) -> AISInteractionResult:
	return _session_unavailable(session_id)


func resume_interaction(session_id: StringName) -> AISInteractionResult:
	return _session_unavailable(session_id)


func set_enabled(value: bool) -> AISInteractionResult:
	if enabled == value:
		return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactor availability is unchanged.")
	enabled = value
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactor availability changed.")


func has_capability(capability_id: StringName) -> bool:
	return AISInteractionTypes.is_valid_identifier(capability_id) and capabilities.has(capability_id)


func _claim_world_scope(scope: Node) -> bool:
	if scope == null:
		return false
	if _world_scope != null and _world_scope != scope:
		return false
	_world_scope = scope
	return true


func _release_world_scope(scope: Node) -> void:
	if _world_scope == scope:
		_world_scope = null


func _get_world_scope() -> Node:
	return _world_scope


func _set_selected_target(target: AISInteractableComponent) -> void:
	var previous := _selected_target
	if previous == target:
		return
	_selected_target = target
	target_changed.emit(self, previous, target)


func _capability_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	for capability: StringName in capabilities:
		snapshot[capability] = true
	return snapshot


func _next_request_id(prefix: String) -> StringName:
	_request_sequence += 1
	return StringName("%s-%s-%s" % [prefix, get_instance_id(), _request_sequence])


func _session_unavailable(session_id: StringName) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(session_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Session ID is invalid.")
	return _result(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Session is not active on this interactor.")


func _has_unique_valid_ids(values: Array[StringName]) -> bool:
	var seen: Dictionary = {}
	for value: StringName in values:
		if not AISInteractionTypes.is_valid_identifier(value) or seen.has(value):
			return false
		seen[value] = true
	return true


func _contains_binding(actions: Array[AISActionBinding], binding_id: StringName) -> bool:
	for action: AISActionBinding in actions:
		if action.binding_id == binding_id:
			return true
	return false


func _share_world_with(target: AISInteractableComponent) -> bool:
	var target_scope := target._get_world_scope()
	return _world_scope == target_scope


static func _result(status: int, code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(status, code, message)
