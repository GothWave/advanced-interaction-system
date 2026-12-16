class_name AISIdentityCondition
extends AISInteractionCondition

enum IdentitySet { TAGS, CAPABILITIES, PERMISSIONS }

@export var identity_set: IdentitySet = IdentitySet.TAGS
@export var required_ids: Array[StringName] = []
@export var require_all: bool = true

func evaluate_in(evaluation: AISConditionEvaluation) -> AISConditionResult:
	var context := evaluation.interaction_context
	if context == null or not context.is_valid() or not (context.interactor is AISInteractorComponent):
		return failure(&"INVALID_CONTEXT", "Identity condition requires a valid interactor context.")
	var interactor := context.interactor as AISInteractorComponent
	var available: Array[StringName]
	match identity_set:
		IdentitySet.TAGS: available = interactor.tags
		IdentitySet.CAPABILITIES: available = interactor.capabilities
		IdentitySet.PERMISSIONS: available = interactor.permissions
	if required_ids.is_empty():
		return failure(&"INVALID_CONFIGURATION", "Identity condition requires at least one identifier.")
	for requested: StringName in required_ids:
		if not AISInteractionTypes.is_valid_identifier(requested):
			return failure(&"INVALID_CONFIGURATION", "Identity condition contains an invalid identifier.")
		var present := available.has(requested) if identity_set != IdentitySet.CAPABILITIES else context.has_capability(requested)
		if require_all and not present:
			return failure(&"IDENTITY_MISSING", "Required identity is missing.", &"condition.identity_missing", {"id": requested})
		if not require_all and present:
			return success()
	if not require_all:
		return failure(&"IDENTITY_MISSING", "None of the requested identities are present.")
	return success()
