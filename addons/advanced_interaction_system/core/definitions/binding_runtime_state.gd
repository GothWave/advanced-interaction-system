class_name AISBindingRuntimeState
extends RefCounted

var binding_id: StringName = &""
var enabled: bool = true
var remaining_uses: int = -1
var cooldown_deadline: float = 0.0
var cooldown_remaining: float = 0.0
var cooldown_clock_policy: int = AISInteractionTypes.ClockPolicy.GAME_SCALED
var retained_progress: float = 0.0
var retained_progress_timestamp: float = 0.0


static func create(binding: AISActionBinding) -> AISBindingRuntimeState:
	if binding == null or binding.validate_configuration().code != &"OK":
		return null
	var state := AISBindingRuntimeState.new()
	state.binding_id = binding.binding_id
	state.remaining_uses = binding.definition.maximum_uses
	return state


func is_valid() -> bool:
	return (
		AISInteractionTypes.is_valid_identifier(binding_id)
		and remaining_uses >= -1
		and is_finite(cooldown_deadline)
		and cooldown_deadline >= 0.0
		and is_finite(cooldown_remaining)
		and cooldown_remaining >= 0.0
		and is_finite(retained_progress)
		and retained_progress >= 0.0
		and retained_progress <= 1.0
	)


func snapshot() -> AISBindingRuntimeState:
	var copy := AISBindingRuntimeState.new()
	copy.binding_id = binding_id
	copy.enabled = enabled
	copy.remaining_uses = remaining_uses
	copy.cooldown_deadline = cooldown_deadline
	copy.cooldown_remaining = cooldown_remaining
	copy.cooldown_clock_policy = cooldown_clock_policy
	copy.retained_progress = retained_progress
	copy.retained_progress_timestamp = retained_progress_timestamp
	return copy
