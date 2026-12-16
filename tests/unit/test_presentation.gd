extends RefCounted

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var target := AISInteractableComponent.new()
	target.name = "Gate"
	root.add_child(target)
	var available_definition := _definition(&"gate.open", "Open")
	var available_binding := _binding(&"open", available_definition)
	target.register_binding(available_binding)
	var unavailable_definition := _definition(&"gate.lock", "Locked")
	var unavailable_binding := _binding(&"lock", unavailable_definition)
	target.register_binding(unavailable_binding)
	target.set_binding_enabled(&"lock", false)
	target.set_retained_progress(&"open", 0.35)
	var snapshot := AISPromptSnapshot.build(target)
	runner.check(snapshot != null and snapshot.is_valid() and snapshot.actions.size() == 2, "presentation snapshot captures target actions and progress")
	runner.check(snapshot.actions[0].available and is_equal_approx(snapshot.actions[0].progress, 0.35), "snapshot carries availability and retained progress")
	runner.check(not snapshot.actions[1].available and snapshot.actions[1].unavailable_reason == &"UNAVAILABLE", "snapshot includes structured unavailable reason")
	var world_prompt := AISWorldPrompt.new()
	root.add_child(world_prompt)
	world_prompt.set_snapshot(snapshot)
	runner.check(world_prompt.visible and world_prompt.text.contains("Gate") and world_prompt.text.contains("Open"), "world prompt renders localized fallback labels")
	var menu := AISScreenActionMenu.new()
	root.add_child(menu)
	menu.set_snapshot(snapshot)
	runner.check(menu.visible and menu.get_child_count() == 3, "screen menu renders title, available action and progress")
	menu.set_progress(&"open", 0.8)
	var progress_bar := menu.get_node("progress_open") as ProgressBar
	runner.check(progress_bar != null and is_equal_approx(progress_bar.value, 80.0), "screen menu updates session progress")
	var selected: Array[StringName] = []
	menu.action_selected.connect(func(binding_id: StringName) -> void: selected.append(binding_id))
	(menu.get_child(1) as Button).pressed.emit()
	runner.check(selected == [&"open"] and target.is_binding_available(&"open"), "view emits selection intent without executing or mutating interaction state")
	menu.set_snapshot(null)
	world_prompt.set_snapshot(null)
	runner.check(not menu.visible and not world_prompt.visible and target.is_binding_available(&"open"), "removing presentation leaves interaction state unchanged")
	target.free()
	root.free()
	runner.check(AISPromptSnapshot.build(null) == null, "snapshot rejects missing target references")

static func _definition(action_id: StringName, label: String) -> AISInteractionDefinition:
	var definition := AISInteractionDefinition.new()
	definition.action_id = action_id
	definition.label = label
	return definition

static func _binding(binding_id: StringName, definition: AISInteractionDefinition) -> AISActionBinding:
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
