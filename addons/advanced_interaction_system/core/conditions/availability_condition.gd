class_name AISAvailabilityCondition
extends AISInteractionCondition

func evaluate_in(evaluation: AISConditionEvaluation) -> AISConditionResult:
	var context := evaluation.interaction_context
	if context == null or not context.is_valid() or not (context.target is AISInteractableComponent):
		return failure(&"INVALID_CONTEXT", "Availability condition requires a valid target context.")
	var target := context.target as AISInteractableComponent
	var state := target.get_binding_runtime_state(context.binding.binding_id)
	if state == null:
		return failure(&"UNAVAILABLE", "Binding runtime state is unavailable.")
	if not state.enabled or state.remaining_uses == 0:
		return failure(&"UNAVAILABLE", "Binding is disabled or exhausted.")
	if not target.is_binding_available(context.binding.binding_id):
		var remaining := state.cooldown_remaining
		if state.cooldown_clock_policy == AISInteractionTypes.ClockPolicy.REALTIME:
			remaining = maxf(0.0, state.cooldown_deadline - float(Time.get_ticks_msec()) / 1000.0)
		return failure(&"COOLDOWN", "Binding is on cooldown.", &"condition.cooldown", {"remaining": remaining})
	return success()
