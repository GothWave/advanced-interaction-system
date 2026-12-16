class_name AISInteractionEffectTransaction
extends RefCounted

static func execute(effects: Array[Resource], context: AISInteractionContext) -> AISInteractionResult:
	if context == null or not context.is_valid():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONTEXT", "Effect transaction requires a valid context.")
	var typed_effects: Array[AISInteractionEffect] = []
	for resource: Resource in effects:
		if not (resource is AISInteractionEffect):
			return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "All effects must implement AISInteractionEffect.")
		typed_effects.append(resource as AISInteractionEffect)
	for effect: AISInteractionEffect in typed_effects:
		var prepared := effect.prepare(context)
		if prepared == null or not prepared.is_valid() or prepared.code != &"OK":
			return prepared if prepared != null and prepared.is_valid() else _result(AISInteractionTypes.ResultStatus.FAILED, &"INVALID_RESULT", "Effect preparation returned an invalid result.")
	var committed: Array[Dictionary] = []
	for effect: AISInteractionEffect in typed_effects:
		var commit_result := effect.commit(context)
		if commit_result != null and commit_result.is_valid() and commit_result.code == &"OK":
			committed.append({"effect": effect, "result": commit_result})
			continue
		var cleanup: Array[Dictionary] = []
		var partial := false
		var reverse_committed := committed.duplicate()
		reverse_committed.reverse()
		for entry: Dictionary in reverse_committed:
			var prior: AISInteractionEffect = entry.effect
			if not prior.is_compensatable():
				partial = true
				continue
			var compensation := prior.compensate(context, entry.result)
			cleanup.append({"code": compensation.code if compensation != null else &"INVALID_RESULT"})
			if compensation == null or not compensation.is_valid() or compensation.code != &"OK":
				partial = true
		return AISInteractionResult.make(
			AISInteractionTypes.ResultStatus.FAILED,
			&"PARTIAL_COMMIT" if partial else &"EFFECT_COMMIT_FAILED",
			"Effect commit failed; completed reversible effects were compensated where possible.",
			{"failed_effect": effect.resource_name, "compensation": cleanup}
		)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Effect transaction committed.")

static func _result(status: int, code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(status, code, message)
