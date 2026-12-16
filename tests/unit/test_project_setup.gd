extends RefCounted


static func run(runner: Object) -> void:
	var pinned_version: String = FileAccess.get_file_as_string("res://GODOT_VERSION").strip_edges()
	runner.check(
		ProjectSettings.get_setting("application/config/name") == "Advanced Interaction System",
		"project name is configured"
	)
	runner.check(
		Engine.get_version_info().string.begins_with(pinned_version),
		"running Godot version matches GODOT_VERSION"
	)
	runner.check(
		"4.7" in ProjectSettings.get_setting("application/config/features"),
		"project declares the pinned Godot minor version"
	)
