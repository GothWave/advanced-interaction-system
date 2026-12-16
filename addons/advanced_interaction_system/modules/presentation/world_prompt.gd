class_name AISWorldPrompt
extends Label3D

@export var show_unavailable := false
var snapshot: AISPromptSnapshot

func set_snapshot(value: AISPromptSnapshot) -> void:
	snapshot = value if value != null and value.is_valid() else null
	_refresh_text()

func _refresh_text() -> void:
	if snapshot == null:
		text = ""
		visible = false
		return
	visible = true
	var lines: PackedStringArray = [snapshot.target_label]
	for action: AISPromptAction in snapshot.actions:
		if action.available or show_unavailable:
			var label := action.get_localized_label()
			if not action.available:
				label = "%s (%s)" % [label, TranslationServer.translate(action.unavailable_reason)]
			lines.append(label)
	text = "\n".join(lines)
