extends RefCounted

static func run(runner: Object) -> void:
	var api_version := FileAccess.get_file_as_string("res://API_VERSION").strip_edges()
	var plugin_configuration := ConfigFile.new()
	var plugin_loaded := plugin_configuration.load("res://addons/advanced_interaction_system/plugin.cfg") == OK
	var plugin_version: String = plugin_configuration.get_value("plugin", "version", "") if plugin_loaded else ""
	var engine_version := FileAccess.get_file_as_string("res://GODOT_VERSION").strip_edges()
	var package_script := FileAccess.get_file_as_string("res://scripts/package_addon.sh")
	var release_notes := FileAccess.get_file_as_string("res://docs/release/0.2.0.md")
	runner.check(plugin_loaded and plugin_version == api_version and api_version == "0.2.0", "addon metadata version matches the stabilized API version")
	runner.check(engine_version == "4.7.2" and FileAccess.get_file_as_string("res://project.godot").contains("4.7"), "release engine support matches the pinned project engine")
	runner.check(package_script.contains("addons/advanced_interaction_system") and not package_script.contains("tests/"), "release package script selects the addon source only")
	runner.check(release_notes.contains("pending maintainer approval") and release_notes.contains("Phase 35"), "release notes disclose pending license approval and excluded controller integration")
