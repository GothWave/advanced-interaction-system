extends RefCounted

class StubDetector extends AISInteractionDetector:
	var output: Array[AISInteractionCandidate] = []
	var calls := 0

	func collect_candidates(_interactor: AISInteractorComponent) -> Array[AISInteractionCandidate]:
		calls += 1
		return output


static func run(runner: Object) -> void:
	_test_origin_and_schedule(runner)
	_test_deduplication_and_snapshots(runner)
	_test_invalid_detector_output(runner)
	_test_builtin_detectors(runner)
	await _test_physics_detectors(runner)


static func _test_origin_and_schedule(runner: Object) -> void:
	var interactor := AISInteractorComponent.new()
	var detector := StubDetector.new()
	detector.detector_id = &"origin-detector"
	var target := AISInteractableComponent.new()
	var candidate := _make_candidate(target, detector.detector_id)
	detector.output = [candidate]
	interactor.detectors = [detector]
	interactor.detection_interval = 0.1
	runner.root.add_child(target)
	runner.root.add_child(interactor)
	runner.check(
		interactor.refresh_candidates().code == &"INVALID_CONFIGURATION",
		"origin-dependent detector fails safely without explicit origin"
	)
	var origin := Marker3D.new()
	interactor.add_child(origin)
	interactor.detection_origin = origin
	runner.check(interactor.refresh_candidates().code == &"OK", "explicit origin enables detector contract")
	detector.calls = 0
	interactor._physics_process(0.06)
	runner.check(detector.calls == 0, "detectors do not update before configured interval")
	interactor._physics_process(0.05)
	runner.check(detector.calls == 1, "detectors update at physics-tick interval")
	runner.check(interactor.validate_configuration().code == &"OK", "detector and origin configuration validates")
	interactor.free()
	target.free()

	var no_origin := AISInteractorComponent.new()
	var manual_detector := StubDetector.new()
	manual_detector.detector_id = &"manual-detector"
	manual_detector.requires_origin = false
	no_origin.detectors = [manual_detector]
	runner.root.add_child(no_origin)
	runner.check(no_origin.validate_configuration().code == &"OK", "manual detector contract does not require an origin")
	no_origin.free()


static func _test_deduplication_and_snapshots(runner: Object) -> void:
	var interactor := AISInteractorComponent.new()
	var first_detector := StubDetector.new()
	first_detector.detector_id = &"ray"
	first_detector.requires_origin = false
	var second_detector := StubDetector.new()
	second_detector.detector_id = &"proximity"
	second_detector.requires_origin = false
	var target := AISInteractableComponent.new()
	runner.root.add_child(target)
	first_detector.output = [_make_candidate(target, first_detector.detector_id)]
	var stronger := _make_candidate(target, second_detector.detector_id)
	stronger.direct_hit = true
	stronger.priority = 8.0
	second_detector.output = [stronger]
	interactor.detectors = [first_detector, second_detector]
	runner.root.add_child(interactor)
	runner.check(interactor.refresh_candidates().code == &"OK", "custom detector results aggregate")
	var snapshots := interactor.query_candidates()
	runner.check(snapshots.size() == 1, "duplicate target/point candidates collapse")
	runner.check(
		snapshots[0].source_detector_ids == [&"ray", &"proximity"] and snapshots[0].direct_hit and snapshots[0].priority == 8.0,
		"deduplicated candidate retains all provenance and strongest direct-hit/priority data"
	)
	snapshots[0].distance = 99.0
	runner.check(interactor.query_candidates()[0].distance == 2.0, "candidate query returns defensive object snapshots")
	first_detector.output[0].distance = 42.0
	runner.check(interactor.query_candidates()[0].distance == 2.0, "detector-owned candidate mutation cannot alter interactor snapshot")
	var point := AISInteractionPoint3D.new()
	point.point_id = &"candidate-point"
	target.add_child(point)
	var point_candidate := _make_candidate(target, first_detector.detector_id)
	point_candidate.point = point
	runner.check(point_candidate.is_valid(), "candidate accepts point under its target")
	point.free()
	runner.check(not point_candidate.is_valid(), "freed candidate point invalidates its snapshot")
	interactor.free()
	target.free()


static func _test_invalid_detector_output(runner: Object) -> void:
	var interactor := AISInteractorComponent.new()
	var detector := StubDetector.new()
	detector.detector_id = &"malformed"
	detector.requires_origin = false
	var target := AISInteractableComponent.new()
	runner.root.add_child(target)
	runner.root.add_child(interactor)
	var failed_events: Array = []
	interactor.detection_failed.connect(func(_source: AISInteractorComponent, id: StringName, result: AISInteractionResult) -> void: failed_events.append([id, result]))
	var malformed := _make_candidate(target, detector.detector_id)
	malformed.angle_degrees = 181.0
	detector.output = [malformed]
	interactor.detectors = [detector]
	runner.check(interactor.refresh_candidates().code == &"INVALID_ARGUMENT", "malformed candidate is rejected")
	runner.check(failed_events.size() == 1, "malformed detector output emits actionable failure")
	var wrong_source := _make_candidate(target, &"another-detector")
	detector.output = [wrong_source]
	runner.check(interactor.refresh_candidates().code == &"INVALID_ARGUMENT", "candidate provenance must match detector")
	detector.output = [_make_candidate(target, detector.detector_id), _make_candidate(target, detector.detector_id)]
	detector.maximum_candidates = 1
	runner.check(interactor.refresh_candidates().code == &"CAPACITY_EXCEEDED", "detector output limit is enforced")
	detector.enabled = false
	runner.check(interactor.refresh_candidates().code == &"OK", "disabled detectors are skipped")
	interactor.free()
	target.free()
	var duplicate_interactor := AISInteractorComponent.new()
	var first := StubDetector.new()
	var second := StubDetector.new()
	first.detector_id = &"duplicate_source"
	second.detector_id = &"duplicate_source"
	first.requires_origin = false
	second.requires_origin = false
	duplicate_interactor.detectors = [first, second]
	runner.check(
		duplicate_interactor.validate_configuration().code == &"DUPLICATE_ID",
		"duplicate detector IDs are rejected"
	)
	duplicate_interactor.free()


static func _test_builtin_detectors(runner: Object) -> void:
	var stage := Node3D.new()
	runner.root.add_child(stage)
	var origin := Marker3D.new()
	stage.add_child(origin)
	var target_root := Node3D.new()
	target_root.position = Vector3(0.0, 0.0, -2.0)
	stage.add_child(target_root)
	var target := AISInteractableComponent.new()
	target_root.add_child(target)
	var interactor := AISInteractorComponent.new()
	interactor.detection_origin = origin
	stage.add_child(interactor)
	var proximity := AISProximityDetector.new()
	proximity.detector_id = &"nearby"
	proximity.targets = [target]
	proximity.maximum_distance = 3.0
	var candidates := proximity.collect_candidates(interactor)
	runner.check(candidates.size() == 1 and is_equal_approx(candidates[0].distance, 2.0), "proximity detector measures explicitly supplied targets")
	var cone := AISConeDetector.new()
	cone.detector_id = &"cone"
	cone.targets = [target]
	cone.maximum_distance = 3.0
	cone.half_angle_degrees = 10.0
	runner.check(cone.collect_candidates(interactor).size() == 1, "cone detector applies its angular filter")
	var manual := AISManualDetector.new()
	manual.detector_id = &"manual"
	manual.targets = [target]
	runner.check(manual.collect_candidates(interactor).size() == 1, "manual detector accepts explicitly supplied targets")
	var cursor := AISCursorDetector.new()
	cursor.detector_id = &"cursor"
	runner.check(cursor.validate_for(interactor).code == &"ADAPTER_UNAVAILABLE", "cursor detector reports a missing camera safely")
	var composite := AISCompositeDetector.new()
	composite.detector_id = &"composite"
	composite.detectors = [manual, proximity]
	var merged := composite.collect_candidates(interactor)
	runner.check(merged.size() == 1 and merged[0].source_detector_ids.size() == 2, "composite detector merges and deduplicates child results")
	interactor.free()
	stage.free()


static func _test_physics_detectors(runner: Object) -> void:
	var stage := Node3D.new()
	runner.root.add_child(stage)
	var origin := Marker3D.new()
	stage.add_child(origin)
	var target_root := Node3D.new()
	target_root.position = Vector3(0.0, 0.0, -2.0)
	stage.add_child(target_root)
	var target := AISInteractableComponent.new()
	target_root.add_child(target)
	var body := StaticBody3D.new()
	body.position = Vector3(0.0, 0.0, -2.0)
	stage.add_child(body)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE
	collision.shape = box
	body.add_child(collision)
	var proxy := AISInteractionColliderProxy.new()
	proxy.collider = body
	proxy.target = target
	stage.add_child(proxy)
	await runner.physics_frame
	await runner.physics_frame
	var interactor := AISInteractorComponent.new()
	interactor.detection_origin = origin
	stage.add_child(interactor)
	var ray := AISRayDetector.new()
	ray.detector_id = &"ray_hit"
	ray.cast_distance = 4.0
	ray.collision_mask = 1
	ray.proxies = [proxy]
	var ray_candidates := ray.collect_candidates(interactor)
	runner.check(ray_candidates.size() == 1 and ray_candidates[0].target == target and ray_candidates[0].direct_hit, "ray detector resolves physics hits through explicit proxy")
	ray.cast_distance = 1.0
	runner.check(ray.collect_candidates(interactor).is_empty(), "ray detector respects configured range")
	ray.cast_distance = 4.0
	ray.collision_mask = 2
	runner.check(ray.collect_candidates(interactor).is_empty(), "ray detector respects collision masks")
	ray.collision_mask = 1
	var blocker := StaticBody3D.new()
	blocker.position = Vector3(0.0, 0.0, -1.0)
	stage.add_child(blocker)
	var blocker_shape := CollisionShape3D.new()
	blocker_shape.shape = BoxShape3D.new()
	blocker.add_child(blocker_shape)
	await runner.physics_frame
	await runner.physics_frame
	runner.check(ray.collect_candidates(interactor).is_empty(), "unmapped physics obstacle occludes the candidate")
	blocker.free()
	await runner.physics_frame
	await runner.physics_frame
	var shape_detector := AISShapeDetector.new()
	shape_detector.detector_id = &"shape_hit"
	shape_detector.shape = SphereShape3D.new()
	shape_detector.shape.radius = 1.0
	shape_detector.local_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -2.0))
	shape_detector.collision_mask = 1
	shape_detector.proxies = [proxy]
	runner.check(shape_detector.collect_candidates(interactor).size() == 1, "shape detector resolves overlapping physics hits")
	stage.free()


static func _make_candidate(target: AISInteractableComponent, detector_id: StringName) -> AISInteractionCandidate:
	var candidate := AISInteractionCandidate.new()
	candidate.target = target
	candidate.detector_id = detector_id
	candidate.distance = 2.0
	candidate.angle_degrees = 45.0
	candidate.priority = 1.0
	return candidate
