class_name AISInteractionChainContext
extends RefCounted

var depth: int = 0
var maximum_depth: int = 8
var visited: Dictionary = {}

func enter(target: AISInteractableComponent, binding: AISActionBinding) -> AISInteractionChainContext:
	if not is_valid() or target == null or not is_instance_valid(target) or binding == null or not is_instance_valid(binding) or depth >= maximum_depth:
		return null
	var key := "%d:%s" % [target.get_instance_id(), String(binding.binding_id)]
	if visited.has(key):
		return null
	var child := AISInteractionChainContext.new()
	child.depth = depth + 1
	child.maximum_depth = maximum_depth
	child.visited = visited.duplicate()
	child.visited[key] = true
	return child

func is_valid() -> bool:
	return depth >= 0 and maximum_depth > 0 and depth <= maximum_depth and visited.size() <= maximum_depth
