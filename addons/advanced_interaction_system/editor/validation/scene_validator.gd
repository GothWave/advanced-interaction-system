extends RefCounted

static func validate_scene(scene_root: Node) -> Array[Dictionary]:
	var issues: Array[Dictionary] = []
	if scene_root == null or not is_instance_valid(scene_root):
		issues.append(_issue(".", "Scene root is missing.", "Open a scene before running AIS validation."))
		return issues
	_validate_node(scene_root, scene_root, issues)
	return issues

static func _validate_node(node: Node, scene_root: Node, issues: Array[Dictionary]) -> void:
	if node is AISInteractableComponent:
		_validate_interactable(node as AISInteractableComponent, scene_root, issues)
	if node is AISInteractionPoint3D:
		var point := node as AISInteractionPoint3D
		var point_result := point.validate_configuration()
		if point_result.code != &"OK":
			issues.append(_issue(_scene_path(scene_root, point), point_result.message, "Set a unique valid point ID and finite range/angle values."))
		if point.get_interactable() == null:
			issues.append(_issue(_scene_path(scene_root, point), "Interaction point is outside an interactable component.", "Parent the point below an AISInteractableComponent."))
	for child: Node in node.get_children():
		_validate_node(child, scene_root, issues)

static func _validate_interactable(target: AISInteractableComponent, scene_root: Node, issues: Array[Dictionary]) -> void:
	var binding_ids: Dictionary = {}
	for binding: AISActionBinding in target.bindings:
		if binding == null:
			issues.append(_issue(_scene_path(scene_root, target), "Interactable contains an empty binding entry.", "Remove the empty binding or assign an AISActionBinding resource."))
			continue
		var binding_result := binding.validate_configuration()
		if binding_result.code != &"OK":
			issues.append(_issue(_scene_path(scene_root, target), binding_result.message, "Fix the binding ID, definition, or point reference in the inspector."))
		if binding_ids.has(binding.binding_id):
			issues.append(_issue(_scene_path(scene_root, target), "Duplicate binding ID '%s'." % binding.binding_id, "Use a unique local binding ID on this interactable."))
		binding_ids[binding.binding_id] = true
	var point_ids: Dictionary = {}
	for descendant: Node in target.find_children("*", "AISInteractionPoint3D", true, false):
		var point := descendant as AISInteractionPoint3D
		if point_ids.has(point.point_id):
			issues.append(_issue(_scene_path(scene_root, point), "Duplicate interaction point ID '%s'." % point.point_id, "Use a unique point ID within the interactable."))
		point_ids[point.point_id] = true

static func _scene_path(scene_root: Node, node: Node) -> String:
	return "." if node == scene_root else String(scene_root.get_path_to(node))

static func _issue(path: String, message: String, suggestion: String) -> Dictionary:
	return {"path": path, "message": message, "suggestion": suggestion}
