extends RefCounted

const CORE_ROOT := "res://addons/advanced_interaction_system/core"
const FORBIDDEN_MARKERS: Array[String] = [
	"res://addons/advanced_interaction_system/modules/",
	"res://addons/advanced_interaction_system/editor/",
	"EditorPlugin",
	"EditorInterface",
	"EditorInspectorPlugin",
	"EditorProperty",
	"EditorExportPlugin",
	"EditorNode3DGizmoPlugin",
	"@tool",
]


static func run(runner: Object) -> void:
	runner.check(_scan_core(CORE_ROOT), "core source has no optional-module or editor dependencies")
	runner.check(
		_contains_forbidden_dependency(
			"const MODULE = preload(\"res://addons/advanced_interaction_system/modules/input/adapter.gd\")"
		),
		"dependency audit detects an optional-module import"
	)
	runner.check(
		_contains_noncore_resource_import("const HOST = preload(\"res://game/player.gd\")"),
		"dependency audit detects a literal host-resource import"
	)
	runner.check(
		not _contains_noncore_resource_import(
			"const POLICY = preload(\"res://addons/advanced_interaction_system/core/policy.gd\")"
		),
		"dependency audit permits references within core"
	)
	runner.check(
		not _contains_forbidden_dependency("extends RefCounted\nvar origin: Node3D"),
		"dependency audit permits Godot runtime APIs"
	)


static func _scan_core(path: String) -> bool:
	var directory := DirAccess.open(path)
	if directory == null:
		return false
	for filename: String in DirAccess.get_files_at(path):
		if filename.ends_with(".gd"):
			var source := FileAccess.get_file_as_string(path.path_join(filename))
			if _contains_forbidden_dependency(source) or _contains_noncore_resource_import(source):
				return false
	for subdirectory: String in DirAccess.get_directories_at(path):
		if not _scan_core(path.path_join(subdirectory)):
			return false
	return true


static func _contains_forbidden_dependency(source: String) -> bool:
	for marker: String in FORBIDDEN_MARKERS:
		if source.contains(marker):
			return true
	return false


static func _contains_noncore_resource_import(source: String) -> bool:
	var import_regex := RegEx.new()
	var compile_error := import_regex.compile(
		"(?:preload|load)\\s*\\(\\s*[\\\"'](res://[^\\\"']+)[\\\"']|extends\\s+[\\\"'](res://[^\\\"']+)[\\\"']"
	)
	if compile_error != OK:
		return true
	for match: RegExMatch in import_regex.search_all(source):
		var resource_path: String = match.get_string(1)
		if resource_path.is_empty():
			resource_path = match.get_string(2)
		if not resource_path.begins_with("res://addons/advanced_interaction_system/core/"):
			return true
	return false
