class_name AISInteractionResult
extends RefCounted

var status: int = AISInteractionTypes.ResultStatus.REJECTED
var code: StringName = &"INTERNAL_ERROR"
var message: String = ""
var data: Dictionary = {}
var request_id: StringName = &""
var session_id: StringName = &""


static func make(
	status_value: Variant,
	code_value: Variant = &"OK",
	message_value: Variant = "",
	data_value: Variant = {},
	request_id_value: Variant = &"",
	session_id_value: Variant = &""
) -> AISInteractionResult:
	if (
		typeof(status_value) != TYPE_INT
		or typeof(message_value) != TYPE_STRING
		or typeof(data_value) != TYPE_DICTIONARY
		or not AISInteractionTypes.is_valid_result_code(code_value)
		or not _is_optional_identifier(request_id_value)
		or not _is_optional_identifier(session_id_value)
		or not AISInteractionTypes.is_safe_payload_value(data_value)
	):
		return _invalid_result("Result fields contain an invalid value.")
	var result := AISInteractionResult.new()
	result.status = status_value
	result.code = StringName(code_value)
	result.message = message_value
	result.data = data_value.duplicate(true)
	result.request_id = AISInteractionTypes.normalize_identifier(request_id_value)
	result.session_id = AISInteractionTypes.normalize_identifier(session_id_value)
	if not result.is_valid():
		return _invalid_result("Result fields contain an invalid value.")
	return result


static func from_dictionary(input_data: Variant) -> AISInteractionResult:
	if typeof(input_data) != TYPE_DICTIONARY:
		return _invalid_result("Result data must be a Dictionary.")
	var schema_version: Variant = input_data.get("schema_version")
	if typeof(schema_version) != TYPE_INT:
		return _invalid_result("Result schema version must be an integer.")
	if schema_version != 1:
		return make(
			AISInteractionTypes.ResultStatus.REJECTED,
			&"PERSISTENCE_VERSION_UNSUPPORTED",
			"Unsupported result schema version."
		)
	var status_value: Variant = input_data.get("status")
	var code_value: Variant = input_data.get("code")
	var message_value: Variant = input_data.get("message")
	var data_value: Variant = input_data.get("data")
	var request_value: Variant = input_data.get("request_id", "")
	var session_value: Variant = input_data.get("session_id", "")
	if (
		typeof(status_value) != TYPE_INT
		or typeof(message_value) != TYPE_STRING
		or typeof(data_value) != TYPE_DICTIONARY
		or typeof(request_value) not in [TYPE_STRING, TYPE_STRING_NAME]
		or typeof(session_value) not in [TYPE_STRING, TYPE_STRING_NAME]
	):
		return _invalid_result("Result data contains a malformed field.")
	return make(status_value, code_value, message_value, data_value, request_value, session_value)


func is_valid() -> bool:
	return (
		status >= AISInteractionTypes.ResultStatus.REJECTED
		and status <= AISInteractionTypes.ResultStatus.CANCELLED
		and AISInteractionTypes.is_valid_result_code(code)
		and typeof(message) == TYPE_STRING
		and typeof(data) == TYPE_DICTIONARY
		and AISInteractionTypes.is_safe_payload_value(data)
		and (request_id == &"" or AISInteractionTypes.is_valid_identifier(request_id))
		and (session_id == &"" or AISInteractionTypes.is_valid_identifier(session_id))
	)


func is_terminal() -> bool:
	return status in [
		AISInteractionTypes.ResultStatus.COMPLETED,
		AISInteractionTypes.ResultStatus.FAILED,
		AISInteractionTypes.ResultStatus.CANCELLED,
	]


func to_dictionary() -> Dictionary:
	if not is_valid():
		return {}
	return {
		"schema_version": 1,
		"status": status,
		"code": String(code),
		"message": message,
		"data": data.duplicate(true),
		"request_id": String(request_id),
		"session_id": String(session_id),
	}


static func _invalid_result(reason: String) -> AISInteractionResult:
	var result := AISInteractionResult.new()
	result.status = AISInteractionTypes.ResultStatus.REJECTED
	result.code = &"INVALID_ARGUMENT"
	result.message = reason
	return result


static func _is_optional_identifier(value: Variant) -> bool:
	return (
		(typeof(value) in [TYPE_STRING, TYPE_STRING_NAME] and String(value).is_empty())
		or AISInteractionTypes.is_valid_identifier(value)
	)
