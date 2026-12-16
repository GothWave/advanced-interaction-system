class_name AISPromptSnapshot
extends RefCounted

var target_ref: WeakRef
var target_label := ""
var actions: Array[AISPromptAction] = []

static func build(target: AISInteractableComponent, progress_by_binding: Dictionary = {}) -> AISPromptSnapshot:
	if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		return null
	var snapshot := AISPromptSnapshot.new()
	snapshot.target_ref = weakref(target)
	snapshot.target_label = target.name if not target.name.is_empty() else "Interaction"
	for binding: AISActionBinding in target.get_registered_bindings():
		var action := AISPromptAction.new()
		action.binding_id = binding.binding_id
		action.label = binding.definition.label
		action.localization_key = binding.definition.localization_key
		action.available = target.enabled and target.is_binding_available(binding.binding_id)
		if not action.available:
			action.unavailable_reason = &"UNAVAILABLE"
		var progress: Variant = progress_by_binding.get(binding.binding_id, target.get_retained_progress(binding.binding_id))
		if typeof(progress) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(progress)):
			action.progress = clampf(float(progress), 0.0, 1.0)
		snapshot.actions.append(action)
	return snapshot

func is_valid() -> bool:
	if target_ref == null or target_ref.get_ref() == null or target_label.is_empty():
		return false
	for action: AISPromptAction in actions:
		if action == null or not action.is_valid():
			return false
	return true
