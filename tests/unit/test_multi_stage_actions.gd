extends RefCounted

class RecordingEffect extends AISInteractionEffect:
	var events: Array[String] = []
	var label := ""
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		events.append(label)
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

class GateCondition extends AISInteractionCondition:
	var allowed := true
	func evaluate_in(_evaluation: AISConditionEvaluation) -> AISConditionResult:
		return success() if allowed else failure(&"CONDITION_FAILED", "Stage gate is closed.")

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var target := AISInteractableComponent.new()
	root.add_child(target)
	var actor := AISInteractorComponent.new()
	root.add_child(actor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var executor := AISMultiStageExecutor.new()
	executor.session_manager = manager
	root.add_child(executor)
	var definition := _definition()
	var events: Array[String] = []
	var first_effect := RecordingEffect.new()
	first_effect.label = "first"
	first_effect.events = events
	var second_effect := RecordingEffect.new()
	second_effect.label = "second"
	second_effect.events = events
	var first_stage := AISInteractionStage.new()
	first_stage.stage_id = &"prepare"
	first_stage.effects = [first_effect]
	var second_stage := AISInteractionStage.new()
	second_stage.stage_id = &"finish"
	second_stage.effects = [second_effect]
	definition.stages = [first_stage, second_stage]
	var binding := _binding(&"multi_stage", definition)
	target.register_binding(binding)
	var context := AISInteractionContext.create(&"multi_stage_request", actor, target, binding)
	var started := executor.begin(context)
	runner.check(started.code == &"OK", "multi-stage action begins after validating stage definitions")
	runner.check(executor.set_stage_value(started.session_id, &"choice", &"left").code == &"OK", "stage-local state accepts a safe value")
	var returned_state := executor.get_stage_state(started.session_id)
	returned_state.choice = &"mutated"
	runner.check(executor.get_stage_state(started.session_id).choice == &"left", "stage-local state is returned as a defensive copy")
	var advanced := executor.advance(started.session_id)
	runner.check(advanced.status == AISInteractionTypes.ResultStatus.RUNNING and events == ["first"], "stages execute in deterministic definition order")
	runner.check(executor.get_stage_state(started.session_id).is_empty(), "next stage receives an independent local state dictionary")
	var finished := executor.advance(started.session_id)
	runner.check(finished.code == &"OK" and events == ["first", "second"], "final stage commits and completes the session")
	var failing_definition := _definition()
	var first_again := RecordingEffect.new()
	first_again.label = "committed"
	var never_effect := RecordingEffect.new()
	never_effect.label = "must_not_run"
	var gate := GateCondition.new()
	gate.allowed = false
	var stage_a := AISInteractionStage.new()
	stage_a.stage_id = &"stage_a"
	stage_a.effects = [first_again]
	var stage_b := AISInteractionStage.new()
	stage_b.stage_id = &"stage_b"
	stage_b.conditions = [gate]
	stage_b.effects = [never_effect]
	failing_definition.stages = [stage_a, stage_b]
	var failing_binding := _binding(&"stage_failure", failing_definition)
	target.register_binding(failing_binding)
	var failure_start := executor.begin(AISInteractionContext.create(&"stage_failure_request", actor, target, failing_binding))
	var failure := executor.advance(failure_start.session_id)
	runner.check(failure.code == &"PARTIAL_COMMIT" and never_effect.events.is_empty(), "failed next-stage validation stops later effects and reports prior commit")
	root.free()

static func _definition() -> AISInteractionDefinition:
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"multi.action"
	definition.label = "Multi"
	definition.mode = AISInteractionTypes.InteractionMode.CUSTOM
	return definition

static func _binding(binding_id: StringName, definition: AISInteractionDefinition) -> AISActionBinding:
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
