extends RefCounted

class FakeMode extends AISInteractionMode:
	func begin(_context: AISInteractionContext) -> AISInteractionResult:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK")

class FakeEffect extends AISInteractionEffect:
	var name := "effect"
	var events: Array[String] = []
	var should_fail := false
	var compensatable := true
	func prepare(_context: AISInteractionContext) -> AISInteractionResult:
		events.append("prepare:" + name)
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		events.append("commit:" + name)
		if should_fail:
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.FAILED, &"ADAPTER_FAILED", "fake failure")
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "committed", {"token": name})
	func is_compensatable() -> bool:
		return compensatable
	func compensate(_context: AISInteractionContext, _commit_result: AISInteractionResult) -> AISInteractionResult:
		events.append("compensate:" + name)
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

class FakeAuthority extends AISInteractionAuthority:
	var allowed := true
	func validate_request(_context: AISInteractionContext) -> AISInteractionResult:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK") if allowed else AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"UNAUTHORIZED")

class FakeCost extends AISInteractionCost:
	var released := false
	func reserve(_context: AISInteractionContext) -> AISInteractionResult:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "reserved", {"reservation": "cost-1"})
	func release(_context: AISInteractionContext, _reservation: AISInteractionResult) -> AISInteractionResult:
		released = true
		return super.release(_context, _reservation)

static func run(runner: Object) -> void:
	var stage := Node.new()
	runner.root.add_child(stage)
	var target := AISInteractableComponent.new()
	stage.add_child(target)
	var actor := AISInteractorComponent.new()
	stage.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"execution.test"
	definition.label = "Execute"
	var binding := AISActionBinding.new()
	binding.binding_id = &"execution_test"
	binding.definition = definition
	target.register_binding(binding)
	var context := AISInteractionContext.create(&"execution_contract", actor, target, binding)
	var mode := FakeMode.new()
	runner.check(mode.validate_definition(definition).code == &"OK" and mode.begin(context).code == &"OK", "host-independent fake mode implements the mode contract")
	var events: Array[String] = []
	var first := FakeEffect.new()
	first.name = "first"
	first.events = events
	var fail := FakeEffect.new()
	fail.name = "fail"
	fail.should_fail = true
	fail.events = events
	var failed := AISInteractionEffectTransaction.execute([first, fail], context)
	runner.check(failed.code == &"EFFECT_COMMIT_FAILED", "failed effect transaction returns a structured commit result")
	runner.check(events == ["prepare:first", "prepare:fail", "commit:first", "commit:fail", "compensate:first"], "transaction prepares first and compensates committed reversible effects in reverse order")
	var irreversible := FakeEffect.new()
	irreversible.name = "irreversible"
	irreversible.compensatable = false
	irreversible.events = events
	events.clear()
	var partial := AISInteractionEffectTransaction.execute([irreversible, fail], context)
	runner.check(partial.code == &"PARTIAL_COMMIT", "irreversible prior commits are reported as partial commits")
	var authority := FakeAuthority.new()
	runner.check(authority.validate_request(context).code == &"OK", "authority hook accepts a validated fake request")
	authority.allowed = false
	runner.check(authority.validate_request(context).code == &"UNAUTHORIZED", "authority hook can reject before execution")
	var cost := FakeCost.new()
	var reservation := cost.reserve(context)
	runner.check(reservation.code == &"OK" and cost.release(context, reservation).code == &"OK" and cost.released, "cost hook supports reservation and explicit release")
	stage.free()
