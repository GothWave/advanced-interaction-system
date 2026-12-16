extends RefCounted

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var monitor := AISInteractionDebugMonitor.new()
	root.add_child(monitor)
	var target := AISInteractableComponent.new()
	var actor := AISInteractorComponent.new()
	root.add_child(target)
	root.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"debug.inspect"
	definition.label = "Debug"
	definition.mode = AISInteractionTypes.InteractionMode.SESSION
	definition.concurrency_policy = AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT
	var binding := AISActionBinding.new()
	binding.binding_id = &"debug_action"
	binding.definition = definition
	target.register_binding(binding)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var ownership := AISOwnershipCoordinator.new()
	ownership.session_manager = manager
	root.add_child(ownership)
	manager.ownership_coordinator = ownership
	var context := AISInteractionContext.create(&"debug_session", actor, target, binding)
	var started := manager.start_session(context)
	var queued := ownership.reserve(context, started.session_id, AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT, 10.0)
	var candidate := AISInteractionCandidate.new()
	candidate.target = target
	candidate.target_id = &"debug_target"
	candidate.detector_id = &"debug_detector"
	candidate.distance = 1.0
	candidate.angle_degrees = 15.0
	var selector := AISInteractionSelector.new()
	var failure := AISConditionResult.new()
	failure.passed = false
	failure.reason_code = &"CONDITION_FAILED"
	failure.message = "Door is locked."
	var disabled_rows := monitor.inspect_candidates([candidate], selector, {candidate.deduplication_key(): failure})
	runner.check(disabled_rows.is_empty() and not monitor.log_event(&"info", "hidden"), "disabled debug monitor collects and logs nothing")
	monitor.enabled = true
	var rows := monitor.inspect_candidates([candidate], selector, {candidate.deduplication_key(): failure})
	runner.check(rows.size() == 1 and rows[0].score >= 0.0 and rows[0].failed_conditions.size() == 1, "debug candidate snapshot exposes selector scores and failed conditions")
	runner.check(monitor.inspect_sessions(manager).size() == 1, "debug monitor snapshots active session state")
	var ownership_view := monitor.inspect_ownership(ownership)
	runner.check(ownership_view.tokens.size() == 1 and ownership_view.tokens[0].owner_session_id == started.session_id, "debug monitor inspects ownership tokens through safe snapshots")
	runner.check(queued.code == &"RESERVATION_PENDING" and ownership_view.reservations.size() == 1, "debug monitor also exposes queued ownership reservations")
	var logs: Array[StringName] = []
	monitor.diagnostic_logged.connect(func(level: StringName, _message: String, _data: Dictionary) -> void: logs.append(level))
	monitor.logging_enabled = true
	monitor.maximum_logs_per_minute = 1
	runner.check(monitor.log_event(&"info", "one", {"session": started.session_id}), "opt-in diagnostic log emits a structured event")
	runner.check(not monitor.log_event(&"info", "two") and logs == [&"info"], "diagnostic logging rate limit prevents spam")
	manager.cancel_session(started.session_id)
	var cleared_ownership := monitor.inspect_ownership(ownership)
	runner.check(cleared_ownership.tokens.is_empty() and cleared_ownership.reservations.is_empty(), "terminal session releases ownership and reservation state")
	root.free()
