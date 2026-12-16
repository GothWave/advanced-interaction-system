extends RefCounted

static func run(runner: Object) -> void:
	var target_a := AISInteractableComponent.new()
	var target_b := AISInteractableComponent.new()
	var a := _candidate(target_a, &"alpha", 2.0)
	var b := _candidate(target_b, &"beta", 2.0)
	var selector := AISInteractionSelector.new()
	selector.distance_weight = 100.0
	selector.angle_weight = 0.0
	selector.priority_weight = 0.0
	selector.direct_hit_weight = 0.0
	selector.distance_range = 10.0
	var candidates: Array[AISInteractionCandidate] = [b, a]
	runner.check(is_equal_approx(selector.score(a), 0.8), "selector normalizes distance desirability")
	runner.check(selector.select(candidates).target == target_a, "equal scores use a deterministic stable ID tie break")
	var near := _candidate(target_b, &"beta", 1.8)
	var small_change: Array[AISInteractionCandidate] = [a, near]
	runner.check(selector.select(small_change, a).target == target_a, "hysteresis prevents small score changes from flickering")
	selector.lock_current_target = false
	runner.check(selector.select(small_change, a).target == target_b, "selector can switch when the new score is stronger")
	selector.lock_current_target = true
	runner.check(selector.select([b], a, true).target == target_a, "explicit target lock retains the active target")
	var next := selector.cycle(candidates, 1, a)
	runner.check(next.target == target_b, "manual selection cycles forward")
	var previous := selector.cycle(candidates, -1, a)
	runner.check(previous.target == target_b, "manual selection cycles backward")
	runner.check(selector.validate_configuration().code == &"OK", "selector configuration validates")
	target_a.free()
	target_b.free()

static func _candidate(target: AISInteractableComponent, stable_id: StringName, distance: float) -> AISInteractionCandidate:
	var candidate := AISInteractionCandidate.new()
	candidate.target = target
	candidate.target_id = stable_id
	candidate.distance = distance
	candidate.angle_degrees = 0.0
	candidate.detector_id = &"selection_test"
	return candidate
