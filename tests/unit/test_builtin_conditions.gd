extends RefCounted

class OwnershipStub extends RefCounted:
	var available := true
	func is_available(_context: AISInteractionContext) -> bool:
		return available

static func run(runner: Object) -> void:
	var stage := Node3D.new()
	runner.root.add_child(stage)
	var origin := Marker3D.new()
	stage.add_child(origin)
	var actor := AISInteractorComponent.new()
	actor.detection_origin = origin
	actor.tags = [&"team.blue"]
	actor.capabilities = [&"open"]
	actor.permissions = [&"access"]
	stage.add_child(actor)
	var target_root := Node3D.new()
	target_root.position = Vector3(0.0, 0.0, -2.0)
	stage.add_child(target_root)
	var target := AISInteractableComponent.new()
	target_root.add_child(target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"door.open"
	definition.label = "Open"
	definition.maximum_uses = 2
	var binding := AISActionBinding.new()
	binding.binding_id = &"door_open"
	binding.definition = definition
	runner.check(target.register_binding(binding).code == &"OK", "condition fixture binding registers")
	var context := AISInteractionContext.create(&"condition_check", actor, target, binding, null, null, null, {&"open": true})
	var evaluation := AISConditionEvaluation.new(context)
	var enabled := AISEnabledCondition.new()
	runner.check(evaluation.evaluate(enabled).passed, "enabled condition accepts live enabled participants")
	target.set_enabled(false)
	runner.check(not evaluation.evaluate(enabled).passed, "enabled condition rejects disabled target")
	target.set_enabled(true)
	var range := AISRangeCondition.new()
	range.maximum_distance = 3.0
	runner.check(evaluation.evaluate(range).passed, "range condition accepts a target within its limit")
	range.maximum_distance = 1.0
	runner.check(evaluation.evaluate(range).reason_code == &"OUT_OF_RANGE", "range condition rejects a target beyond its limit")
	var identities := AISIdentityCondition.new()
	identities.identity_set = AISIdentityCondition.IdentitySet.TAGS
	identities.required_ids = [&"team.blue"]
	runner.check(evaluation.evaluate(identities).passed, "tag condition matches an interactor tag")
	identities.identity_set = AISIdentityCondition.IdentitySet.CAPABILITIES
	identities.required_ids = [&"open"]
	runner.check(evaluation.evaluate(identities).passed, "capability condition uses the context snapshot")
	identities.identity_set = AISIdentityCondition.IdentitySet.PERMISSIONS
	identities.required_ids = [&"access"]
	runner.check(evaluation.evaluate(identities).passed, "permission condition matches an interactor permission")
	var availability := AISAvailabilityCondition.new()
	runner.check(evaluation.evaluate(availability).passed, "availability condition accepts a live binding state")
	target.set_binding_enabled(binding.binding_id, false)
	runner.check(evaluation.evaluate(availability).reason_code == &"UNAVAILABLE", "availability condition rejects a disabled binding")
	target.set_binding_enabled(binding.binding_id, true)
	var ownership := AISOwnershipCondition.new()
	var service := OwnershipStub.new()
	ownership.query_service = service
	runner.check(evaluation.evaluate(ownership).passed, "ownership condition delegates to an injected query service")
	service.available = false
	runner.check(evaluation.evaluate(ownership).reason_code == &"OWNERSHIP_UNAVAILABLE", "ownership condition reports unavailable ownership")
	ownership.query_service = null
	runner.check(evaluation.evaluate(ownership).reason_code == &"ADAPTER_UNAVAILABLE", "ownership condition handles a missing service")
	var stale_context := AISInteractionContext.create(&"stale_check", actor, target, binding)
	var stale_eval := AISConditionEvaluation.new(stale_context)
	target.free()
	runner.check(stale_eval.evaluate(enabled).reason_code == &"STALE_REFERENCE", "built-in evaluation rejects stale target references")
	stage.free()
	await _test_line_of_sight(runner)


static func _test_line_of_sight(runner: Object) -> void:
	var stage := Node3D.new()
	runner.root.add_child(stage)
	var origin := Marker3D.new()
	stage.add_child(origin)
	var actor := AISInteractorComponent.new()
	actor.detection_origin = origin
	stage.add_child(actor)
	var target_root := Node3D.new()
	target_root.position = Vector3(0.0, 0.0, -3.0)
	stage.add_child(target_root)
	var target := AISInteractableComponent.new()
	target_root.add_child(target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"sight.test"
	definition.label = "Sight"
	var binding := AISActionBinding.new()
	binding.binding_id = &"sight_test"
	binding.definition = definition
	target.register_binding(binding)
	var body := StaticBody3D.new()
	body.position = Vector3(0.0, 0.0, -3.0)
	stage.add_child(body)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	body.add_child(collision)
	var proxy := AISInteractionColliderProxy.new()
	proxy.collider = body
	proxy.target = target
	stage.add_child(proxy)
	await runner.physics_frame
	await runner.physics_frame
	var context := AISInteractionContext.create(&"los_check", actor, target, binding)
	var condition := AISLineOfSightCondition.new()
	condition.collision_mask = 1
	condition.proxies = [proxy]
	runner.check(AISConditionEvaluation.new(context).evaluate(condition).passed, "line-of-sight condition accepts a mapped target hit")
	var blocker := StaticBody3D.new()
	blocker.position = Vector3(0.0, 0.0, -1.5)
	stage.add_child(blocker)
	var blocker_shape := CollisionShape3D.new()
	blocker_shape.shape = BoxShape3D.new()
	blocker.add_child(blocker_shape)
	await runner.physics_frame
	await runner.physics_frame
	runner.check(AISConditionEvaluation.new(context).evaluate(condition).reason_code == &"OCCLUDED", "line-of-sight condition rejects an unmapped obstacle")
	stage.free()
