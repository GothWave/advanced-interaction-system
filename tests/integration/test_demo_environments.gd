extends RefCounted

static func run(runner: Object) -> void:
	for scene_path: String in ["res://examples/first_person_demo.tscn", "res://examples/third_person_demo.tscn"]:
		var packed: PackedScene = load(scene_path)
		var demo: Node = packed.instantiate()
		runner.root.add_child(demo)
		await runner.process_frame
		var demo_world := demo.get("world") as AISInteractionWorld
		var demo_target := demo.get("target") as AISInteractableComponent
		runner.check(demo_world.get_registered_interactors().size() == 2 and demo_world.get_registered_interactables().size() == 1, "%s builds independent player/NPC and target fixtures" % scene_path.get_file())
		var player_result := demo.call("request_manual_interaction") as AISInteractionResult
		var npc_result := demo.call("request_npc_interaction") as AISInteractionResult
		runner.check(player_result.code == &"OK" and npc_result.code == &"OK", "%s demonstrates manual player and NPC requests" % scene_path.get_file())
		runner.check(demo_target.get_meta("demo_interaction_count") == 2, "%s commits both fixture interactions" % scene_path.get_file())
		var controller_result := demo.call("request_controller_intent", &"demo_alignment") as AISInteractionResult
		runner.check(controller_result.code == &"ADAPTER_UNAVAILABLE" and demo_target.get_meta("demo_interaction_count") == 2, "controller intent uses only the bridge and does not fabricate integration")
		demo.free()
