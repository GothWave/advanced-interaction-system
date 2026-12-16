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
	var executor := AISProgressActionExecutor.new()
	executor.session_manager = manager
	root.add_child(executor)
	var hold_definition := _definition(&"hold", AISInteractionTypes.InteractionMode.HOLD)
	hold_definition.duration_seconds = 1.0
	var hold_effect := CountEffect.new()
	hold_definition.effects = [hold_effect]
	var hold_binding := _binding(&"hold_binding", hold_definition)
	target.register_binding(hold_binding)
	var hold_context := AISInteractionContext.create(&"hold_request", actor, target, hold_binding)
	var hold_start := executor.begin(hold_context)
	var hold_id := hold_start.session_id
	runner.check(hold_start.code == &"OK", "hold action begins a session")
	executor.update_input(hold_id, true, 0.4)
	var paused_session := manager.get_session(hold_id)
	manager.suspend_session(hold_id)
	runner.check(executor.update_input(hold_id, true, 0.4).code == &"INVALID_STATE" and is_equal_approx(paused_session.progress, 0.4), "suspended hold does not advance progress")
	manager.resume_session(hold_id)
	var completed := executor.update_input(hold_id, true, 0.6)
	runner.check(completed.code == &"OK" and hold_effect.commits == 1, "hold completes and commits once at its duration")
	var reset_definition := _definition(&"reset", AISInteractionTypes.InteractionMode.HOLD)
	reset_definition.duration_seconds = 1.0
	reset_definition.progress_policy = AISInteractionDefinition.ProgressPolicy.RESET
	var reset_binding := _binding(&"reset_binding", reset_definition)
	target.register_binding(reset_binding)
	var reset_start := executor.begin(AISInteractionContext.create(&"reset_request", actor, target, reset_binding))
	executor.update_input(reset_start.session_id, true, 0.3)
	executor.update_input(reset_start.session_id, false, 0.0)
	runner.check(is_zero_approx(target.get_retained_progress(reset_binding.binding_id)), "reset policy clears unfinished hold progress")
	var retain_definition := _definition(&"retain", AISInteractionTypes.InteractionMode.HOLD)
	retain_definition.duration_seconds = 1.0
	retain_definition.progress_policy = AISInteractionDefinition.ProgressPolicy.RETAIN
	var retain_binding := _binding(&"retain_binding", retain_definition)
	target.register_binding(retain_binding)
	var retain_start := executor.begin(AISInteractionContext.create(&"retain_request", actor, target, retain_binding))
	executor.update_input(retain_start.session_id, true, 0.4)
	executor.update_input(retain_start.session_id, false, 0.0)
	var retained_start := executor.begin(AISInteractionContext.create(&"retain_again", actor, target, retain_binding))
	runner.check(is_equal_approx(manager.get_session(retained_start.session_id).progress, 0.4), "retain policy restores unfinished hold progress")
	executor.release_session(retained_start.session_id)
	var decay_definition := _definition(&"decay", AISInteractionTypes.InteractionMode.HOLD)
	decay_definition.duration_seconds = 1.0
	decay_definition.progress_policy = AISInteractionDefinition.ProgressPolicy.DECAY
	decay_definition.progress_decay_seconds = 4.0
	var decay_binding := _binding(&"decay_binding", decay_definition)
	target.register_binding(decay_binding)
	target.set_retained_progress(decay_binding.binding_id, 0.8)
	var decay_state: AISBindingRuntimeState = target._runtime_state_by_id[decay_binding.binding_id]
	decay_state.retained_progress_timestamp = float(Time.get_ticks_msec()) / 1000.0 - 2.0
	runner.check(is_equal_approx(target.get_retained_progress(decay_binding.binding_id), 0.4), "decay policy decreases retained progress by elapsed time")
	var repeated_definition := _definition(&"repeat", AISInteractionTypes.InteractionMode.REPEATED)
	repeated_definition.repeat_count = 2
	var repeated_effect := CountEffect.new()
	repeated_definition.effects = [repeated_effect]
	var repeated_binding := _binding(&"repeated_binding", repeated_definition)
	target.register_binding(repeated_binding)
	var repeated_start := executor.begin(AISInteractionContext.create(&"repeat_request", actor, target, repeated_binding))
	var repeated_id := repeated_start.session_id
	executor.update_input(repeated_id, true, 0.0)
	executor.update_input(repeated_id, true, 0.0)
	runner.check(manager.get_session(repeated_id).count == 1 and repeated_effect.commits == 0, "held input does not count duplicate repeated edges")
	executor.update_input(repeated_id, false, 0.0)
	var repeated_result := executor.update_input(repeated_id, true, 0.0)
	runner.check(repeated_result.code == &"OK" and repeated_effect.commits == 1, "second valid press edge completes repeated action once")
	root.free()

static func _definition(action_id: StringName, mode: int) -> AISInteractionDefinition:
	var definition := AISInteractionDefinition.new()
	definition.action_id = action_id
	definition.label = String(action_id)
	definition.mode = mode
	return definition

static func _binding(binding_id: StringName, definition: AISInteractionDefinition) -> AISActionBinding:
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
