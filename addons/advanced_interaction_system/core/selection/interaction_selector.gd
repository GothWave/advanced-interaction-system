class_name AISInteractionSelector
extends Resource

@export_range(0.0, 100.0, 0.1) var distance_weight: float = 30.0
@export_range(0.0, 100.0, 0.1) var angle_weight: float = 40.0
@export_range(0.0, 100.0, 0.1) var priority_weight: float = 15.0
@export_range(0.0, 100.0, 0.1) var direct_hit_weight: float = 15.0
@export_range(0.0, 10000.0, 0.1) var distance_range: float = 10.0
@export_range(0.0, 180.0, 0.1) var angle_range: float = 180.0
@export var minimum_priority: float = 0.0
@export var maximum_priority: float = 10.0
@export_range(0.0, 1.0, 0.001) var hysteresis_margin: float = 0.05
@export var lock_current_target: bool = true

var _cycle_index := -1

func validate_configuration() -> AISInteractionResult:
	var values := [distance_weight, angle_weight, priority_weight, direct_hit_weight, distance_range, angle_range, minimum_priority, maximum_priority, hysteresis_margin]
	for value: float in values:
		if not is_finite(value) or value < 0.0:
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Selection weights and ranges must be finite and non-negative.")
	if distance_range <= 0.0 or angle_range <= 0.0 or maximum_priority <= minimum_priority or hysteresis_margin > 1.0:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Selection normalization ranges are invalid.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

func score(candidate: AISInteractionCandidate) -> float:
	if candidate == null or not candidate.is_valid():
		return -1.0
	var total := distance_weight + angle_weight + priority_weight + direct_hit_weight
	if total <= 0.0:
		return 0.0
	var distance_score := 1.0 - clampf(candidate.distance / distance_range, 0.0, 1.0)
	var angle_score := 1.0 - clampf(candidate.angle_degrees / angle_range, 0.0, 1.0)
	var priority_score := clampf((candidate.priority - minimum_priority) / (maximum_priority - minimum_priority), 0.0, 1.0)
	var hit_score := 1.0 if candidate.direct_hit else 0.0
	return (distance_score * distance_weight + angle_score * angle_weight + priority_score * priority_weight + hit_score * direct_hit_weight) / total

func select(candidates: Array[AISInteractionCandidate], current: AISInteractionCandidate = null, locked: bool = false) -> AISInteractionCandidate:
	if locked and current != null and current.is_valid():
		return current.snapshot()
	var winner: AISInteractionCandidate
	var winner_score := -INF
	for candidate: AISInteractionCandidate in candidates:
		var candidate_score := score(candidate)
		if candidate_score < 0.0:
			continue
		if winner == null or candidate_score > winner_score or (is_equal_approx(candidate_score, winner_score) and _stable_key(candidate) < _stable_key(winner)):
			winner = candidate
			winner_score = candidate_score
	if winner == null:
		return null
	if lock_current_target and current != null and current.is_valid():
		if winner.target == current.target:
			return winner.snapshot()
		if winner_score < score(current) + hysteresis_margin:
			return current.snapshot()
	return winner.snapshot()

func cycle(candidates: Array[AISInteractionCandidate], direction: int, current: AISInteractionCandidate = null) -> AISInteractionCandidate:
	var valid: Array[AISInteractionCandidate] = []
	for candidate: AISInteractionCandidate in candidates:
		if candidate != null and candidate.is_valid():
			valid.append(candidate)
	if valid.is_empty() or direction == 0:
		return null
	valid.sort_custom(func(a: AISInteractionCandidate, b: AISInteractionCandidate) -> bool: return _stable_key(a) < _stable_key(b))
	var index := -1
	for i: int in range(valid.size()):
		if current != null and valid[i].deduplication_key() == current.deduplication_key():
			index = i
			break
	if index < 0:
		index = 0 if direction > 0 else valid.size() - 1
	else:
		index = posmod(index + (1 if direction > 0 else -1), valid.size())
	_cycle_index = index
	return valid[index].snapshot()

static func _stable_key(candidate: AISInteractionCandidate) -> String:
	var id := String(candidate.target_id)
	if id.is_empty():
		id = "%020d" % candidate.target.get_instance_id()
	var point_id := String(candidate.point.point_id) if candidate.point != null and is_instance_valid(candidate.point) else ""
	return "%s:%s" % [id, point_id]
