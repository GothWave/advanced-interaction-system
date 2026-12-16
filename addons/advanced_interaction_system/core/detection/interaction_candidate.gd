class_name AISInteractionCandidate
extends RefCounted

var target: AISInteractableComponent
var _has_point_reference := false
var point: AISInteractionPoint3D:
	set(value):
		point = value
		_has_point_reference = value != null
var target_id: StringName = &""
var distance: float = 0.0
var angle_degrees: float = 0.0
var priority: float = 0.0
var direct_hit: bool = false
var detector_id: StringName = &""
var source_detector_ids: Array[StringName] = []
var provenance: Dictionary = {}


func is_valid() -> bool:
	if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if _has_point_reference:
		if point == null or not is_instance_valid(point) or point.is_queued_for_deletion():
			return false
		if point.get_interactable() != target:
			return false
	if target_id != &"" and not AISInteractionTypes.is_valid_identifier(target_id):
		return false
	return (
		is_finite(distance)
		and distance >= 0.0
		and is_finite(angle_degrees)
		and angle_degrees >= 0.0
		and angle_degrees <= 180.0
		and is_finite(priority)
		and AISInteractionTypes.is_valid_identifier(detector_id)
		and _source_ids_are_valid()
		and AISInteractionTypes.is_safe_payload_value(provenance)
	)


func snapshot() -> AISInteractionCandidate:
	var copy := AISInteractionCandidate.new()
	copy.target = target
	copy.point = point
	copy.target_id = target_id
	copy.distance = distance
	copy.angle_degrees = angle_degrees
	copy.priority = priority
	copy.direct_hit = direct_hit
	copy.detector_id = detector_id
	copy.source_detector_ids = source_detector_ids.duplicate()
	copy.provenance = provenance.duplicate(true)
	return copy


func deduplication_key() -> String:
	if not is_valid():
		return ""
	return "%s:%s" % [target.get_instance_id(), String(point.point_id) if _has_point_reference else "<object>"]


static func deduplicate(candidates: Array[AISInteractionCandidate]) -> Array[AISInteractionCandidate]:
	var result: Array[AISInteractionCandidate] = []
	var index_by_key: Dictionary = {}
	for candidate: AISInteractionCandidate in candidates:
		if candidate == null or not candidate.is_valid():
			continue
		var key := candidate.deduplication_key()
		if not index_by_key.has(key):
			var copy := candidate.snapshot()
			if copy.source_detector_ids.is_empty():
				copy.source_detector_ids.append(copy.detector_id)
			result.append(copy)
			index_by_key[key] = result.size() - 1
			continue
		var existing: AISInteractionCandidate = result[index_by_key[key]]
		var source_ids: Array[StringName] = candidate.source_detector_ids.duplicate()
		if source_ids.is_empty():
			source_ids.append(candidate.detector_id)
		for source_id: StringName in source_ids:
			if source_id not in existing.source_detector_ids:
				existing.source_detector_ids.append(source_id)
		existing.direct_hit = existing.direct_hit or candidate.direct_hit
		existing.priority = maxf(existing.priority, candidate.priority)
	return result


static func world_position_for(target: AISInteractableComponent) -> Vector3:
	if target == null or not is_instance_valid(target):
		return Vector3.ZERO
	var ancestor: Node = target.get_parent()
	while ancestor != null:
		if ancestor is Node3D:
			return (ancestor as Node3D).global_position
		ancestor = ancestor.get_parent()
	return Vector3.ZERO


func _source_ids_are_valid() -> bool:
	var seen: Dictionary = {}
	for source_id: StringName in source_detector_ids:
		if not AISInteractionTypes.is_valid_identifier(source_id) or seen.has(source_id):
			return false
		seen[source_id] = true
	return true
