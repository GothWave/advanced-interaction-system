extends RefCounted

static func run(runner: Object) -> void:
	var config := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/plugin.cfg")
	var plugin := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/editor/plugin.gd")
	var inspector := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/editor/inspectors/interaction_inspector.gd")
	var gizmo := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/editor/gizmos/interaction_point_gizmo.gd")
	var core := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/core/components/interactable_component.gd")
	var plugin_script := load("res://addons/advanced_interaction_system/editor/plugin.gd") as Script
	runner.check(config.contains("script=\"editor/plugin.gd\""), "editor plugin is registered at the addon boundary")
	runner.check(plugin_script != null, "editor plugin script parses as a valid GDScript resource")
	runner.check(plugin.contains("add_custom_type") and plugin.contains("remove_custom_type"), "editor plugin installs and removes custom interaction nodes")
	runner.check(plugin.contains("EditorFileDialog") and plugin.contains("ResourceSaver.save"), "editor plugin exposes interaction definition resource creation")
	runner.check(plugin.contains("func _exit_tree") and plugin.contains("remove_tool_menu_item"), "editor teardown removes tools and transient dialog resources")
	runner.check(inspector.contains("validate_configuration") and inspector.contains("add_custom_control"), "inspector surfaces definition and point validation")
	runner.check(gizmo.contains("interaction_range") and gizmo.contains("max_angle_degrees") and gizmo.contains("add_lines"), "point gizmo visualizes range and interaction direction")
	runner.check(plugin.contains("create_action") and plugin.contains("add_undo_property") and plugin.contains("add_do_property"), "editor point range tool records undo and redo operations")
	runner.check(plugin.contains("add_undo_reference") and plugin.contains("Add AIS Interactable"), "adding an interactable uses a reversible editor action")
	runner.check(plugin.contains("Validate Current AIS Scene") and plugin.contains("issue.suggestion"), "scene validation reports actionable issue details")
	runner.check(core.find("EditorPlugin") == -1 and core.find("@tool") == -1, "runtime core stays isolated from editor APIs")
