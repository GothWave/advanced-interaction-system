class_name AISInteractionPayload
extends RefCounted

var kind: int = AISInteractionTypes.PayloadKind.NIL
var value: Variant = null


static func from_variant(input_value: Variant) -> AISInteractionPayload:
	if not AISInteractionTypes.is_safe_payload_value(input_value):
		return null
	var payload := AISInteractionPayload.new()
	payload.kind = AISInteractionTypes.payload_kind_for(input_value)
	payload.value = _copy_payload_value(input_value)
	return payload


static func from_dictionary(input_data: Variant) -> AISInteractionPayload:
	if typeof(input_data) != TYPE_DICTIONARY:
		return null
	if input_data.get("schema_version") != 1 or typeof(input_data.get("kind")) != TYPE_INT:
		return null
	if not input_data.has("value"):
		return null
	var payload := from_variant(input_data["value"])
	if payload == null or payload.kind != input_data["kind"]:
		return null
	return payload


func is_valid() -> bool:
	return (
		kind == AISInteractionTypes.payload_kind_for(value)
		and AISInteractionTypes.is_safe_payload_value(value)
	)


func to_dictionary() -> Dictionary:
	if not is_valid():
		return {}
	return {"schema_version": 1, "kind": kind, "value": _copy_payload_value(value)}


static func _copy_payload_value(input_value: Variant) -> Variant:
	if typeof(input_value) == TYPE_ARRAY:
		return input_value.duplicate(true)
	if typeof(input_value) == TYPE_DICTIONARY:
		return input_value.duplicate(true)
	return input_value
