class_name AISInteractableComponent
extends Node

signal actions_changed(interactable: AISInteractableComponent, binding_ids: Array[StringName])

@export var bindings: Array[AISActionBinding] = []
@export var enabled: bool = true:
	set(value):
		if enabled == value:
			return
		enabled = value
		if is_node_ready():
			_emit_actions_changed()

var _bindings_by_id: Dictionary = {}
var _runtime_state_by_id: Dictionary = {}
var _binding_order: Array[StringName] = []
var _world_scope: Node


func _ready() -> void:
	for binding: AISActionBinding in bindings:
		var result := register_binding(binding)
		if result.code != &"OK":
			push_warning("AISInteractableComponent could not register binding: %s" % result.message)
	_refresh_cooldown_processing()


func _process(delta: float) -> void:
	if not is_finite(delta) or delta < 0.0:
		return
	for binding_id: StringName in _binding_order:
		var state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
		if state.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.GAME_SCALED and state.cooldown_remaining > 0.0:
			state.cooldown_remaining = maxf(0.0, state.cooldown_remaining - delta)
	_refresh_cooldown_processing()


func register_binding(binding: AISActionBinding) -> AISInteractionResult:
	if binding == null:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Binding cannot be null.")
	var validation := binding.validate_configuration()
	if validation.code != &"OK":
		return validation
	if _bindings_by_id.has(binding.binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"DUPLICATE_ID", "Binding ID is already registered.")
	var runtime_state := AISBindingRuntimeState.create(binding)
	if runtime_state == null:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Could not create binding runtime state.")
	_bindings_by_id[binding.binding_id] = binding
	_runtime_state_by_id[binding.binding_id] = runtime_state
	_binding_order.append(binding.binding_id)
	_emit_actions_changed()
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Binding registered.")


func remove_binding(binding_id: StringName) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Binding ID is invalid.")
	if not _bindings_by_id.has(binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Binding ID is not registered.")
	_bindings_by_id.erase(binding_id)
	_runtime_state_by_id.erase(binding_id)
	_binding_order.erase(binding_id)
	_emit_actions_changed()
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Binding removed.")


func set_binding_enabled(binding_id: StringName, value: bool) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Binding ID is invalid.")
	if not _runtime_state_by_id.has(binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Binding ID is not registered.")
	var runtime_state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
	if runtime_state.enabled == value:
		return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Binding availability is unchanged.")
	runtime_state.enabled = value
	_emit_actions_changed()
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Binding availability changed.")


func set_enabled(value: bool) -> AISInteractionResult:
	if enabled == value:
		return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Target availability is unchanged.")
	enabled = value
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Target availability changed.")


func get_available_actions(context: AISInteractionContext) -> Array[AISActionBinding]:
	var result: Array[AISActionBinding] = []
	if not enabled or context == null or not context.is_valid() or context.target != self:
		return result
	for binding_id: StringName in _binding_order:
		var binding: AISActionBinding = _bindings_by_id[binding_id]
		var runtime_state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
		if not is_binding_available(binding_id):
			continue
		if binding.point_id != &"":
			if not (context.point is AISInteractionPoint3D):
				continue
			if context.point.point_id != binding.point_id or context.point.get_interactable() != self:
				continue
		if binding.validate_configuration().code != &"OK":
			continue
		result.append(binding)
	return result.duplicate()


func get_binding_ids() -> Array[StringName]:
	return _binding_order.duplicate()


func get_registered_bindings() -> Array[AISActionBinding]:
	var snapshot: Array[AISActionBinding] = []
	for binding_id: StringName in _binding_order:
		snapshot.append(_bindings_by_id[binding_id])
	return snapshot


func get_binding_runtime_state(binding_id: StringName) -> AISBindingRuntimeState:
	if not _runtime_state_by_id.has(binding_id):
		return null
	var state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
	if state == null or not state.is_valid():
		return null
	var snapshot := state.snapshot()
	if snapshot.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.REALTIME:
		snapshot.cooldown_remaining = maxf(0.0, snapshot.cooldown_deadline - float(Time.get_ticks_msec()) / 1000.0)
	return snapshot


func restore_binding_runtime_state(binding_id: StringName, enabled_value: bool, uses: int, cooldown_remaining: float) -> AISInteractionResult:
	if not _runtime_state_by_id.has(binding_id) or typeof(enabled_value) != TYPE_BOOL or uses < -1 or not is_finite(cooldown_remaining) or cooldown_remaining < 0.0:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"PERSISTENCE_INVALID", "Persisted binding state is invalid.")
	var binding: AISActionBinding = _bindings_by_id[binding_id]
	if binding.definition.maximum_uses != -1 and uses > binding.definition.maximum_uses:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"PERSISTENCE_INVALID", "Persisted uses exceed the definition maximum.")
	var state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
	state.enabled = enabled_value
	state.remaining_uses = uses
	state.cooldown_clock_policy = binding.definition.clock_policy
	if state.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.REALTIME:
		state.cooldown_deadline = float(Time.get_ticks_msec()) / 1000.0 + cooldown_remaining
		state.cooldown_remaining = 0.0
	else:
		state.cooldown_deadline = 0.0
		state.cooldown_remaining = cooldown_remaining
	_refresh_cooldown_processing()
	_emit_actions_changed()
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Binding state restored.")


func get_retained_progress(binding_id: StringName) -> float:
	if not _runtime_state_by_id.has(binding_id):
		return 0.0
	var binding: AISActionBinding = _bindings_by_id[binding_id]
	var state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
	if binding.definition.progress_policy != AISInteractionDefinition.ProgressPolicy.DECAY:
		return state.retained_progress
	var now := float(Time.get_ticks_msec()) / 1000.0
	var elapsed := maxf(0.0, now - state.retained_progress_timestamp)
	return state.retained_progress * clampf(1.0 - elapsed / binding.definition.progress_decay_seconds, 0.0, 1.0)


func set_retained_progress(binding_id: StringName, progress: float) -> AISInteractionResult:
	if not _runtime_state_by_id.has(binding_id) or not is_finite(progress) or progress < 0.0 or progress > 1.0:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Retained progress must reference a binding and fall within zero to one.")
	var state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
	state.retained_progress = progress
	state.retained_progress_timestamp = float(Time.get_ticks_msec()) / 1000.0
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Retained progress updated.")


func is_binding_available(binding_id: StringName) -> bool:
	if not _runtime_state_by_id.has(binding_id):
		return false
	var state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
	if not state.enabled or state.remaining_uses == 0:
		return false
	if state.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.REALTIME:
		return state.cooldown_deadline <= float(Time.get_ticks_msec()) / 1000.0
	return state.cooldown_remaining <= 0.0


func commit_binding_use(binding_id: StringName) -> AISInteractionResult:
	if not is_binding_available(binding_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"UNAVAILABLE", "Binding is disabled, exhausted or on cooldown.")
	var binding: AISActionBinding = _bindings_by_id[binding_id]
	var state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
	if state.remaining_uses > 0:
		state.remaining_uses -= 1
	var cooldown := float(binding.overrides.get(&"cooldown_seconds", binding.definition.cooldown_seconds))
	state.cooldown_clock_policy = binding.definition.clock_policy
	if state.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.REALTIME:
		state.cooldown_deadline = float(Time.get_ticks_msec()) / 1000.0 + cooldown
		state.cooldown_remaining = 0.0
	else:
		state.cooldown_deadline = 0.0
		state.cooldown_remaining = cooldown
	_refresh_cooldown_processing()
	_emit_actions_changed()
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Binding use committed.")


func _refresh_cooldown_processing() -> void:
	var should_process := false
	for state: AISBindingRuntimeState in _runtime_state_by_id.values():
		if state.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.GAME_SCALED and state.cooldown_remaining > 0.0:
			should_process = true
			break
	set_process(is_inside_tree() and should_process)


func _claim_world_scope(scope: Node) -> bool:
	if scope == null:
		return false
	if _world_scope != null and _world_scope != scope:
		return false
	_world_scope = scope
	return true


func _release_world_scope(scope: Node) -> void:
	if _world_scope == scope:
		_world_scope = null


func _get_world_scope() -> Node:
	return _world_scope


func _emit_actions_changed() -> void:
	var visible_ids: Array[StringName] = []
	if enabled:
		for binding_id: StringName in _binding_order:
			var runtime_state: AISBindingRuntimeState = _runtime_state_by_id[binding_id]
			if runtime_state.enabled and runtime_state.remaining_uses != 0:
				visible_ids.append(binding_id)
	actions_changed.emit(self, visible_ids)


static func _result(status: int, code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(status, code, message)
