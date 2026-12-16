extends RefCounted

static func run(runner: Object) -> void:
	var root := Node3D.new()
	runner.root.add_child(root)
	var owner_target := AISInteractableComponent.new()
	root.add_child(owner_target)
	var waiter_target := AISInteractableComponent.new()
	root.add_child(waiter_target)
	var actor := AISInteractorComponent.new()
	root.add_child(actor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var coordinator := AISOwnershipCoordinator.new()
	coordinator.session_manager = manager
	root.add_child(coordinator)
	manager.ownership_coordinator = coordinator
	var owner_binding := _binding(&"reservation_owner", AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT, 0.0)
	var waiter_binding := _binding(&"reservation_waiter", AISInteractionTypes.ConcurrencyPolicy.SHARED, 0.0)
	owner_target.register_binding(owner_binding)
	waiter_target.register_binding(waiter_binding)
	var owner_context := AISInteractionContext.create(&"reservation_owner_ctx", actor, owner_target, owner_binding)
	var waiter_context := AISInteractionContext.create(&"reservation_waiter_ctx", actor, waiter_target, waiter_binding)
	var owner := manager.start_session(owner_context)
	var waiter := manager.start_session(waiter_context)
	var pending := coordinator.reserve(owner_context, waiter.session_id, AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT, 5.0, 0.0)
	var reservation: AISOwnershipReservation = coordinator.get_reservation(pending.data.reservation_id)
	runner.check(pending.code == &"RESERVATION_PENDING" and reservation != null and not reservation.promoted, "conflicting reservation queues without taking ownership")
	manager.cancel_session(owner.session_id)
	runner.check(reservation.promoted and not reservation.expired and reservation.token_id != &"", "released scope promotes a live queued reservation")
	manager.cancel_session(waiter.session_id)
	var remaining_tokens: Array[Dictionary] = coordinator.get_debug_snapshot().tokens
	var waiter_token_remains := false
	for token: Dictionary in remaining_tokens:
		if token.owner_session_id == waiter.session_id:
			waiter_token_remains = true
	runner.check(coordinator.get_reservation(reservation.reservation_id) == null and not waiter_token_remains, "terminal cleanup removes promoted reservation state and its token")
	var owner_expiring := manager.start_session(owner_context)
	var waiter_expiring := manager.start_session(waiter_context)
	var expiring := coordinator.reserve(owner_context, waiter_expiring.session_id, AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT, 0.5)
	var expired_id: StringName = expiring.data.reservation_id
	var now := float(Time.get_ticks_usec()) / 1000000.0
	coordinator.tick(now + 1.0)
	var expired := coordinator.get_reservation(expired_id)
	runner.check(expired.expired and not expired.promoted, "expired reservation is marked before promotion")
	manager.cancel_session(owner_expiring.session_id)
	coordinator.tick(now + 2.0)
	runner.check(expired.expired and not expired.promoted and expired.token_id == &"", "expired reservation cannot be promoted after release")
	manager.cancel_session(waiter_expiring.session_id)
	var owner_priority_binding := _binding(&"priority_owner", AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT, 1.0)
	owner_target.register_binding(owner_priority_binding)
	var priority_owner := manager.start_session(AISInteractionContext.create(&"priority_owner_ctx", actor, owner_target, owner_priority_binding))
	var priority_waiter := manager.start_session(waiter_context)
	var priority_context := AISInteractionContext.create(&"priority_request_ctx", actor, owner_target, owner_priority_binding)
	var priority_result := coordinator.reserve(priority_context, priority_waiter.session_id, AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT, 5.0, 2.0, true)
	runner.check(priority_result.code == &"OK" and manager.get_session(priority_owner.session_id).state == AISInteractionSession.State.CANCELLED, "higher priority reservation can interrupt a lower priority owner when enabled")
	manager.cancel_session(priority_waiter.session_id)
	var lost_owner := manager.start_session(AISInteractionContext.create(&"participant_loss_ctx", actor, owner_target, owner_priority_binding))
	owner_target.free()
	manager.tick(0.0, now + 3.0)
	runner.check(manager.get_session(lost_owner.session_id).state == AISInteractionSession.State.FAILED, "participant loss terminates the owner session and releases its token")
	root.free()

static func _binding(binding_id: StringName, policy: int, priority: float) -> AISActionBinding:
	var definition := AISInteractionDefinition.new()
	definition.action_id = binding_id
	definition.label = String(binding_id)
	definition.concurrency_policy = policy
	definition.ownership_priority = priority
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
