extends RefCounted


static func run(runner: Object) -> void:
	var component := AISInteractableComponent.new()
	var interactor := Node.new()
	runner.root.add_child(component)
	runner.root.add_child(interactor)
	var changed_snapshots: Array = []
	component.actions_changed.connect(func(_target: AISInteractableComponent, ids: Array[StringName]) -> void: changed_snapshots.append(ids))
	var binding := _make_binding(&"terminal.open")
	runner.check(component.register_binding(binding).code == &"OK", "valid binding registers")
	runner.check(component.register_binding(binding).code == &"DUPLICATE_ID", "duplicate binding registration is rejected")
	runner.check(changed_snapshots.size() == 1, "registration emits one action-change signal")
	var context := AISInteractionContext.create(&"component-request-1", interactor, component, binding)
	var available := component.get_available_actions(context)
	runner.check(available.size() == 1 and available[0] == binding, "query returns an available binding snapshot")
	available.clear()
	runner.check(component.get_available_actions(context).size() == 1, "mutating query snapshot cannot remove a binding")
	runner.check(component.set_binding_enabled(binding.binding_id, false).code == &"OK", "binding can be disabled")
	runner.check(component.get_available_actions(context).is_empty(), "disabled binding is not available")
	runner.check(component.set_binding_enabled(binding.binding_id, true).code == &"OK", "binding can be re-enabled")
	runner.check(component.set_enabled(false).code == &"OK", "target can be disabled")
	runner.check(component.get_available_actions(context).is_empty(), "disabled target exposes no actions")
	runner.check(component.set_enabled(true).code == &"OK", "target can be re-enabled")
	runner.check(component.get_available_actions(context).size() == 1, "enabled target exposes binding again")
	runner.check(component.remove_binding(binding.binding_id).code == &"OK", "registered binding can be removed")
	runner.check(component.get_available_actions(context).is_empty(), "removed binding is not returned")
	runner.check(component.remove_binding(binding.binding_id).code == &"NOT_FOUND", "unknown binding removal reports not found")
	runner.check(changed_snapshots.size() == 6, "each registry or availability mutation emits one change signal")
	component.free()
	interactor.free()

	var invalid_component := AISInteractableComponent.new()
	runner.root.add_child(invalid_component)
	runner.check(
		invalid_component.register_binding(AISActionBinding.new()).code == &"INVALID_CONFIGURATION",
		"invalid configuration is rejected before registration"
	)
	runner.check(
		invalid_component.set_binding_enabled(&"missing", true).code == &"NOT_FOUND",
		"unknown binding enable request reports not found"
	)
	invalid_component.free()


static func _make_binding(binding_id: StringName) -> AISActionBinding:
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"terminal.open"
	definition.label = "Open terminal"
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
