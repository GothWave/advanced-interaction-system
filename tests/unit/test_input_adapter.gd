extends RefCounted

static func run(runner: Object) -> void:
	var adapter := AISInputAdapter.new()
	var pressed: Array[StringName] = []
	var released: Array[StringName] = []
	var values: Array[float] = []
	adapter.action_pressed.connect(func(_interactor: AISInteractorComponent, id: StringName) -> void: pressed.append(id))
	adapter.action_released.connect(func(_interactor: AISInteractorComponent, id: StringName) -> void: released.append(id))
	adapter.action_value_changed.connect(func(_interactor: AISInteractorComponent, _id: StringName, value: float) -> void: values.append(value))
	adapter._update_action_state(&"interact", true, 1.0)
	adapter._update_action_state(&"interact", true, 0.5)
	runner.check(pressed == [&"interact"] and values == [1.0, 0.5], "input adapter forwards a press edge and changing action values")
	adapter._update_action_state(&"interact", false, 0.0)
	runner.check(released == [&"interact"], "input adapter forwards a release edge")
	adapter._update_action_state(&"hold", true, 1.0)
	adapter.set_enabled(false)
	runner.check(released == [&"interact", &"hold"], "disabling adapter releases active actions safely")
	adapter._update_action_state(&"ignored", true, 1.0)
	runner.check(not pressed.has(&"ignored"), "disabled adapter ignores further input")
	var first := AISInputAdapter.new()
	var second := AISInputAdapter.new()
	first.interactor = AISInteractorComponent.new()
	second.interactor = AISInteractorComponent.new()
	first._update_action_state(&"player_one", true, 1.0)
	second._update_action_state(&"player_two", true, 1.0)
	runner.check(first._states.has(&"player_one") and not first._states.has(&"player_two") and second._states.has(&"player_two"), "multiple adapter instances keep independent state")
	var mapping := AISInputActionBinding.new()
	mapping.semantic_id = &"interact"
	mapping.input_action = &"game_interact"
	runner.check(mapping.is_valid(), "input mapping accepts host-defined action names without modifying InputMap")
	mapping.semantic_id = &""
	runner.check(not mapping.is_valid(), "input mapping rejects invalid semantic IDs")
	adapter.free()
	first.interactor.free()
	second.interactor.free()
	first.free()
	second.free()
