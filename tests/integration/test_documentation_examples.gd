extends RefCounted

static func run(runner: Object) -> void:
	var getting_started := FileAccess.get_file_as_string("res://docs/getting-started.md")
	var bridge_guide := FileAccess.get_file_as_string("res://docs/controller-bridge.md")
	runner.check(getting_started.contains("quickstart_demo.tscn") and getting_started.contains("Test the project") and getting_started.contains("--self-test-failure"), "getting-started guide covers the runnable setup and test commands")
	runner.check(bridge_guide.contains("AISExternalOperationBridge") and bridge_guide.contains("No concrete controller addon/API is present"), "bridge guide documents async wiring and the real-controller limitation")
	var scene: PackedScene = load("res://examples/quickstart_demo.tscn")
	runner.check(scene != null, "documented quickstart scene loads")
	if scene == null:
		return
	var demo := scene.instantiate()
	runner.root.add_child(demo)
	await runner.process_frame
	runner.check(demo.last_result.code == &"OK" and demo.demo_target.get_meta("last_interaction") == "record_once", "documented quickstart performs one validated effect")
	demo.queue_free()
	await runner.process_frame
