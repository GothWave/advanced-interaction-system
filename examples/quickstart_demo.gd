extends Node

class MarkInteractedEffect extends AISInteractionEffect:
	func commit(context: AISInteractionContext) -> AISInteractionResult:
		context.target.set_meta("last_interaction", String(context.binding.binding_id))
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Quickstart interaction recorded.")


var last_result: AISInteractionResult
var demo_target: AISInteractableComponent


func _ready() -> void:
	var world := AISInteractionWorld.new()
	add_child(world)
	var interactor := AISInteractorComponent.new()
	interactor.persistent_id = &"quickstart_player"
	add_child(interactor)
	demo_target = AISInteractableComponent.new()
	add_child(demo_target)
	var registered_actor := world.register_interactor(interactor)
	var registered_target := world.register_interactable(&"quickstart_target", demo_target)
	if registered_actor.code != &"OK" or registered_target.code != &"OK":
		last_result = registered_actor if registered_actor.code != &"OK" else registered_target
		return
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"quickstart.record"
	definition.label = "Record interaction"
	definition.maximum_uses = 1
	definition.effects = [MarkInteractedEffect.new()]
	var binding := AISActionBinding.new()
	binding.binding_id = &"record_once"
	binding.definition = definition
	var registered_binding := demo_target.register_binding(binding)
	if registered_binding.code != &"OK":
		last_result = registered_binding
		return
	var executor := AISInstantActionExecutor.new()
	add_child(executor)
	world.set_request_handler(Callable(executor, "execute"))
	last_result = interactor.request_interaction(binding, demo_target)
	print("AIS quickstart: %s (%s)" % [last_result.code, demo_target.get_meta("last_interaction", "")])
