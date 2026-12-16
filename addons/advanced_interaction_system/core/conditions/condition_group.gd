class_name AISConditionGroup
extends AISInteractionCondition

enum Operator { ALL, ANY, NOT }

@export var operator: Operator = Operator.ALL
@export var conditions: Array[AISInteractionCondition] = []

func validate_configuration() -> AISInteractionResult:
	if operator == Operator.NOT and conditions.size() != 1:
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "NOT groups require exactly one child condition.")
	if conditions.is_empty():
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Condition groups require at least one child.")
	for condition: AISInteractionCondition in conditions:
		if condition == null:
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Condition group contains an empty child.")
		if condition == self:
			return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Condition group cannot contain itself.")
	if _contains_cycle(self, {}):
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_CONFIGURATION", "Condition group tree cannot contain a cycle.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func _contains_cycle(group: AISConditionGroup, visiting: Dictionary) -> bool:
	var instance_id := group.get_instance_id()
	if visiting.has(instance_id):
		return true
	visiting[instance_id] = true
	for child: AISInteractionCondition in group.conditions:
		if child is AISConditionGroup and _contains_cycle(child, visiting):
			return true
	visiting.erase(instance_id)
	return false

func evaluate_in(evaluation: AISConditionEvaluation) -> AISConditionResult:
	var validation := validate_configuration()
	if validation.code != &"OK":
		return failure(validation.code, validation.message)
	var output := AISConditionResult.new()
	output.passed = operator == Operator.ALL
	for condition: AISInteractionCondition in conditions:
		var child := evaluation.evaluate(condition)
		output.children.append(child)
		match operator:
			Operator.ALL:
				if not child.passed:
					output.passed = false
					output.reason_code = child.reason_code
					output.message = child.message
					break
			Operator.ANY:
				if child.passed:
					output.passed = true
					break
				output.passed = false
				output.reason_code = child.reason_code
				output.message = child.message
			Operator.NOT:
				output.passed = not child.passed
				if not output.passed:
					output.reason_code = child.reason_code
					output.message = child.message
	if output.passed:
		output.reason_code = &""
		output.message = ""
	return output
