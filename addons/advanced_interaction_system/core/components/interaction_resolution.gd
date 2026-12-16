class_name AISInteractionResolution
extends RefCounted

var target: AISInteractableComponent
var point: AISInteractionPoint3D
var result: AISInteractionResult
var _has_point_reference := false


func is_valid() -> bool:
	if result == null or result.code != &"OK":
		return false
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if _has_point_reference:
		if point == null or not is_instance_valid(point) or point.is_queued_for_deletion():
			return false
		if point.get_interactable() != target:
			return false
	return true


func deduplication_key() -> String:
	if not is_valid():
		return ""
	return "%s:%s" % [target.get_instance_id(), String(point.point_id) if _has_point_reference else "<object>"]


static func deduplicate(
	resolutions: Array[AISInteractionResolution]
) -> Array[AISInteractionResolution]:
	var result_list: Array[AISInteractionResolution] = []
	var seen: Dictionary = {}
	for resolution: AISInteractionResolution in resolutions:
		if resolution == null or not resolution.is_valid():
			continue
		var key := resolution.deduplication_key()
		if seen.has(key):
			continue
		seen[key] = true
		result_list.append(resolution)
	return result_list
