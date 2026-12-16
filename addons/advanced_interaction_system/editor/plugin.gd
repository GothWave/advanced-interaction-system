@tool
extends EditorPlugin

const INTERACTOR_SCRIPT := "res://addons/advanced_interaction_system/core/components/interactor_component.gd"
const INTERACTABLE_SCRIPT := "res://addons/advanced_interaction_system/core/components/interactable_component.gd"
const POINT_SCRIPT := "res://addons/advanced_interaction_system/core/components/interaction_point_3d.gd"

var _resource_dialog: EditorFileDialog
var _interaction_inspector: EditorInspectorPlugin
var _point_gizmo: EditorNode3DGizmoPlugin
var _validation_dialog: AcceptDialog

func _enter_tree() -> void:
	add_custom_type("AIS Interactor", "Node", load(INTERACTOR_SCRIPT), null)
	add_custom_type("AIS Interactable", "Node", load(INTERACTABLE_SCRIPT), null)
	add_custom_type("AIS Interaction Point 3D", "Node3D", load(POINT_SCRIPT), null)
	add_tool_menu_item("Create AIS Interaction Definition…", _open_definition_dialog)
	add_tool_menu_item("Reset Selected AIS Point Range", _reset_selected_point_range)
	add_tool_menu_item("Validate Current AIS Scene", _validate_current_scene)
	add_tool_menu_item("Add AIS Interactable to Selected Node", _add_interactable_to_selection)
	_interaction_inspector = load("res://addons/advanced_interaction_system/editor/inspectors/interaction_inspector.gd").new()
	add_inspector_plugin(_interaction_inspector)
	_point_gizmo = load("res://addons/advanced_interaction_system/editor/gizmos/interaction_point_gizmo.gd").new()
	add_node_3d_gizmo_plugin(_point_gizmo)
	_resource_dialog = EditorFileDialog.new()
	_resource_dialog.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE
	_resource_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	_resource_dialog.add_filter("*.tres", "AIS Interaction Definition")
	_resource_dialog.file_selected.connect(_save_definition_resource)
	add_child(_resource_dialog)
	_validation_dialog = AcceptDialog.new()
	_validation_dialog.title = "AIS Scene Validation"
	add_child(_validation_dialog)

func _exit_tree() -> void:
	remove_tool_menu_item("Create AIS Interaction Definition…")
	remove_tool_menu_item("Reset Selected AIS Point Range")
	remove_tool_menu_item("Validate Current AIS Scene")
	remove_tool_menu_item("Add AIS Interactable to Selected Node")
	if _point_gizmo != null:
		remove_node_3d_gizmo_plugin(_point_gizmo)
		_point_gizmo = null
	if _interaction_inspector != null:
		remove_inspector_plugin(_interaction_inspector)
		_interaction_inspector = null
	remove_custom_type("AIS Interaction Point 3D")
	remove_custom_type("AIS Interactable")
	remove_custom_type("AIS Interactor")
	if _resource_dialog != null:
		if _resource_dialog.file_selected.is_connected(_save_definition_resource):
			_resource_dialog.file_selected.disconnect(_save_definition_resource)
		_resource_dialog.queue_free()
		_resource_dialog = null
	if _validation_dialog != null:
		_validation_dialog.queue_free()
		_validation_dialog = null

func _open_definition_dialog() -> void:
	if _resource_dialog != null:
		_resource_dialog.popup_centered_ratio(0.55)

func _reset_selected_point_range() -> void:
	var points: Array[AISInteractionPoint3D] = []
	for selected: Node in EditorInterface.get_selection().get_selected_nodes():
		if selected is AISInteractionPoint3D:
			points.append(selected as AISInteractionPoint3D)
	if points.is_empty():
		return
	var undo_redo := get_undo_redo()
	undo_redo.create_action("Reset AIS Interaction Point Range")
	for point: AISInteractionPoint3D in points:
		undo_redo.add_do_property(point, "interaction_range", 2.0)
		undo_redo.add_undo_property(point, "interaction_range", point.interaction_range)
	undo_redo.commit_action()

func _validate_current_scene() -> void:
	var scene_root := EditorInterface.get_edited_scene_root()
	var validator: Script = load("res://addons/advanced_interaction_system/editor/validation/scene_validator.gd")
	var issues: Array[Dictionary] = validator.validate_scene(scene_root)
	if issues.is_empty():
		_validation_dialog.dialog_text = "No AIS scene issues found."
	else:
		var lines := PackedStringArray()
		for issue: Dictionary in issues:
			lines.append("%s: %s\n  Fix: %s" % [issue.path, issue.message, issue.suggestion])
		_validation_dialog.dialog_text = "\n\n".join(lines)
	_validation_dialog.popup_centered()

func _add_interactable_to_selection() -> void:
	var selected_nodes := EditorInterface.get_selection().get_selected_nodes()
	if selected_nodes.size() != 1:
		return
	var parent := selected_nodes[0]
	if parent is AISInteractableComponent or parent.is_queued_for_deletion():
		return
	for child: Node in parent.get_children():
		if child is AISInteractableComponent:
			return
	var component := AISInteractableComponent.new()
	component.name = "Interactable"
	var owner := parent.owner if parent.owner != null else EditorInterface.get_edited_scene_root()
	var undo_redo := get_undo_redo()
	undo_redo.create_action("Add AIS Interactable")
	undo_redo.add_do_method(parent, "add_child", component)
	undo_redo.add_do_method(component, "set_owner", owner)
	undo_redo.add_undo_method(parent, "remove_child", component)
	undo_redo.add_undo_reference(component)
	undo_redo.commit_action()
	EditorInterface.mark_scene_as_unsaved()

func _save_definition_resource(path: String) -> void:
	if not path.begins_with("res://") or not path.ends_with(".tres"):
		push_warning("AIS interaction definitions must be saved as .tres resources inside the project.")
		return
	var definition := AISInteractionDefinition.new()
	var base_name := path.get_file().get_basename()
	var action_id := StringName(base_name.to_snake_case())
	definition.action_id = action_id if AISInteractionTypes.is_valid_identifier(action_id) else StringName("action_%s" % action_id)
	definition.label = base_name.replace("_", " ").capitalize()
	var result := ResourceSaver.save(definition, path)
	if result != OK:
		push_error("Could not save AIS interaction definition: %s" % error_string(result))
