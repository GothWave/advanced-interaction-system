class_name AISInteractionWorld
extends Node

signal interactor_registered(interactor: AISInteractorComponent)
signal interactor_unregistered(instance_id: int)
signal interactable_registered(object_id: StringName, target: AISInteractableComponent)
signal interactable_unregistered(object_id: StringName)

var _interactors: Dictionary = {}
var _interactor_order: Array[int] = []
var _interactables: Dictionary = {}
var _interactable_by_instance: Dictionary = {}
var _interactable_order: Array[StringName] = []
var _request_handler: Callable


func _exit_tree() -> void:
	for instance_id: int in _interactor_order.duplicate():
		_drop_interactor(instance_id)
	for object_id: StringName in _interactable_order.duplicate():
		_drop_interactable(object_id)
	_request_handler = Callable()


func set_request_handler(handler: Callable) -> AISInteractionResult:
	if handler.is_valid() and handler.get_argument_count() != 1:
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "World request handler must accept one context argument.")
	_request_handler = handler
	for instance_id: int in _interactor_order:
		var entry: Dictionary = _interactors[instance_id]
		var interactor: AISInteractorComponent = entry.reference.get_ref()
		if interactor == null or not is_instance_valid(interactor):
			continue
		if _request_handler.is_valid():
			var result := interactor.set_request_handler(_request_handler)
			if result.code != &"OK":
				return result
			entry.handler_applied = true
		else:
			if entry.handler_applied:
				interactor.set_request_handler(Callable())
			entry.handler_applied = false
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "World request handler updated.")


func register_interactor(interactor: AISInteractorComponent) -> AISInteractionResult:
	if not is_inside_tree():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "World must enter the scene tree before registration.")
	if interactor == null or not is_instance_valid(interactor) or interactor.is_queued_for_deletion():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Interactor must be a live Node.")
	if not interactor.is_inside_tree():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Interactor must enter the scene tree before registration.")
	if interactor.persistent_id != &"" and not AISInteractionTypes.is_valid_identifier(interactor.persistent_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Interactor persistent ID is invalid.")
	if interactor.persistent_id != &"":
		for registered_id: int in _interactor_order:
			var registered := get_interactor(registered_id)
			if registered != null and registered.persistent_id == interactor.persistent_id and registered != interactor:
				return _result(AISInteractionTypes.ResultStatus.REJECTED, &"DUPLICATE_ID", "Interactor persistent ID is already registered in this world.")
	var instance_id := interactor.get_instance_id()
	if _interactors.has(instance_id):
		return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactor is already registered.")
	if not interactor._claim_world_scope(self):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"CONFLICT", "Interactor is already assigned to another world.")
	var callback := Callable(self, "_on_interactor_tree_exiting").bind(instance_id)
	interactor.tree_exiting.connect(callback)
	var entry := {"reference": weakref(interactor), "callback": callback, "handler_applied": false}
	if _request_handler.is_valid():
		var handler_result := interactor.set_request_handler(_request_handler)
		if handler_result.code != &"OK":
			interactor.tree_exiting.disconnect(callback)
			interactor._release_world_scope(self)
			return handler_result
		entry.handler_applied = true
	_interactors[instance_id] = entry
	_interactor_order.append(instance_id)
	interactor_registered.emit(interactor)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactor registered.")


func unregister_interactor(interactor: AISInteractorComponent) -> AISInteractionResult:
	if interactor == null or not is_instance_valid(interactor):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Interactor reference is invalid.")
	var instance_id := interactor.get_instance_id()
	if not _interactors.has(instance_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Interactor is not registered in this world.")
	_drop_interactor(instance_id)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactor unregistered.")


func register_interactable(object_id: StringName, target: AISInteractableComponent) -> AISInteractionResult:
	if not is_inside_tree():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_STATE", "World must enter the scene tree before registration.")
	if not AISInteractionTypes.is_valid_identifier(object_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Object ID must be a stable identifier.")
	if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"STALE_REFERENCE", "Interactable must be a live Node.")
	if not target.is_inside_tree():
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Interactable must enter the scene tree before registration.")
	if _interactables.has(object_id):
		var current: AISInteractableComponent = _interactables[object_id].reference.get_ref()
		if current == target:
			return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactable is already registered.")
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"DUPLICATE_ID", "Object ID is already registered in this world.")
	var instance_id := target.get_instance_id()
	if _interactable_by_instance.has(instance_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"DUPLICATE_ID", "Interactable already has a world-local stable ID.")
	if not target._claim_world_scope(self):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"CONFLICT", "Interactable is already assigned to another world.")
	var callback := Callable(self, "_on_interactable_tree_exiting").bind(object_id)
	target.tree_exiting.connect(callback)
	_interactables[object_id] = {"reference": weakref(target), "callback": callback, "instance_id": instance_id}
	_interactable_by_instance[instance_id] = object_id
	_interactable_order.append(object_id)
	interactable_registered.emit(object_id, target)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactable registered.")


func unregister_interactable(object_id: StringName) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(object_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"INVALID_ARGUMENT", "Object ID is invalid.")
	if not _interactables.has(object_id):
		return _result(AISInteractionTypes.ResultStatus.REJECTED, &"NOT_FOUND", "Object ID is not registered in this world.")
	_drop_interactable(object_id)
	return _result(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Interactable unregistered.")


func get_interactable(object_id: StringName) -> AISInteractableComponent:
	if not _interactables.has(object_id):
		return null
	var target: AISInteractableComponent = _interactables[object_id].reference.get_ref()
	if target == null or not is_instance_valid(target) or target.is_queued_for_deletion():
		_drop_interactable(object_id)
		return null
	return target


func get_object_id(target: AISInteractableComponent) -> StringName:
	if target == null or not is_instance_valid(target):
		return &""
	return _interactable_by_instance.get(target.get_instance_id(), &"")


func get_interactor_by_stable_id(interactor_id: StringName) -> AISInteractorComponent:
	if not AISInteractionTypes.is_valid_identifier(interactor_id):
		return null
	for instance_id: int in _interactor_order.duplicate():
		var interactor := get_interactor(instance_id)
		if interactor != null and interactor.persistent_id == interactor_id:
			return interactor
	return null


func get_interactor(instance_id: int) -> AISInteractorComponent:
	if not _interactors.has(instance_id):
		return null
	var interactor: AISInteractorComponent = _interactors[instance_id].reference.get_ref()
	if interactor == null or not is_instance_valid(interactor) or interactor.is_queued_for_deletion():
		_drop_interactor(instance_id)
		return null
	return interactor


func get_registered_interactables() -> Array[AISInteractableComponent]:
	var snapshot: Array[AISInteractableComponent] = []
	for object_id: StringName in _interactable_order.duplicate():
		var target := get_interactable(object_id)
		if target != null:
			snapshot.append(target)
	return snapshot


func get_registered_interactors() -> Array[AISInteractorComponent]:
	var snapshot: Array[AISInteractorComponent] = []
	for instance_id: int in _interactor_order.duplicate():
		var interactor := get_interactor(instance_id)
		if interactor != null:
			snapshot.append(interactor)
	return snapshot


func _on_interactor_tree_exiting(instance_id: int) -> void:
	_drop_interactor(instance_id)


func _on_interactable_tree_exiting(object_id: StringName) -> void:
	_drop_interactable(object_id)


func _drop_interactor(instance_id: int) -> void:
	if not _interactors.has(instance_id):
		return
	var entry: Dictionary = _interactors[instance_id]
	var reference: WeakRef = entry.reference
	var interactor: AISInteractorComponent = reference.get_ref()
	if interactor != null and is_instance_valid(interactor):
		var callback: Callable = entry.callback
		if interactor.tree_exiting.is_connected(callback):
			interactor.tree_exiting.disconnect(callback)
		if entry.handler_applied:
			interactor.set_request_handler(Callable())
		interactor._release_world_scope(self)
	_interactors.erase(instance_id)
	_interactor_order.erase(instance_id)
	interactor_unregistered.emit(instance_id)


func _drop_interactable(object_id: StringName) -> void:
	if not _interactables.has(object_id):
		return
	var entry: Dictionary = _interactables[object_id]
	var target: AISInteractableComponent = entry.reference.get_ref()
	if target != null and is_instance_valid(target):
		var callback: Callable = entry.callback
		if target.tree_exiting.is_connected(callback):
			target.tree_exiting.disconnect(callback)
		target._release_world_scope(self)
	_interactable_by_instance.erase(entry.instance_id)
	_interactables.erase(object_id)
	_interactable_order.erase(object_id)
	interactable_unregistered.emit(object_id)


static func _result(status: int, code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(status, code, message)
