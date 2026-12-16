extends RefCounted

static func run(runner: Object) -> void:
	var bridge := load("res://tests/fakes/fake_controller_bridge.gd").new() as AISControllerBridge
	var completed := bridge.execute_intent(&"open_door", {"door_id": "north_gate", "speed": 0.5})
	runner.check(completed.code == &"OK" and bridge.calls.size() == 1, "controller bridge accepts a semantic operation through the generic contract")
	runner.check(bridge.calls[0].semantic_intent == &"open_door", "bridge preserves semantic intent without binding core to controller APIs")
	runner.check(bridge.execute_intent(&"", {}).code == &"INVALID_ARGUMENT", "bridge rejects malformed semantic intents")
	runner.check(bridge.execute_intent(&"open_door", {"node": Node.new()}).code == &"INVALID_ARGUMENT", "bridge rejects unsafe host object references")
	bridge.next_result = AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"ADAPTER_REJECTED", "host policy")
	runner.check(bridge.execute_intent(&"open_door", {}).code == &"ADAPTER_REJECTED", "bridge propagates host controller outcomes as structured results")
	runner.check(bridge.cancel_intent(&"op_1", &"user_cancel").code == &"OK" and bridge.cancellations.size() == 1, "fake bridge supports scoped operation cancellation")
	runner.check(bridge.cancel_intent(&"", &"user_cancel").code == &"INVALID_ARGUMENT", "bridge rejects malformed cancellation scope")
