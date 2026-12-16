extends RefCounted

class StubCondition extends AISInteractionCondition:
	var value := true
	var calls := 0
	func evaluate_in(_evaluation: AISConditionEvaluation) -> AISConditionResult:
		calls += 1
		return success() if value else failure(&"REQUIREMENT_FAILED", "Requirement was not met.", &"condition.requirement_failed", {"calls": calls})

static func run(runner: Object) -> void:
	var yes := StubCondition.new()
	var no := StubCondition.new()
	no.value = false
	var all := AISConditionGroup.new()
	all.conditions = [yes, no]
	var all_result := AISConditionEvaluation.new().evaluate(all)
	runner.check(not all_result.passed and all_result.reason_code == &"REQUIREMENT_FAILED", "ALL group returns the structured first failure")
	runner.check(all_result.children.size() == 2, "group result preserves child outcomes")
	var any := AISConditionGroup.new()
	any.operator = AISConditionGroup.Operator.ANY
	any.conditions = [no, yes]
	runner.check(AISConditionEvaluation.new().evaluate(any).passed, "ANY group passes when one child passes")
	var not_group := AISConditionGroup.new()
	not_group.operator = AISConditionGroup.Operator.NOT
	not_group.conditions = [no]
	runner.check(AISConditionEvaluation.new().evaluate(not_group).passed, "NOT group inverts one child")
	var nested := AISConditionGroup.new()
	nested.operator = AISConditionGroup.Operator.ALL
	nested.conditions = [any, not_group]
	runner.check(AISConditionEvaluation.new().evaluate(nested).passed, "nested boolean groups evaluate compositionally")
	var bad_not := AISConditionGroup.new()
	bad_not.operator = AISConditionGroup.Operator.NOT
	bad_not.conditions = [yes, no]
	runner.check(bad_not.validate_configuration().code == &"INVALID_CONFIGURATION", "NOT group enforces one child")
	var cycle_a := AISConditionGroup.new()
	var cycle_b := AISConditionGroup.new()
	cycle_a.conditions = [cycle_b]
	cycle_b.conditions = [cycle_a]
	runner.check(cycle_a.validate_configuration().code == &"INVALID_CONFIGURATION", "cyclic condition trees are rejected")
	cycle_a.conditions.clear()
	cycle_b.conditions.clear()
	var cached := StubCondition.new()
	cached.cache_policy = AISInteractionCondition.CachePolicy.REQUEST_LOCAL
	var cached_group := AISConditionGroup.new()
	cached_group.conditions = [cached, cached]
	var cached_eval := AISConditionEvaluation.new()
	cached_eval.evaluate(cached_group)
	runner.check(cached.calls == 1, "request-local cache avoids duplicate evaluation only within a single scope")
	var second_eval := AISConditionEvaluation.new()
	second_eval.evaluate(cached)
	runner.check(cached.calls == 2, "request-local cache expires after evaluation scope")
	var preview_probe := StubCondition.new()
	var before := preview_probe.calls
	AISConditionEvaluation.new(null, true).evaluate(preview_probe)
	runner.check(preview_probe.calls == before + 1, "preview performs a read-only condition evaluation without external mutation")
	yes = null
	no = null
	all = null
	any = null
	not_group = null
	nested = null
	bad_not = null
	cycle_a = null
	cycle_b = null
	cached = null
	cached_group = null
	preview_probe = null
