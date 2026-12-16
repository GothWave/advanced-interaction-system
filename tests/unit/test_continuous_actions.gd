extends RefCounted

class CountEffect extends AISInteractionEffect:
	var commits := 0
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		commits += 1
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var target := AISInteractableComponent.new()
	root.add_child(target)
	var actor := AISInteractorComponent.new()
	root.add_child(actor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var executor := AISContinuousActionExecutor.new()
	executor.session_manager = manager
	root.add_child(executor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"continuous.vector"
	definition.label = "Continuous"
	definition.mode = AISInteractionTypes.InteractionMode.CONTINUOUS
	definition.continuous_minimum = Vector3(-1.0, 0.0, 0.0)
	definition.continuous_maximum = Vector3(1.0, 2.0, 3.0)
	var effect := CountEffect.new()
	definition.effects = [effect]
	var binding := _binding(&"continuous_vector", definition)
	target.register_binding(binding)
	var context := AISInteractionContext.create(&"continuous_request", actor, target, binding)
	var started := executor.begin(context)
	runner.check(started.code == &"OK", "continuous action begins a managed session")
	var session := manager.get_session(started.session_id)
	var accepted := executor.update_input(started.session_id, Vector3(0.5, 1.0, 2.0))
	runner.check(accepted.code == &"OK" and session.latest_input == Vector3(0.5, 1.0, 2.0), "continuous action accepts a bounded typed vector update")
	runner.check(executor.update_input(started.session_id, Vector2.ONE).code == &"INVALID_ARGUMENT", "continuous action rejects a mismatched input type")
	runner.check(executor.update_input(started.session_id, Vector3(2.0, 1.0, 2.0)).code == &"INVALID_ARGUMENT", "continuous action rejects values outside bounds")
	runner.check(effect.commits == 0, "continuous action does not commit before explicit completion")
	var completed := executor.complete(started.session_id)
	runner.check(completed.code == &"OK" and effect.commits == 1, "explicit completion commits effects once")
	runner.check(executor.update_input(started.session_id, Vector3.ZERO).code == &"INVALID_STATE", "completed continuous action rejects further updates")
	var cancelled_start := executor.begin(AISInteractionContext.create(&"continuous_cancel", actor, target, binding))
	runner.check(executor.cancel(cancelled_start.session_id).code == &"CANCELLED", "continuous action supports explicit cancellation")
	runner.check(executor.update_input(cancelled_start.session_id, Vector3.ZERO).code == &"INVALID_STATE", "cancelled continuous action stops accepting updates")
	var removed_target := AISInteractableComponent.new()
	root.add_child(removed_target)
	var removed_binding := _binding(&"continuous_removed", definition)
	removed_target.register_binding(removed_binding)
	var removed_context := AISInteractionContext.create(&"continuous_removed_request", actor, removed_target, removed_binding)
	var removed_start := executor.begin(removed_context)
	removed_target.free()
	manager.tick(0.0, 0.0)
	runner.check(manager.get_session(removed_start.session_id).state == AISInteractionSession.State.FAILED, "continuous session terminates when a participant is deleted")
	root.free()

static func _binding(binding_id: StringName, definition: AISInteractionDefinition) -> AISActionBinding:
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
