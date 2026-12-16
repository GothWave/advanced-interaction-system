class_name AISCooperativeSessionCoordinator
extends Node

signal quorum_ready(session_id: StringName)

var session_manager: AISInteractionSessionManager
var _participants_by_session: Dictionary = {}

func _ready() -> void:
	if session_manager != null and not session_manager.session_finished.is_connected(_on_session_finished):
		session_manager.session_finished.connect(_on_session_finished)

func _exit_tree() -> void:
	if session_manager != null and is_instance_valid(session_manager):
		if session_manager.session_finished.is_connected(_on_session_finished):
			session_manager.session_finished.disconnect(_on_session_finished)
		for session_id: StringName in _participants_by_session.keys().duplicate():
			if session_manager.get_session(session_id) != null:
				session_manager.cancel_session(session_id, &"coordinator_removed")
		_clear_all_participants()

func begin(context: AISInteractionContext, required_participants: int, timeout_seconds: float = 30.0) -> AISInteractionResult:
	if session_manager == null or not is_instance_valid(session_manager):
		return _error(&"ADAPTER_UNAVAILABLE", "A session manager is required.")
	if context == null or not context.is_valid() or typeof(required_participants) != TYPE_INT or required_participants < 1 or required_participants > 32:
		return _error(&"INVALID_ARGUMENT", "Context and participant quorum are invalid.")
	var started := session_manager.start_session(context, timeout_seconds)
	if started.code != &"OK":
		return started
	var participants: Dictionary = {"required": required_participants, "members": {}}
	_participants_by_session[started.session_id] = participants
	var joined := _add_participant(started.session_id, context.interactor as AISInteractorComponent, false)
	if joined.code != &"OK":
		session_manager.cancel_session(started.session_id, &"participant_setup_failed")
		return joined
	return started

func join(session_id: StringName, context: AISInteractionContext) -> AISInteractionResult:
	var record: AISInteractionSession = session_manager.get_session(session_id) if session_manager != null else null
	if record == null or record.state != AISInteractionSession.State.ACTIVE or not _participants_by_session.has(session_id):
		return _error(&"NOT_FOUND", "Active cooperative session was not found.")
	if context == null or not context.is_valid() or context.target != record.context.target or context.binding.binding_id != record.context.binding.binding_id:
		return _error(&"INVALID_ARGUMENT", "Joining context must reference the same live action and target.")
	var members: Dictionary = _participants_by_session[session_id].members
	if members.size() >= int(_participants_by_session[session_id].required):
		return _error(&"CAPACITY_EXCEEDED", "Cooperative session already has its required participants.")
	return _add_participant(session_id, context.interactor as AISInteractorComponent, false)

func mark_ready(session_id: StringName, interactor: AISInteractorComponent) -> AISInteractionResult:
	if not _participants_by_session.has(session_id) or interactor == null or not is_instance_valid(interactor):
		return _error(&"NOT_FOUND", "Session participant was not found.")
	var members: Dictionary = _participants_by_session[session_id].members
	var instance_id := interactor.get_instance_id()
	if not members.has(instance_id):
		return _error(&"UNAUTHORIZED", "Only joined participants can become ready.")
	var quorum_was_ready := is_quorum_ready(session_id)
	members[instance_id].ready = true
	if not quorum_was_ready and is_quorum_ready(session_id):
		quorum_ready.emit(session_id)
	return _ok("Participant readiness recorded.")

func is_quorum_ready(session_id: StringName) -> bool:
	if not _participants_by_session.has(session_id):
		return false
	var record: Dictionary = _participants_by_session[session_id]
	if record.members.size() < int(record.required):
		return false
	for member: Dictionary in record.members.values():
		if not member.ready:
			return false
	return true

func commit_if_ready(session_id: StringName, commit_callback: Callable) -> AISInteractionResult:
	if not _participants_by_session.has(session_id) or session_manager == null:
		return _error(&"NOT_FOUND", "Cooperative session was not found.")
	if not is_quorum_ready(session_id):
		return _error(&"UNAVAILABLE", "All required participants must be ready before commit.")
	if not commit_callback.is_valid() or commit_callback.get_argument_count() != 1:
		return _error(&"INVALID_ARGUMENT", "Commit callback must accept the cooperative session.")
	var session := session_manager.get_session(session_id)
	var commit_result: Variant = commit_callback.call(session)
	if not (commit_result is AISInteractionResult) or not commit_result.is_valid():
		session_manager.fail_session(session_id, &"INTERNAL_ERROR", "Cooperative commit callback returned an invalid result.")
		return _error(&"INTERNAL_ERROR", "Cooperative commit callback returned an invalid result.")
	if commit_result.code != &"OK":
		session_manager.fail_session(session_id, commit_result.code, commit_result.message)
		return commit_result
	var completing := session_manager.begin_completion(session_id)
	if completing.code != &"OK":
		return completing
	return session_manager.complete_session(session_id)

func _add_participant(session_id: StringName, interactor: AISInteractorComponent, ready: bool) -> AISInteractionResult:
	if interactor == null or not is_instance_valid(interactor) or interactor.is_queued_for_deletion():
		return _error(&"STALE_REFERENCE", "Cooperative participant is not live.")
	var members: Dictionary = _participants_by_session[session_id].members
	var instance_id := interactor.get_instance_id()
	if members.has(instance_id):
		return _error(&"DUPLICATE_ID", "Interactor already joined this cooperative session.")
	var callback := Callable(self, "_on_participant_tree_exiting").bind(session_id, instance_id)
	interactor.tree_exiting.connect(callback)
	members[instance_id] = {"reference": weakref(interactor), "callback": callback, "ready": ready}
	return _ok("Participant joined cooperative session.")

func _on_participant_tree_exiting(session_id: StringName, _instance_id: int) -> void:
	if session_manager != null and session_manager.get_session(session_id) != null:
		session_manager.fail_session(session_id, &"PARTICIPANT_LOST", "Cooperative participant left the scene.")

func _on_session_finished(session: AISInteractionSession, _result: AISInteractionResult) -> void:
	if not _participants_by_session.has(session.session_id):
		return
	var members: Dictionary = _participants_by_session[session.session_id].members
	for member: Dictionary in members.values():
		var interactor: AISInteractorComponent = member.reference.get_ref()
		var callback: Callable = member.callback
		if interactor != null and is_instance_valid(interactor) and interactor.tree_exiting.is_connected(callback):
			interactor.tree_exiting.disconnect(callback)
	_participants_by_session.erase(session.session_id)

func _clear_all_participants() -> void:
	for members_record: Dictionary in _participants_by_session.values():
		for member: Dictionary in members_record.members.values():
			var interactor: AISInteractorComponent = member.reference.get_ref()
			if interactor != null and is_instance_valid(interactor) and interactor.tree_exiting.is_connected(member.callback):
				interactor.tree_exiting.disconnect(member.callback)
	_participants_by_session.clear()

static func _ok(message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", message)

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
