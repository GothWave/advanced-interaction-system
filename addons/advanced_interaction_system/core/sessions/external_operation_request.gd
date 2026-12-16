class_name AISExternalOperationRequest
extends RefCounted

var operation_id: StringName = &""
var session_id: StringName = &""
var generation: int = 0
var operation_kind: StringName = &""
var semantic_intent: StringName = &""
var timeout_seconds: float = 0.0
var metadata: Dictionary = {}

func is_valid() -> bool:
	return AISInteractionTypes.is_valid_identifier(operation_id) and AISInteractionTypes.is_valid_identifier(session_id) and generation > 0 and AISInteractionTypes.is_valid_identifier(operation_kind) and (semantic_intent == &"" or AISInteractionTypes.is_valid_identifier(semantic_intent)) and is_finite(timeout_seconds) and timeout_seconds > 0.0 and AISInteractionTypes.is_safe_payload_value(metadata)
