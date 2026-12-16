class_name AISOwnershipRequest
extends RefCounted

var target_instance_id: int = 0
var point_id: StringName = &""
var binding_id: StringName = &""
var owner_session_id: StringName = &""
var policy: int = AISInteractionTypes.ConcurrencyPolicy.SHARED
var capacity: int = 1
var units: int = 1
var priority: float = 0.0
var custom_policy: AISCustomOwnershipPolicy

func is_valid() -> bool:
	return target_instance_id > 0 and (point_id == &"" or AISInteractionTypes.is_valid_identifier(point_id)) and (binding_id == &"" or AISInteractionTypes.is_valid_identifier(binding_id)) and AISInteractionTypes.is_valid_identifier(owner_session_id) and policy >= AISInteractionTypes.ConcurrencyPolicy.SHARED and policy <= AISInteractionTypes.ConcurrencyPolicy.CUSTOM and capacity > 0 and units > 0 and (policy != AISInteractionTypes.ConcurrencyPolicy.LIMITED_CAPACITY or units <= capacity) and is_finite(priority) and (policy != AISInteractionTypes.ConcurrencyPolicy.CUSTOM or custom_policy != null)

func scope_key() -> String:
	return "%d:%s:%s" % [target_instance_id, String(point_id), String(binding_id)]
