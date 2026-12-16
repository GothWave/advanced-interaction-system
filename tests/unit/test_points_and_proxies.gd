extends RefCounted


static func run(runner: Object) -> void:
	var target := AISInteractableComponent.new()
	runner.root.add_child(target)
	var wrapper := Node3D.new()
	target.add_child(wrapper)
	var left_point := _make_point(&"left-handle")
	var right_point := _make_point(&"right-handle")
	wrapper.add_child(left_point)
	wrapper.add_child(right_point)
	runner.check(left_point.get_interactable() == target, "point finds target through arbitrary hierarchy depth")
	runner.check(left_point.validate_configuration().code == &"OK", "valid point configuration passes")
	var points: Array[AISInteractionPoint3D] = [left_point, right_point]
	runner.check(AISInteractionPoint3D.validate_unique_points(points).code == &"OK", "distinct point IDs validate")
	right_point.point_id = left_point.point_id
	runner.check(
		AISInteractionPoint3D.validate_unique_points(points).code == &"DUPLICATE_ID",
		"duplicate point IDs are rejected"
	)
	right_point.point_id = &"right-handle"
	left_point.priority = NAN
	runner.check(left_point.validate_configuration().code == &"INVALID_CONFIGURATION", "non-finite point priority is rejected")
	left_point.priority = 0.0

	var binding := _make_binding(&"door.open.left", left_point.point_id)
	runner.check(target.register_binding(binding).code == &"OK", "point-scoped action registers")
	var interactor := Node.new()
	runner.root.add_child(interactor)
	var left_context := AISInteractionContext.create(&"point-context-left", interactor, target, binding, null, left_point)
	var right_context := AISInteractionContext.create(&"point-context-right", interactor, target, binding, null, right_point)
	runner.check(target.get_available_actions(left_context).size() == 1, "binding appears at matching point")
	runner.check(target.get_available_actions(right_context).is_empty(), "binding is hidden at a different point")
	var object_context := AISInteractionContext.create(&"point-context-object", interactor, target, binding)
	runner.check(target.get_available_actions(object_context).is_empty(), "point-scoped binding is hidden without a point")

	var collider_a := StaticBody3D.new()
	var collider_b := StaticBody3D.new()
	var collider_c := StaticBody3D.new()
	var unmapped_collider := StaticBody3D.new()
	runner.root.add_child(collider_a)
	runner.root.add_child(collider_b)
	runner.root.add_child(collider_c)
	runner.root.add_child(unmapped_collider)
	var proxy_a := _make_proxy(collider_a, target, left_point)
	var proxy_b := _make_proxy(collider_b, target, left_point)
	var proxy_c := _make_proxy(collider_c, target, right_point)
	var proxies: Array[AISInteractionColliderProxy] = [proxy_a, proxy_b, proxy_c]
	runner.check(proxy_a.validate_configuration().code == &"OK", "explicit collider proxy validates")
	var resolved := AISInteractionColliderProxy.resolve_hit(collider_a, proxies)
	runner.check(
		resolved.is_valid() and resolved.target == target and resolved.point == left_point,
		"physics hit resolves to its explicit target and point"
	)
	runner.check(
		AISInteractionColliderProxy.deduplicate_hits([collider_a, collider_b, collider_c], proxies).size() == 2,
		"multiple colliders deduplicate by target and point"
	)
	runner.check(
		AISInteractionColliderProxy.resolve_hit(unmapped_collider, proxies).result.code == &"NOT_FOUND",
		"unmapped collider reports not found"
	)
	var conflicting_proxy := _make_proxy(collider_a, target, right_point)
	var conflicts: Array[AISInteractionColliderProxy] = [proxy_a, conflicting_proxy]
	runner.check(
		AISInteractionColliderProxy.resolve_hit(collider_a, conflicts).result.code == &"CONFLICT",
		"conflicting mappings for one collider are rejected"
	)
	var stale_point_proxy := _make_proxy(collider_a, target, right_point)
	right_point.free()
	runner.check(
		stale_point_proxy.validate_configuration().code == &"STALE_REFERENCE",
		"freed point invalidates its explicit collider proxy"
	)
	interactor.free()
	proxy_a.free()
	proxy_b.free()
	proxy_c.free()
	conflicting_proxy.free()
	stale_point_proxy.free()
	target.free()
	collider_a.free()
	collider_b.free()
	collider_c.free()
	unmapped_collider.free()


static func _make_point(id: StringName) -> AISInteractionPoint3D:
	var point := AISInteractionPoint3D.new()
	point.point_id = id
	return point


static func _make_binding(id: StringName, point_id: StringName) -> AISActionBinding:
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"door.open"
	definition.label = "Open door"
	var binding := AISActionBinding.new()
	binding.binding_id = id
	binding.point_id = point_id
	binding.definition = definition
	return binding


static func _make_proxy(
	collider: CollisionObject3D,
	target: AISInteractableComponent,
	point: AISInteractionPoint3D
) -> AISInteractionColliderProxy:
	var proxy := AISInteractionColliderProxy.new()
	proxy.collider = collider
	proxy.target = target
	proxy.point = point
	return proxy
