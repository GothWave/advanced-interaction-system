extends RefCounted

class FailedEffect extends AISInteractionEffect:
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.FAILED, &"ADAPTER_FAILED", "fixture failure")

static func run(runner: Object) -> void:
	var stage := Node.new()
	runner.root.add_child(stage)
	var target := AISInteractableComponent.new()
	stage.add_child(target)
	var actor := AISInteractorComponent.new()
	stage.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"uses.shared"
	definition.label = "Shared"
	definition.maximum_uses = 2
	definition.cooldown_seconds = 0.2
	definition.clock_policy = AISInteractionTypes.ClockPolicy.GAME_SCALED
	var first := _binding(&"first_use", definition)
	var second := _binding(&"second_use", definition)
	target.register_binding(first)
	target.register_binding(second)
	target.commit_binding_use(first.binding_id)
	var first_state := target.get_binding_runtime_state(first.binding_id)
	var second_state := target.get_binding_runtime_state(second.binding_id)
	runner.check(first_state.remaining_uses == 1 and second_state.remaining_uses == 2, "use counters remain isolated per binding sharing one definition")
	runner.check(definition.maximum_uses == 2, "runtime usage never mutates the shared definition")
	runner.check(not target.is_binding_available(first.binding_id), "game-scaled cooldown blocks the used binding")
	target._process(0.1)
	runner.check(not target.is_binding_available(first.binding_id), "game-scaled cooldown decreases by processed game time")
	target._process(0.11)
	runner.check(target.is_binding_available(first.binding_id), "game-scaled cooldown expires after its declared duration")
	var realtime_definition := AISInteractionDefinition.new()
	realtime_definition.action_id = &"uses.realtime"
	realtime_definition.label = "Realtime"
	realtime_definition.clock_policy = AISInteractionTypes.ClockPolicy.REALTIME
	realtime_definition.cooldown_seconds = 5.0
	var realtime_binding := _binding(&"realtime_use", realtime_definition)
	target.register_binding(realtime_binding)
	target.commit_binding_use(realtime_binding.binding_id)
	var realtime_state: AISBindingRuntimeState = target._runtime_state_by_id[realtime_binding.binding_id]
	runner.check(realtime_state.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.REALTIME and not target.is_binding_available(realtime_binding.binding_id), "realtime policy uses a monotonic deadline")
	realtime_state.cooldown_deadline = float(Time.get_ticks_msec()) / 1000.0 - 1.0
	runner.check(target.is_binding_available(realtime_binding.binding_id), "realtime cooldown becomes available after deadline")
	var failing_definition := AISInteractionDefinition.new()
	failing_definition.action_id = &"uses.failed"
	failing_definition.label = "Failed"
	failing_definition.maximum_uses = 2
	failing_definition.effects = [FailedEffect.new()]
	var failed_binding := _binding(&"failed_use", failing_definition)
	target.register_binding(failed_binding)
	var executor := AISInstantActionExecutor.new()
	stage.add_child(executor)
	var failure := executor.execute(AISInteractionContext.create(&"failed_use_request", actor, target, failed_binding))
	runner.check(failure.code == &"EFFECT_COMMIT_FAILED" and target.get_binding_runtime_state(failed_binding.binding_id).remaining_uses == 2, "failed action does not consume use counters")
	stage.free()

static func _binding(binding_id: StringName, definition: AISInteractionDefinition) -> AISActionBinding:
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
