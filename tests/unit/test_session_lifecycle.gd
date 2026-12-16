extends RefCounted

static var _cleanup_log: Array[String] = []

static func _cleanup_first() -> AISInteractionResult:
	_cleanup_log.append("first")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func _cleanup_second() -> AISInteractionResult:
	_cleanup_log.append("second")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var target := AISInteractableComponent.new()
	root.add_child(target)
	var actor := AISInteractorComponent.new()
	root.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"session.test"
	definition.label = "Session"
	var binding := AISActionBinding.new()
	binding.binding_id = &"session_test"
	binding.definition = definition
	target.register_binding(binding)
	var context := AISInteractionContext.create(&"session_request", actor, target, binding)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	runner.check(not manager.is_processing(), "empty session manager does not schedule idle frame processing")
	_cleanup_log.clear()
	var started := manager.start_session(context, 2.0)
	runner.check(started.code == &"OK", "session manager starts a validated session")
	var session_id := started.session_id
	var session := manager.get_session(session_id)
	runner.check(session != null and session.state == AISInteractionSession.State.ACTIVE, "session follows requested through active transitions")
	runner.check(manager.is_processing(), "active session enables manager frame processing")
	var script := load("res://tests/unit/test_session_lifecycle.gd")
	session.add_cleanup(Callable(script, "_cleanup_first"))
	session.add_cleanup(Callable(script, "_cleanup_second"))
	var transition_events: Array[int] = []
	session.state_changed.connect(func(_session: AISInteractionSession, _previous: int, state: int) -> void: transition_events.append(state))
	runner.check(manager.suspend_session(session_id).code == &"OK", "active session can suspend")
	runner.check(manager.resume_session(session_id).code == &"OK", "suspended session can resume")
	runner.check(manager.begin_completion(session_id).code == &"OK", "active session can enter completing")
	var finished_events: Array[bool] = []
	manager.session_finished.connect(func(_session: AISInteractionSession, _result: AISInteractionResult) -> void: finished_events.append(true))
	var completed := manager.complete_session(session_id)
	runner.check(completed.code == &"OK" and session.state == AISInteractionSession.State.COMPLETED, "completion transitions to one terminal state")
	runner.check(_cleanup_log == ["second", "first"], "terminal cleanup runs in reverse registration order")
	runner.check(finished_events.size() == 1, "terminal guard emits the finished signal once")
	runner.check(manager.complete_session(session_id).code == &"INVALID_STATE", "terminal guard rejects duplicate finish")
	runner.check(not manager.is_processing(), "manager disables frame processing after its final session terminates")
	runner.check(transition_events.has(AISInteractionSession.State.SUSPENDED) and transition_events.has(AISInteractionSession.State.ACTIVE), "suspend/resume transitions publish state changes")
	var timeout_start := manager.start_session(context, 0.5)
	manager.tick(0.25, 1.0)
	runner.check(manager.get_session(timeout_start.session_id).state == AISInteractionSession.State.ACTIVE, "session timeout does not fire early")
	manager.tick(0.3, 1.3)
	runner.check(manager.get_session(timeout_start.session_id).state == AISInteractionSession.State.FAILED and manager.get_session(timeout_start.session_id).get_terminal_result().code == &"TIMEOUT", "game clock timeout terminates an expired session")
	var realtime_start := manager.start_session(context, 1.0, AISInteractionTypes.ClockPolicy.REALTIME)
	manager.tick(0.0, 10.0)
	manager.tick(0.0, 10.6)
	runner.check(manager.get_session(realtime_start.session_id).state == AISInteractionSession.State.ACTIVE, "real-time clock uses elapsed wall time")
	manager.tick(0.0, 11.1)
	runner.check(manager.get_session(realtime_start.session_id).state == AISInteractionSession.State.FAILED, "real-time clock enforces timeout")
	var reentrant_results: Array[AISInteractionResult] = []
	manager.session_started.connect(func(_session: AISInteractionSession) -> void: reentrant_results.append(manager.start_session(context)))
	var outer_start := manager.start_session(context)
	runner.check(outer_start.code == &"OK" and reentrant_results.size() == 1 and reentrant_results[0].code == &"BUSY", "reentrant session starts are rejected while lifecycle signals dispatch")
	var invalid := AISInteractionSession.new()
	invalid.session_id = &"invalid_state"
	runner.check(invalid.transition(AISInteractionSession.State.COMPLETED).code == &"INVALID_STATE", "transition matrix rejects illegal jumps")
	var paused_timeout := manager.start_session(context, 0.5)
	manager.suspend_session(paused_timeout.session_id)
	manager.tick(2.0, 20.0)
	runner.check(manager.get_session(paused_timeout.session_id).state == AISInteractionSession.State.SUSPENDED, "suspension pauses session timeout clocks")
	manager.resume_session(paused_timeout.session_id)
	manager.tick(0.6, 20.6)
	runner.check(manager.get_session(paused_timeout.session_id).state == AISInteractionSession.State.FAILED, "resumed session timeout clock continues from its remaining duration")
	var guarded := manager.start_session(context)
	var guarded_session := manager.get_session(guarded.session_id)
	guarded_session.set_commit_in_progress(true)
	runner.check(manager.cancel_session(guarded.session_id).code == &"BUSY", "cancellation during commit is rejected")
	guarded_session.set_commit_in_progress(false)
	manager.cancel_session(guarded.session_id)
	var restricted_definition := AISInteractionDefinition.new()
	restricted_definition.action_id = &"restricted.cancel"
	restricted_definition.label = "Restricted"
	restricted_definition.cancellation_policy = AISInteractionTypes.CancellationPolicy.NONE
	var restricted_binding := AISActionBinding.new()
	restricted_binding.binding_id = &"restricted_cancel"
	restricted_binding.definition = restricted_definition
	target.register_binding(restricted_binding)
	var restricted_context := AISInteractionContext.create(&"restricted_cancel_context", actor, target, restricted_binding)
	var restricted_session := manager.start_session(restricted_context)
	runner.check(manager.cancel_session(restricted_session.session_id, &"range_exit").code == &"UNAVAILABLE", "range exit obeys configured cancellation policy")
	runner.check(manager.cancel_session(restricted_session.session_id).code == &"CANCELLED", "explicit user cancellation remains available under trigger policy")
	root.free()
