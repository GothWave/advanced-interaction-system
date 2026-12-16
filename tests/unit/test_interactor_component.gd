extends RefCounted


static func run(runner: Object) -> void:
	var interactor := AISInteractorComponent.new()
	var target := AISInteractableComponent.new()
	runner.root.add_child(interactor)
	runner.root.add_child(target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"pickup.collect"
	definition.label = "Collect"
	var binding := AISActionBinding.new()
	binding.binding_id = &"pickup.collect.local"
	binding.definition = definition
	target.register_binding(binding)
	interactor.capabilities = [&"can_collect"]
	runner.check(interactor.validate_configuration().code == &"OK", "non-character interactor needs no camera or input map")
	runner.check(interactor.detection_origin == null, "manual interaction works without a detection origin")
	runner.check(interactor.query_actions(target).size() == 1, "query facade returns target actions")
	runner.check(interactor.query_actions(target).is_empty() == false, "action query does not require selected target")

	var requests: Array = []
	var candidate_events: Array = []
	var target_events: Array = []
	interactor.interaction_requested.connect(func(context: AISInteractionContext, result: AISInteractionResult) -> void: requests.append([context, result]))
	interactor.candidates_changed.connect(func(_source: AISInteractorComponent, candidates: Array[AISInteractionCandidate]) -> void: candidate_events.append(candidates))
	interactor.target_changed.connect(func(_source: AISInteractorComponent, previous: AISInteractableComponent, current: AISInteractableComponent) -> void: target_events.append([previous, current]))
	var unavailable := interactor.request_interaction(binding, target, {"source": "manual"})
	runner.check(unavailable.code == &"UNAVAILABLE", "request without an injected execution service is rejected safely")
	runner.check(requests.size() == 1, "rejected manual request emits request signal")
	var handled_contexts: Array[AISInteractionContext] = []
	var handler := func(context: AISInteractionContext) -> AISInteractionResult:
		handled_contexts.append(context)
		return AISInteractionResult.make(
			AISInteractionTypes.ResultStatus.ACCEPTED,
			&"OK",
			"request handed to service",
			{},
			context.request_id
		)
	runner.check(interactor.set_request_handler(handler).code == &"OK", "single-context request handler installs")
	var accepted := interactor.request_interaction(binding, target, {"source": "manual"})
	runner.check(accepted.status == AISInteractionTypes.ResultStatus.ACCEPTED, "manual request dispatches through injected service")
	runner.check(
		handled_contexts.size() == 1 and handled_contexts[0].interactor == interactor,
		"handler receives validated interactor context without camera state"
	)
	runner.check(requests.size() == 2, "accepted request emits request signal exactly once")
	var object_payload := Node3D.new()
	var invalid_payload_result := interactor.request_interaction(binding, target, object_payload)
	runner.check(invalid_payload_result.code == &"INVALID_ARGUMENT", "malformed request payload is rejected")
	object_payload.free()
	var invalid_handler := func(_context: AISInteractionContext) -> String: return "accepted"
	interactor.set_request_handler(invalid_handler)
	runner.check(
		interactor.request_interaction(binding, target).code == &"INTERNAL_ERROR",
		"handler must return a valid structured result"
	)
	interactor.set_request_handler(handler)
	target.set_enabled(false)
	runner.check(
		interactor.request_interaction(binding, target).code == &"DISABLED",
		"manual request cannot bypass disabled target validation"
	)
	target.set_enabled(true)
	interactor.set_enabled(false)
	runner.check(interactor.query_actions(target).is_empty(), "disabled interactor returns no actions")
	runner.check(
		interactor.request_interaction(binding, target).code == &"DISABLED",
		"disabled interactor rejects manual request"
	)
	interactor.set_enabled(true)

	runner.check(interactor.set_selected_target(target).code == &"OK", "selector can publish a selected target")
	runner.check(interactor.get_selected_target() == target, "selected target query returns current target")
	var candidate := AISInteractionCandidate.new()
	candidate.target = target
	candidate.detector_id = &"test-source"
	runner.check(
		interactor.update_candidate_snapshot([candidate, candidate]).code == &"OK",
		"candidate snapshot accepts and deduplicates target/point candidate"
	)
	runner.check(interactor.query_candidates().size() == 1 and candidate_events.size() == 1, "candidate query returns a fresh deduplicated snapshot")
	interactor.query_candidates().clear()
	runner.check(interactor.query_candidates().size() == 1, "caller cannot mutate stored candidate array")
	interactor.set_enabled(false)
	runner.check(interactor.get_selected_target() == null, "disabling interactor clears selected target")
	runner.check(interactor.query_candidates().is_empty(), "disabling interactor clears candidate snapshot")
	runner.check(candidate_events.size() == 2, "candidate cleanup emits one empty snapshot")
	runner.check(target_events.size() == 2, "selection changes and disable cleanup notify once")
	runner.check(
		interactor.update_interaction(&"missing-session", null).code == &"NOT_FOUND",
		"session facade rejects unknown session before execution services exist"
	)
	interactor.free()
	target.free()

	var invalid_config := AISInteractorComponent.new()
	invalid_config.tags = [&"duplicate", &"duplicate"]
	runner.check(
		invalid_config.validate_configuration().code == &"INVALID_CONFIGURATION",
		"duplicate interactor tags are rejected"
	)
	invalid_config.free()
