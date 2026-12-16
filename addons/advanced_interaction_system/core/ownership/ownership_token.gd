class_name AISOwnershipToken
extends RefCounted

var token_id: StringName = &""
var request: AISOwnershipRequest
var released: bool = false
var generation: int = 1

func is_valid() -> bool:
	return AISInteractionTypes.is_valid_identifier(token_id) and request != null and request.is_valid() and generation > 0
