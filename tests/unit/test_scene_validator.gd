extends RefCounted

static func run(runner: Object) -> void:
	var validator_script: Script = load("res://addons/advanced_interaction_system/editor/validation/scene_validator.gd")
	var scene := Node.new()
	var target := AISInteractableComponent.new()
	scene.add_child(target)
	var invalid_definition := AISInteractionDefinition.new()
	var invalid_binding := AISActionBinding.new()
	invalid_binding.binding_id = &"bad binding id"
	invalid_binding.definition = invalid_definition
	target.bindings = [invalid_binding]
	var first_point := AISInteractionPoint3D.new()
	first_point.point_id = &"duplicate_point"
	target.add_child(first_point)
	var second_point := AISInteractionPoint3D.new()
	second_point.point_id = &"duplicate_point"
	target.add_child(second_point)
	var issues: Array[Dictionary] = validator_script.validate_scene(scene)
	runner.check(issues.size() >= 2, "scene validator finds invalid bindings and duplicate point IDs")
	var actionable := false
	for issue: Dictionary in issues:
		if issue.has("path") and issue.has("message") and issue.has("suggestion") and not String(issue.suggestion).is_empty():
			actionable = true
	runner.check(actionable, "scene validation issues include paths, messages and suggested repairs")
	var clean_scene := Node.new()
	var clean_target := AISInteractableComponent.new()
	clean_scene.add_child(clean_target)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"valid_action"
	definition.label = "Valid Action"
	var binding := AISActionBinding.new()
	binding.binding_id = &"valid_binding"
	binding.definition = definition
	clean_target.bindings = [binding]
	var clean_point := AISInteractionPoint3D.new()
	clean_point.point_id = &"valid_point"
	clean_target.add_child(clean_point)
	runner.check(validator_script.validate_scene(clean_scene).is_empty(), "valid existing scene passes without editing its tree")
	var orphan := AISInteractionPoint3D.new()
	orphan.point_id = &"orphan_point"
	clean_scene.add_child(orphan)
	runner.check(validator_script.validate_scene(clean_scene).size() == 1, "orphan point reports its missing interactable parent")
	scene.free()
	clean_scene.free()
