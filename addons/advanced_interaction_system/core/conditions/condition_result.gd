class_name AISConditionResult
extends RefCounted

var passed: bool = false
var reason_code: StringName = &""
var message: String = ""
var localization_key: StringName = &""
var parameters: Dictionary = {}
var children: Array[AISConditionResult] = []

func is_valid() -> bool:
	if reason_code != &"" and not AISInteractionTypes.is_valid_identifier(reason_code):
		return false
	if localization_key != &"" and not AISInteractionTypes.is_valid_identifier(localization_key):
		return false
	if not AISInteractionTypes.is_safe_payload_value(parameters):
		return false
	for child: AISConditionResult in children:
		if child == null or not child.is_valid():
			return false
	return true

func snapshot() -> AISConditionResult:
	var copy := AISConditionResult.new()
	copy.passed = passed
	copy.reason_code = reason_code
	copy.message = message
	copy.localization_key = localization_key
	copy.parameters = parameters.duplicate(true)
	for child: AISConditionResult in children:
		copy.children.append(child.snapshot())
	return copy
