class_name AISInteractionChainService
extends Node

var handler: Callable
var maximum_depth: int = 8

func submit(parent: AISInteractionContext, chain: AISInteractionChainContext, target: AISInteractableComponent, binding: AISActionBinding, payload: Variant = null, point: AISInteractionPoint3D = null) -> AISInteractionResult:
	if parent == null or not parent.is_valid() or target == null or not is_instance_valid(target) or binding == null or not is_instance_valid(binding):
		return _error(&"INVALID_CONTEXT", "Chain request contains an invalid participant.")
	if handler.is_valid() and handler.get_argument_count() != 2:
		return _error(&"INVALID_CONFIGURATION", "Chain handler must accept child context and chain context.")
	if not handler.is_valid():
		return _error(&"ADAPTER_UNAVAILABLE", "No chain handler is installed.")
	if parent.interactor is AISInteractorComponent and (parent.interactor as AISInteractorComponent)._get_world_scope() != target._get_world_scope():
		return _error(&"UNAUTHORIZED", "Chained target is outside the interactor's world.")
	var current := chain if chain != null else AISInteractionChainContext.new()
	if current.depth == 0:
		current.maximum_depth = maximum_depth
	var next := current.enter(target, binding)
	if next == null:
		return _error(&"CONFLICT", "Chained request repeats a visited target/binding or exceeds maximum depth.")
	var request_id := StringName("chain_%d_%d" % [parent.get_instance_id(), next.depth])
	var child_context := AISInteractionContext.create(request_id, parent.interactor, target, binding, payload, point, parent.world, parent.get_capability_snapshot())
	if not child_context.is_valid():
		return _error(&"INVALID_ARGUMENT", "Chained context failed validation.")
	var result: Variant = handler.call(child_context, next)
	if result is AISInteractionResult and result.is_valid():
		return result
	return _error(&"INTERNAL_ERROR", "Chain handler returned an invalid result.")

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
