extends RefCounted

class CountEffect extends AISInteractionEffect:
	var commits := 0
	var during_commit: Callable
	func commit(_context: AISInteractionContext) -> AISInteractionResult:
		commits += 1
		if during_commit.is_valid():
			var callback := during_commit
			during_commit = Callable()
			callback.call()
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var world := AISInteractionWorld.new()
	var actor := AISInteractorComponent.new()
	actor.persistent_id = &"network_player_1"
	var target := AISInteractableComponent.new()
	root.add_child(world)
	root.add_child(actor)
	root.add_child(target)
	world.register_interactor(actor)
	world.register_interactable(&"network_door", target)
	var effect := CountEffect.new()
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"network.open"
	definition.label = "Network open"
	definition.effects = [effect]
	var binding := AISActionBinding.new()
	binding.binding_id = &"network_open"
	binding.definition = definition
	target.register_binding(binding)
	var executor := AISInstantActionExecutor.new()
	root.add_child(executor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var offline_peer_api: MultiplayerAPI = MultiplayerAPI.create_default_interface()
	offline_peer_api.multiplayer_peer = OfflineMultiplayerPeer.new()
	var adapter := AISNetworkAuthorityAdapter.new()
	adapter.multiplayer_api = offline_peer_api
	adapter.world = world
	adapter.executor = executor
	adapter.session_manager = manager
	var connected := adapter.connect_peer(17, &"network_player_1")
	runner.check(connected.code == &"OK", "server binds a peer only to a registered interactor stable ID")
	runner.check(adapter.validate_request(null).code == &"UNAUTHORIZED", "server authority rejects requests outside authenticated intent dispatch")
	var first := adapter.process_intent(17, 1, &"network_player_1", &"network_door", &"network_open")
	var duplicate := adapter.process_intent(17, 1, &"network_player_1", &"network_door", &"network_open")
	runner.check(first.code == &"OK" and duplicate.code == &"OK" and effect.commits == 1, "stable-ID server intent commits once and replays its cached sequence result")
	runner.check(adapter.process_intent(17, 1, &"network_player_1", &"network_door", &"network_open").code == &"OK", "duplicate sequence remains idempotent")
	runner.check(adapter.process_intent(17, 2, &"forged_player", &"network_door", &"network_open").code == &"UNAUTHORIZED" and effect.commits == 1, "peer cannot forge another interactor stable ID")
	runner.check(adapter.process_intent(17, 1, &"network_player_1", &"network_door", &"network_open").code == &"OK", "cached earlier result remains available after later sequence")
	runner.check(adapter.process_intent(18, 1, &"network_player_1", &"network_door", &"network_open").code == &"UNAUTHORIZED", "unmapped peer cannot submit authoritative intent")
	var fast_delivery := adapter.process_intent(17, 5, &"network_player_1", &"network_door", &"network_open")
	await runner.create_timer(0.01).timeout
	var delayed_delivery := adapter.process_intent(17, 4, &"network_player_1", &"network_door", &"network_open")
	runner.check(fast_delivery.code == &"OK" and delayed_delivery.code == &"CONFLICT" and effect.commits == 2, "delayed reordered intent is rejected after the newer sequence commits")
	var nested_result: Array[AISInteractionResult] = []
	effect.during_commit = func() -> void: nested_result.append(adapter.process_intent(17, 7, &"network_player_1", &"network_door", &"network_open"))
	var concurrent_first := adapter.process_intent(17, 6, &"network_player_1", &"network_door", &"network_open")
	var concurrent_duplicate := adapter.process_intent(17, 6, &"network_player_1", &"network_door", &"network_open")
	runner.check(concurrent_first.code == &"OK" and concurrent_duplicate.code == &"OK" and nested_result.size() == 1 and nested_result[0].code == &"BUSY" and effect.commits == 3, "reentrant concurrent delivery is rejected while the effect commits once")
	var session_definition := AISInteractionDefinition.new()
	session_definition.action_id = &"network.session"
	session_definition.label = "Network session"
	session_definition.mode = AISInteractionTypes.InteractionMode.SESSION
	var session_binding := AISActionBinding.new()
	session_binding.binding_id = &"network_session"
	session_binding.definition = session_definition
	target.register_binding(session_binding)
	var session_start := manager.start_session(AISInteractionContext.create(&"disconnect_cleanup", actor, target, session_binding))
	var disconnect := adapter.disconnect_peer(17)
	runner.check(disconnect.code == &"OK" and manager.get_session(session_start.session_id).get_terminal_result().status == AISInteractionTypes.ResultStatus.CANCELLED, "disconnect clears peer identity and cancels its active sessions")
	runner.check(adapter.process_intent(17, 3, &"network_player_1", &"network_door", &"network_open").code == &"UNAUTHORIZED", "disconnected peer loses authority immediately")
	var reconnected := adapter.connect_peer(17, &"network_player_1")
	var reconnect_result := adapter.process_intent(17, 1, &"network_player_1", &"network_door", &"network_open")
	runner.check(reconnected.code == &"OK" and reconnect_result.code == &"OK" and effect.commits == 4, "reconnect starts a fresh sequence and request-ID generation")
	var offline_adapter := AISNetworkAuthorityAdapter.new()
	runner.check(offline_adapter.process_intent(17, 1, &"network_player_1", &"network_door", &"network_open").code == &"UNAUTHORIZED", "missing server multiplayer authority fails closed")
	root.free()
