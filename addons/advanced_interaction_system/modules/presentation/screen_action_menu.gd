class_name AISScreenActionMenu
extends VBoxContainer

signal action_selected(binding_id: StringName)

@export var show_unavailable := false
var snapshot: AISPromptSnapshot

func set_snapshot(value: AISPromptSnapshot) -> void:
	snapshot = value if value != null and value.is_valid() else null
	_rebuild()

func set_progress(binding_id: StringName, value: float) -> void:
	if not is_finite(value):
		return
	for child: Node in get_children():
		if child is ProgressBar and StringName(child.name) == StringName("progress_%s" % binding_id):
			(child as ProgressBar).value = clampf(value, 0.0, 1.0) * 100.0

func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if snapshot == null:
		visible = false
		return
	visible = true
	var title := Label.new()
	title.text = snapshot.target_label
	add_child(title)
	for action: AISPromptAction in snapshot.actions:
		if not action.available and not show_unavailable:
			continue
		var button := Button.new()
		button.text = action.get_localized_label()
		button.disabled = not action.available
		button.pressed.connect(_on_action_pressed.bind(action.binding_id))
		add_child(button)
		if action.progress > 0.0:
			var progress_bar := ProgressBar.new()
			progress_bar.name = "progress_%s" % action.binding_id
			progress_bar.min_value = 0.0
			progress_bar.max_value = 100.0
			progress_bar.value = action.progress * 100.0
			add_child(progress_bar)

func _on_action_pressed(binding_id: StringName) -> void:
	action_selected.emit(binding_id)
