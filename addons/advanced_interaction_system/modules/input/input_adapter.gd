class_name AISInputAdapter
extends Node

signal action_pressed(interactor: AISInteractorComponent, semantic_id: StringName)
signal action_released(interactor: AISInteractorComponent, semantic_id: StringName)
signal action_value_changed(interactor: AISInteractorComponent, semantic_id: StringName, value: float)

@export var interactor: AISInteractorComponent
@export var actions: Array[AISInputActionBinding] = []
@export var enabled := true

var _states: Dictionary = {}
var _last_values: Dictionary = {}

func _process(_delta: float) -> void:
	if not enabled:
		return
	for mapping: AISInputActionBinding in actions:
		if mapping == null or not mapping.is_valid() or not InputMap.has_action(mapping.input_action):
			continue
		var value := Input.get_action_strength(mapping.input_action)
		_update_action_state(mapping.semantic_id, value > 0.0, value)

func set_enabled(value: bool) -> void:
	if enabled == value:
		return
	enabled = value
	if not enabled:
		for semantic_id: StringName in _states.keys():
			if _states[semantic_id]:
				action_released.emit(interactor, semantic_id)
			_states[semantic_id] = false
			_last_values[semantic_id] = 0.0

func _update_action_state(semantic_id: StringName, pressed: bool, value: float) -> void:
	if not enabled or not AISInteractionTypes.is_valid_identifier(semantic_id) or not is_finite(value):
		return
	var was_pressed: bool = _states.get(semantic_id, false)
	var previous_value: float = _last_values.get(semantic_id, 0.0)
	if pressed and not was_pressed:
		action_pressed.emit(interactor, semantic_id)
	elif was_pressed and not pressed:
		action_released.emit(interactor, semantic_id)
	_states[semantic_id] = pressed
	if not is_equal_approx(value, previous_value):
		_last_values[semantic_id] = value
		action_value_changed.emit(interactor, semantic_id, value)
