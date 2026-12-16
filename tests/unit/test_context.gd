extends RefCounted


static func run(runner: Object) -> void:
	_test_creation_and_capabilities(runner)
	_test_snapshots(runner)
	_test_invalid_requests(runner)
	_test_freed_references(runner)


static func _test_creation_and_capabilities(runner: Object) -> void:
	var fixture := _make_fixture()
	var point := Node3D.new()
	fixture.target.add_child(point)
	var context := AISInteractionContext.create(
		&"request-context-1",
		fixture.interactor,
		fixture.target,
		fixture.binding,
		Vector3(1.0, 0.0, 0.0),
		point,
		null,
		{&"can_open": true, "has_key": false}
	)
	runner.check(context.is_valid(), "context with live participants and point validates")
	runner.check(context.has_capability(&"can_open"), "capability snapshot supports positive query")
	runner.check(not context.has_capability(&"has_key"), "capability snapshot supports negative query")
	runner.check(not context.has_capability("bad capability"), "invalid capability query returns false")
	fixture.interactor.free()
	fixture.target.free()
	fixture.owner.free()


static func _test_snapshots(runner: Object) -> void:
	var fixture := _make_fixture()
	var original_input := {"mode_data": [1, 2]}
	var original_capabilities := {"can_open": true}
	var context := AISInteractionContext.create(
		&"request-context-2", fixture.interactor, fixture.target, fixture.binding,
		original_input, null, null, original_capabilities
	)
	original_input["mode_data"].append(3)
	original_capabilities["can_open"] = false
	var first_payload := context.get_input_payload()
	var capability_copy := context.get_capability_snapshot()
	runner.check(
		first_payload.value["mode_data"] == [1, 2] and capability_copy["can_open"],
		"context snapshots mutable input and capability dictionaries"
	)
	first_payload.value["mode_data"].append(4)
	capability_copy["can_open"] = false
	runner.check(
		context.get_input_payload().value["mode_data"] == [1, 2]
		and context.get_capability_snapshot()["can_open"],
		"returned snapshot copies cannot mutate context state"
	)
	fixture.interactor.free()
	fixture.target.free()
	fixture.owner.free()


static func _test_invalid_requests(runner: Object) -> void:
	var fixture := _make_fixture()
	var invalid_id := AISInteractionContext.create("bad id", fixture.interactor, fixture.target, fixture.binding)
	runner.check(
		invalid_id.validate_references().code == &"INVALID_ARGUMENT",
		"malformed request ID is rejected"
	)
	var bad_interactor := AISInteractionContext.create(&"request-context-3", 42, fixture.target, fixture.binding)
	runner.check(
		bad_interactor.validate_references().code == &"INVALID_ARGUMENT",
		"non-Node interactor is rejected as invalid argument"
	)
	var bad_binding := AISInteractionContext.create(&"request-context-4", fixture.interactor, fixture.target, Resource.new())
	runner.check(
		bad_binding.validate_references().code == &"INVALID_ARGUMENT",
		"wrong binding type is rejected"
	)
	var object_input := Node3D.new()
	var bad_input := AISInteractionContext.create(
		&"request-context-5", fixture.interactor, fixture.target, fixture.binding, object_input
	)
	runner.check(
		bad_input.validate_references().code == &"INVALID_ARGUMENT",
		"object reference input payload is rejected"
	)
	object_input.free()
	var bad_capability := AISInteractionContext.create(
		&"request-context-6", fixture.interactor, fixture.target, fixture.binding,
		null, null, null, {"can_open": 1}
	)
	runner.check(
		bad_capability.validate_references().code == &"INVALID_ARGUMENT",
		"capability snapshots require boolean values"
	)
	var bad_point := Node3D.new()
	var detached_point_context := AISInteractionContext.create(
		&"request-context-7", fixture.interactor, fixture.target, fixture.binding, null, bad_point
	)
	runner.check(
		detached_point_context.validate_references().code == &"INVALID_ARGUMENT",
		"point outside target hierarchy is rejected"
	)
	bad_point.free()
	var freed_point := Node3D.new()
	fixture.target.add_child(freed_point)
	var freed_point_context := AISInteractionContext.create(
		&"request-context-10", fixture.interactor, fixture.target, fixture.binding, null, freed_point
	)
	runner.check(freed_point_context.is_valid(), "context accepts a live point in target hierarchy")
	freed_point.free()
	runner.check(
		freed_point_context.validate_references().code == &"STALE_REFERENCE",
		"freed point reference is rejected without dereferencing it"
	)
	fixture.binding.point_id = &""
	fixture.binding.point_id = &"handle"
	runner.check(
		AISInteractionContext.create(
			&"request-context-9", fixture.interactor, fixture.target, fixture.binding
		).validate_references().code == &"INVALID_ARGUMENT",
		"point-scoped binding requires a point reference"
	)
	fixture.interactor.free()
	fixture.target.free()
	fixture.owner.free()


static func _test_freed_references(runner: Object) -> void:
	var fixture := _make_fixture()
	var context := AISInteractionContext.create(
		&"request-context-8", fixture.interactor, fixture.target, fixture.binding
	)
	runner.check(context.is_valid(), "fresh context is valid")
	fixture.interactor.free()
	runner.check(
		context.validate_references().code == &"STALE_REFERENCE",
		"freed interactor invalidates existing context"
	)
	fixture.target.free()
	fixture.owner.free()


static func _make_fixture() -> Dictionary:
	var owner := Node.new()
	var interactor := Node.new()
	var target := Node3D.new()
	owner.add_child(interactor)
	owner.add_child(target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"context.test"
	definition.label = "Context test"
	var binding := AISActionBinding.new()
	binding.binding_id = &"context.test.binding"
	binding.definition = definition
	return {"owner": owner, "interactor": interactor, "target": target, "binding": binding}
