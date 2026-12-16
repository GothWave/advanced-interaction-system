class_name AISInteractionAudioRouter
extends Node

signal audio_requested(event_id: StringName, stream: AudioStream)

@export var event_streams: Dictionary = {}
@export var audio_player: AudioStreamPlayer

var _session_manager: AISInteractionSessionManager

func set_session_manager(value: AISInteractionSessionManager) -> void:
	if _session_manager != null and is_instance_valid(_session_manager):
		if _session_manager.session_started.is_connected(_on_session_started):
			_session_manager.session_started.disconnect(_on_session_started)
		if _session_manager.session_finished.is_connected(_on_session_finished):
			_session_manager.session_finished.disconnect(_on_session_finished)
	_session_manager = value
	if _session_manager == null:
		return
	if not _session_manager.session_started.is_connected(_on_session_started):
		_session_manager.session_started.connect(_on_session_started)
	if not _session_manager.session_finished.is_connected(_on_session_finished):
		_session_manager.session_finished.connect(_on_session_finished)

func route_event(event_id: StringName) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(event_id):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Audio event ID is invalid.")
	var stream: Variant = event_streams.get(event_id)
	if not stream is AudioStream:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "No audio stream is configured for this event.")
	audio_requested.emit(event_id, stream)
	if audio_player != null and is_instance_valid(audio_player):
		audio_player.stream = stream
		audio_player.play()
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Audio event routed.")

func _on_session_started(_session: AISInteractionSession) -> void:
	route_event(&"session_started")

func _on_session_finished(_session: AISInteractionSession, result: AISInteractionResult) -> void:
	if result.status == AISInteractionTypes.ResultStatus.COMPLETED:
		route_event(&"session_completed")
	elif result.status == AISInteractionTypes.ResultStatus.CANCELLED:
		route_event(&"session_cancelled")
	else:
		route_event(&"session_failed")
