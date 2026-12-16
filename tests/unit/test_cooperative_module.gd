extends RefCounted

static var _commits := 0

static func _commit(_session: AISInteractionSession) -> AISInteractionResult:
	_commits += 1
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var channels := AISInteractionChannelCoordinator.new()
	channels.session_manager = manager
	root.add_child(channels)
	manager.channel_coordinator = channels
	var coordinator := AISCooperativeSessionCoordinator.new()
	coordinator.session_manager = manager
	root.add_child(coordinator)
	var target := AISInteractableComponent.new()
	var first := AISInteractorComponent.new()
	var second := AISInteractorComponent.new()
	root.add_child(target)
	root.add_child(first)
	root.add_child(second)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"cooperative.lift"
	definition.label = "Lift together"
	definition.mode = AISInteractionTypes.InteractionMode.SESSION
	definition.channels = [&"two_hands"]
	var binding := AISActionBinding.new()
	binding.binding_id = &"lift_together"
	binding.definition = definition
	target.register_binding(binding)
	var first_context := AISInteractionContext.create(&"coop_first", first, target, binding)
	var second_context := AISInteractionContext.create(&"coop_second", second, target, binding)
	var started := coordinator.begin(first_context, 2, 10.0)
	var session_id := started.session_id
	var commit_callable := Callable(load("res://tests/unit/test_cooperative_module.gd"), "_commit")
	coordinator.mark_ready(session_id, first)
	_commits = 0
	var blocked_commit := coordinator.commit_if_ready(session_id, commit_callable)
	runner.check(blocked_commit.code == &"UNAVAILABLE" and _commits == 0, "missing participant prevents cooperative commit")
	runner.check(channels.get_channel_owner(&"two_hands") == session_id, "active cooperative session owns its configured channel")
	runner.check(coordinator.join(session_id, second_context).code == &"OK", "second participant joins the same target action")
	coordinator.mark_ready(session_id, second)
	runner.check(coordinator.is_quorum_ready(session_id), "quorum requires every joined participant to become ready")
	var completed := coordinator.commit_if_ready(session_id, commit_callable)
	runner.check(completed.code == &"OK" and _commits == 1, "cooperative commit callback runs once after quorum")
	runner.check(channels.get_channel_owner(&"two_hands") == &"", "terminal session cleanup releases the shared channel token")
	var timed := coordinator.begin(AISInteractionContext.create(&"coop_timeout", first, target, binding), 2, 0.25)
	manager.tick(0.3, 1.0)
	runner.check(manager.get_session(timed.session_id).get_terminal_result().code == &"TIMEOUT", "cooperative session respects manager timeout")
	var lost := coordinator.begin(AISInteractionContext.create(&"coop_lost", first, target, binding), 2, 10.0)
	coordinator.join(lost.session_id, second_context)
	second.queue_free()
	await runner.process_frame
	runner.check(manager.get_session(lost.session_id).get_terminal_result().code == &"PARTICIPANT_LOST", "participant deletion fails the shared cooperative session")
	runner.check(channels.get_channel_owner(&"two_hands") == &"", "participant loss releases cooperative channel reservations")
	root.free()
