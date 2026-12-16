extends RefCounted

class CountEffect extends AISInteractionEffect:
	var commits := 0
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		commits += 1
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

class RejectCondition extends AISInteractionCondition:
	func evaluate_in(_evaluation: AISConditionEvaluation) -> AISConditionResult:
		return failure(&"CONDITION_FAILED", "Rejected by fixture.")

class RejectAuthority extends AISInteractionAuthority:
	func validate_request(_context: AISInteractionContext) -> AISInteractionResult:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"UNAUTHORIZED")

static func run(runner: Object) -> void:
	var stage := Node.new()
	runner.root.add_child(stage)
	var target := AISInteractableComponent.new()
	stage.add_child(target)
	var actor := AISInteractorComponent.new()
	stage.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"instant.test"
	definition.label = "Instant"
	definition.maximum_uses = 2
	var effect := CountEffect.new()
	definition.effects = [effect]
	var binding := AISActionBinding.new()
	binding.binding_id = &"instant_test"
	binding.definition = definition
	target.register_binding(binding)
	var executor := AISInstantActionExecutor.new()
	stage.add_child(executor)
	actor.set_request_handler(Callable(executor, "execute"))
	var request := actor.request_interaction(binding, target)
	runner.check(request.code == &"OK" and effect.commits == 1, "accepted instant action commits its effect once")
	runner.check(target.get_binding_runtime_state(binding.binding_id).remaining_uses == 1, "accepted instant action updates runtime use state")
	var duplicate_context := AISInteractionContext.create(&"same_request", actor, target, binding)
	var first := executor.execute(duplicate_context)
	var repeated := executor.execute(duplicate_context)
	runner.check(first.code == &"OK" and repeated.code == &"OK" and effect.commits == 2, "duplicate request ID replays its terminal result without a second commit")
	var rejected_definition := AISInteractionDefinition.new()
	rejected_definition.action_id = &"instant.reject"
	rejected_definition.label = "Rejected"
	var rejected_effect := CountEffect.new()
	rejected_definition.effects = [rejected_effect]
	rejected_definition.conditions = [RejectCondition.new()]
	var rejected_binding := AISActionBinding.new()
	rejected_binding.binding_id = &"instant_reject"
	rejected_binding.definition = rejected_definition
	target.register_binding(rejected_binding)
	var rejected := executor.execute(AISInteractionContext.create(&"rejected_request", actor, target, rejected_binding))
	runner.check(rejected.code == &"CONDITION_FAILED" and rejected_effect.commits == 0, "condition rejection occurs before any effect commit")
	var authority_executor := AISInstantActionExecutor.new()
	authority_executor.authority = RejectAuthority.new()
	stage.add_child(authority_executor)
	var authority_rejected := authority_executor.execute(AISInteractionContext.create(&"authority_request", actor, target, rejected_binding))
	runner.check(authority_rejected.code == &"UNAUTHORIZED" and rejected_effect.commits == 0, "authority rejection occurs before any effect commit")
	stage.free()
