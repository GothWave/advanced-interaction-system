class_name AISPromptAction
extends RefCounted

var binding_id: StringName = &""
var label := ""
var localization_key: StringName = &""
var available := false
var unavailable_reason: StringName = &""
var progress := 0.0

func get_localized_label() -> String:
	if localization_key != &"":
		var translated := TranslationServer.translate(localization_key)
		if translated != String(localization_key):
			return translated
	return label

func is_valid() -> bool:
	return AISInteractionTypes.is_valid_identifier(binding_id) and not label.is_empty() and is_finite(progress) and progress >= 0.0 and progress <= 1.0
