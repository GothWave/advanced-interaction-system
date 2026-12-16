extends SceneTree

const IDLE_OBJECT_COUNT := 10000
const POINT_COUNT := 20000
const INTERACTOR_COUNT := 100
const CANDIDATE_COUNT := 200
const SAMPLE_COUNT := 120

var _root: Node3D

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_root = Node3D.new()
	_root.name = "AISBenchmarkRoot"
	root.add_child(_root)
	var start_usec := Time.get_ticks_usec()
	var idle_targets: Array[AISInteractableComponent] = []
	for index: int in range(IDLE_OBJECT_COUNT):
		var object_node := Node3D.new()
		var target := AISInteractableComponent.new()
		object_node.add_child(target)
		_root.add_child(object_node)
		idle_targets.append(target)
	var idle_setup_ms := _elapsed_msec(start_usec)
	var point_parent := Node3D.new()
	var point_target := AISInteractableComponent.new()
	point_parent.add_child(point_target)
	_root.add_child(point_parent)
	start_usec = Time.get_ticks_usec()
	for index: int in range(POINT_COUNT):
		var point := AISInteractionPoint3D.new()
		point.point_id = StringName("bench_point_%05d" % index)
		point_parent.add_child(point)
	var point_setup_ms := _elapsed_msec(start_usec)
	var actor_node := Node3D.new()
	_root.add_child(actor_node)
	var action_definition := AISInteractionDefinition.new()
	action_definition.action_id = &"benchmark.session"
	action_definition.label = "Benchmark Session"
	action_definition.mode = AISInteractionTypes.InteractionMode.SESSION
	var binding := AISActionBinding.new()
	binding.binding_id = &"benchmark_binding"
	binding.definition = action_definition
	point_target.register_binding(binding)
	var actors: Array[AISInteractorComponent] = []
	for index: int in range(INTERACTOR_COUNT):
		var actor := AISInteractorComponent.new()
		actor.name = "BenchmarkInteractor_%03d" % index
		_root.add_child(actor)
		actors.append(actor)
	var manager := AISInteractionSessionManager.new()
	_root.add_child(manager)
	var session_start_usec := Time.get_ticks_usec()
	for index: int in range(INTERACTOR_COUNT):
		var context := AISInteractionContext.create(StringName("benchmark_%03d" % index), actors[index], point_target, binding)
		var result := manager.start_session(context)
		if result.code != &"OK":
			push_error("Benchmark session %d failed: %s" % [index, result.code])
			quit(1)
			return
	var session_setup_ms := _elapsed_msec(session_start_usec)
	var candidates: Array[AISInteractionCandidate] = []
	for index: int in range(CANDIDATE_COUNT):
		var candidate := AISInteractionCandidate.new()
		candidate.target = idle_targets[index]
		candidate.target_id = StringName("candidate_%03d" % index)
		candidate.detector_id = &"benchmark_detector"
		candidate.distance = float(index % 10) + 0.1
		candidate.angle_degrees = float(index % 90)
		candidate.priority = float(index % 10)
		candidate.direct_hit = index % 4 == 0
		candidates.append(candidate)
	var selector := AISInteractionSelector.new()
	var scoring_start_usec := Time.get_ticks_usec()
	for _interactor: AISInteractorComponent in actors:
		selector.select(candidates)
	var scoring_20k_ms := _elapsed_msec(scoring_start_usec)
	var frame_samples: Array[float] = []
	var physics_samples: Array[float] = []
	var previous_usec := Time.get_ticks_usec()
	for _sample: int in range(SAMPLE_COUNT):
		await process_frame
		var now_usec := Time.get_ticks_usec()
		frame_samples.append(float(now_usec - previous_usec) / 1000.0)
		previous_usec = now_usec
	for _sample: int in range(SAMPLE_COUNT):
		await physics_frame
		var now_usec := Time.get_ticks_usec()
		physics_samples.append(float(now_usec - previous_usec) / 1000.0)
		previous_usec = now_usec
	var result := {
		"godot_version": Engine.get_version_info().string,
		"os": OS.get_name(),
		"processor": OS.get_processor_name(),
		"processor_count": OS.get_processor_count(),
		"idle_objects": IDLE_OBJECT_COUNT,
		"points": POINT_COUNT,
		"interactors": INTERACTOR_COUNT,
		"sessions": manager.get_all_sessions().size(),
		"candidates_per_interactor": CANDIDATE_COUNT,
		"candidate_scores_evaluated": INTERACTOR_COUNT * CANDIDATE_COUNT,
		"idle_setup_ms": idle_setup_ms,
		"point_setup_ms": point_setup_ms,
		"session_setup_ms": session_setup_ms,
		"candidate_selection_20k_ms": scoring_20k_ms,
		"frame_interval_ms": _statistics(frame_samples),
		"physics_interval_ms": _statistics(physics_samples),
		"static_memory_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
	}
	print(JSON.stringify(result, "\t"))
	_root.free()
	quit(0)

func _elapsed_msec(start_usec: int) -> float:
	return float(Time.get_ticks_usec() - start_usec) / 1000.0

static func _statistics(samples: Array[float]) -> Dictionary:
	if samples.is_empty():
		return {}
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	for sample: float in sorted:
		total += sample
	return {
		"mean": total / float(sorted.size()),
		"p50": sorted[int(float(sorted.size() - 1) * 0.50)],
		"p95": sorted[int(float(sorted.size() - 1) * 0.95)],
		"p99": sorted[int(float(sorted.size() - 1) * 0.99)],
		"max": sorted.back(),
	}
