class_name AISInteractionChannelCoordinator
extends Node

signal channel_availability_changed(channel_id: StringName, available: bool)

var session_manager: AISInteractionSessionManager
var _owner_by_channel: Dictionary = {}
var _channels_by_session: Dictionary = {}
var _busy := false

func _ready() -> void:
	if session_manager != null and not session_manager.session_finished.is_connected(_on_session_finished):
		session_manager.session_finished.connect(_on_session_finished)

func _exit_tree() -> void:
	if session_manager != null and session_manager.session_finished.is_connected(_on_session_finished):
		session_manager.session_finished.disconnect(_on_session_finished)
	for session_id: StringName in _channels_by_session.keys().duplicate():
		release_session(session_id)

func acquire_channels(session_id: StringName, channel_ids: Array[StringName]) -> AISInteractionResult:
	if _busy:
		return _error(&"BUSY", "Channel coordinator rejects reentrant acquisition.")
	if session_manager == null or session_manager.get_session(session_id) == null:
		return _error(&"NOT_FOUND", "Channel owner session does not exist.")
	if not _channels_are_valid(channel_ids):
		return _error(&"INVALID_ARGUMENT", "Channel IDs must be valid and unique.")
	var normalized := channel_ids.duplicate()
	normalized.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	_busy = true
	for channel_id: StringName in normalized:
		if _owner_by_channel.has(channel_id) and _owner_by_channel[channel_id] != session_id:
			_busy = false
			return _error(&"BUSY", "Requested channel is already reserved.")
	var owned: Array[StringName] = []
	if _channels_by_session.has(session_id):
		for existing: StringName in _channels_by_session[session_id]:
			owned.append(existing)
	for channel_id: StringName in normalized:
		if channel_id not in owned:
			owned.append(channel_id)
			_owner_by_channel[channel_id] = session_id
			channel_availability_changed.emit(channel_id, false)
	_channels_by_session[session_id] = owned
	_busy = false
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "Channels acquired.", {"channels": normalized}, &"", session_id)

func are_available(channel_ids: Array[StringName], session_id: StringName = &"") -> bool:
	if not _channels_are_valid(channel_ids):
		return false
	for channel_id: StringName in channel_ids:
		if _owner_by_channel.has(channel_id) and _owner_by_channel[channel_id] != session_id:
			return false
	return true

func get_channel_owner(channel_id: StringName) -> StringName:
	return _owner_by_channel.get(channel_id, &"")

func release_session(session_id: StringName) -> AISInteractionResult:
	if not _channels_by_session.has(session_id):
		return _error(&"NOT_FOUND", "Session owns no channels.")
	for channel_id: StringName in _channels_by_session[session_id]:
		if _owner_by_channel.get(channel_id, &"") == session_id:
			_owner_by_channel.erase(channel_id)
			channel_availability_changed.emit(channel_id, true)
	_channels_by_session.erase(session_id)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Session channels released.", {}, &"", session_id)

func _on_session_finished(session: AISInteractionSession, _result: AISInteractionResult) -> void:
	release_session(session.session_id)

static func _channels_are_valid(channel_ids: Array[StringName]) -> bool:
	var seen: Dictionary = {}
	for channel_id: StringName in channel_ids:
		if not AISInteractionTypes.is_valid_identifier(channel_id) or seen.has(channel_id):
			return false
		seen[channel_id] = true
	return true

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
