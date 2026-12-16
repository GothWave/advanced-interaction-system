extends RefCounted

class RecordingEffect extends AISInteractionEffect:
	var events: Array[String] = []
	var label := ""
	func prepare(_context: AISInteractionContext) -> AISInteractionResult:
		events.append("prepare:" + label)
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		events.append("commit:" + label)
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static var _chain_service: AISInteractionChainService
static var _chain_target: AISInteractableComponent
static var _chain_binding: AISActionBinding

static func _recursive_chain(child: AISInteractionContext, chain: AISInteractionChainContext) -> AISInteractionResult:
	return _chain_service.submit(child, chain, _chain_target, _chain_binding)

static func run(runner: Object) -> void:
	var stage := Node.new()
	runner.root.add_child(stage)
	var target := AISInteractableComponent.new()
	stage.add_child(target)
	var actor := AISInteractorComponent.new()
	stage.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"effect.compose"
	definition.label = "Compose"
	var binding := AISActionBinding.new()
	binding.binding_id = &"effect_compose"
	binding.definition = definition
	target.register_binding(binding)
	var context := AISInteractionContext.create(&"compose_request", actor, target, binding)
	var events: Array[String] = []
	var one := RecordingEffect.new()
	one.label = "one"
	one.events = events
	var two := RecordingEffect.new()
	two.label = "two"
	two.events = events
	var composite := AISCompositeEffect.new()
	composite.effects = [one, two]
	var result := AISInteractionEffectTransaction.execute([composite], context)
	runner.check(result.code == &"OK" and events == ["prepare:one", "prepare:two", "commit:one", "commit:two"], "composite effect prepares and commits children in declared order")
	var service := AISInteractionChainService.new()
	stage.add_child(service)
	service.handler = Callable(load("res://tests/unit/test_effects_and_chaining.gd"), "_recursive_chain")
	_chain_service = service
	_chain_target = target
	_chain_binding = binding
	var chain_result := service.submit(context, AISInteractionChainContext.new(), target, binding)
	runner.check(chain_result.code == &"CONFLICT", "recursive target/binding chains are rejected before resubmission")
	var bounded := AISInteractionChainContext.new()
	bounded.maximum_depth = 1
	var next := bounded.enter(target, binding)
	var other := _different_binding(target)
	runner.check(next != null and next.depth == 1 and next.enter(target, other) == null, "chain depth and visited IDs bound recursion")
	stage.free()

static func _different_binding(target: AISInteractableComponent) -> AISActionBinding:
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"other.action"
	definition.label = "Other"
	var binding := AISActionBinding.new()
	binding.binding_id = &"other_binding"
	binding.definition = definition
	target.register_binding(binding)
	return binding
