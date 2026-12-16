extends RefCounted

class AllowDifferentBinding extends AISCustomOwnershipPolicy:
	func allows(existing: AISOwnershipRequest, requested: AISOwnershipRequest) -> bool:
		return existing.binding_id != requested.binding_id

static func run(runner: Object) -> void:
	var root := Node3D.new()
	runner.root.add_child(root)
	var target := AISInteractableComponent.new()
	root.add_child(target)
	var point_a := AISInteractionPoint3D.new()
	point_a.point_id = &"point_a"
	target.add_child(point_a)
	var point_b := AISInteractionPoint3D.new()
	point_b.point_id = &"point_b"
	target.add_child(point_b)
	var actor := AISInteractorComponent.new()
	root.add_child(actor)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var ownership := AISOwnershipCoordinator.new()
	ownership.session_manager = manager
	root.add_child(ownership)
	manager.ownership_coordinator = ownership
	var shared_a := _binding(&"shared_a", AISInteractionTypes.ConcurrencyPolicy.SHARED, 1)
	var shared_b := _binding(&"shared_b", AISInteractionTypes.ConcurrencyPolicy.SHARED, 1)
	target.register_binding(shared_a)
	target.register_binding(shared_b)
	var first := manager.start_session(AISInteractionContext.create(&"owner_shared_1", actor, target, shared_a))
	var second := manager.start_session(AISInteractionContext.create(&"owner_shared_2", actor, target, shared_b))
	runner.check(first.code == &"OK" and second.code == &"OK", "shared policy permits concurrent owners")
	manager.cancel_session(first.session_id)
	manager.cancel_session(second.session_id)
	var object_binding := _binding(&"object_lock", AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT, 1)
	target.register_binding(object_binding)
	var object_owner := manager.start_session(AISInteractionContext.create(&"object_owner", actor, target, object_binding))
	var action_binding := _binding(&"action_lock", AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_ACTION, 1)
	target.register_binding(action_binding)
	var blocked_action := manager.start_session(AISInteractionContext.create(&"action_blocked", actor, target, action_binding))
	runner.check(object_owner.code == &"OK" and blocked_action.code == &"BUSY", "object ownership conflicts with descendant action scopes")
	manager.cancel_session(object_owner.session_id)
	var point_binding := _binding(&"point_lock", AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_POINT, 1)
	point_binding.point_id = point_a.point_id
	target.register_binding(point_binding)
	var point_owner := manager.start_session(AISInteractionContext.create(&"point_owner", actor, target, point_binding, null, point_a))
	var other_point_binding := _binding(&"other_point", AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_POINT, 1)
	other_point_binding.point_id = point_b.point_id
	target.register_binding(other_point_binding)
	var other_point := manager.start_session(AISInteractionContext.create(&"other_point_owner", actor, target, other_point_binding, null, point_b))
	runner.check(point_owner.code == &"OK" and other_point.code == &"OK", "exclusive point scopes on separate points coexist")
	manager.cancel_session(point_owner.session_id)
	manager.cancel_session(other_point.session_id)
	var capacity_binding := _binding(&"capacity_lock", AISInteractionTypes.ConcurrencyPolicy.LIMITED_CAPACITY, 2)
	target.register_binding(capacity_binding)
	var cap_one := manager.start_session(AISInteractionContext.create(&"capacity_1", actor, target, capacity_binding))
	var cap_two := manager.start_session(AISInteractionContext.create(&"capacity_2", actor, target, capacity_binding))
	var cap_three := manager.start_session(AISInteractionContext.create(&"capacity_3", actor, target, capacity_binding))
	runner.check(cap_one.code == &"OK" and cap_two.code == &"OK" and cap_three.code == &"BUSY", "capacity policy admits only its configured number of owners")
	manager.cancel_session(cap_one.session_id)
	manager.cancel_session(cap_two.session_id)
	var custom_binding_a := _binding(&"custom_a", AISInteractionTypes.ConcurrencyPolicy.CUSTOM, 1)
	var custom_binding_b := _binding(&"custom_b", AISInteractionTypes.ConcurrencyPolicy.CUSTOM, 1)
	target.register_binding(custom_binding_a)
	target.register_binding(custom_binding_b)
	ownership.custom_policy = AllowDifferentBinding.new()
	var custom_one := manager.start_session(AISInteractionContext.create(&"custom_1", actor, target, custom_binding_a))
	var custom_two := manager.start_session(AISInteractionContext.create(&"custom_2", actor, target, custom_binding_b))
	runner.check(custom_one.code == &"OK" and custom_two.code == &"OK", "custom policy interface controls ownership conflicts")
	manager.cancel_session(custom_one.session_id)
	manager.cancel_session(custom_two.session_id)
	var atomic_session_a := manager.start_session(AISInteractionContext.create(&"atomic_session_a", actor, target, shared_a))
	var atomic_session_b := manager.start_session(AISInteractionContext.create(&"atomic_session_b", actor, target, shared_b))
	var other_target := AISInteractableComponent.new()
	root.add_child(other_target)
	var request_a := AISOwnershipRequest.new()
	request_a.target_instance_id = other_target.get_instance_id()
	request_a.owner_session_id = atomic_session_a.session_id
	request_a.policy = AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_OBJECT
	var request_b := AISOwnershipRequest.new()
	request_b.target_instance_id = other_target.get_instance_id()
	request_b.owner_session_id = atomic_session_b.session_id
	request_b.policy = AISInteractionTypes.ConcurrencyPolicy.EXCLUSIVE_ACTION
	request_b.binding_id = &"some_action"
	var atomic_requests: Array[AISOwnershipRequest] = [request_a, request_b]
	var count_before: int = ownership.get_debug_snapshot().tokens.size()
	var atomic_result := ownership.acquire_many(atomic_requests)
	runner.check(atomic_result.code == &"BUSY" and ownership.get_debug_snapshot().tokens.size() == count_before, "hierarchical multi-scope acquisition rolls back atomically")
	manager.cancel_session(atomic_session_a.session_id)
	manager.cancel_session(atomic_session_b.session_id)
	runner.check(ownership.is_available(AISInteractionContext.create(&"ownership_free_query", actor, target, shared_a)), "terminal cleanup releases ownership reservations")
	root.free()

static func _binding(binding_id: StringName, policy: int, capacity: int) -> AISActionBinding:
	var definition := AISInteractionDefinition.new()
	definition.action_id = binding_id
	definition.label = String(binding_id)
	definition.concurrency_policy = policy
	definition.capacity = capacity
	var binding := AISActionBinding.new()
	binding.binding_id = binding_id
	binding.definition = definition
	return binding
