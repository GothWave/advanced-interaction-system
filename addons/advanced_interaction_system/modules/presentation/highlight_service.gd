class_name AISHighlightService
extends Node

var _targets: Dictionary = {}
var _observers: Dictionary = {}

func set_highlight(observer_id: StringName, observer: Node, target: Node3D, overlay: Material, priority: int = 0) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(observer_id) or observer == null or not is_instance_valid(observer) or target == null or not is_instance_valid(target) or overlay == null:
		return _error(&"INVALID_ARGUMENT", "Observer, target, ID and overlay are required.")
	var observer_instance := observer.get_instance_id()
	var target_instance := target.get_instance_id()
	if not _observers.has(observer_id):
		var observer_callback := Callable(self, "_on_observer_tree_exiting").bind(observer_id)
		observer.tree_exiting.connect(observer_callback)
		_observers[observer_id] = {"reference": weakref(observer), "callback": observer_callback, "instance_id": observer_instance, "targets": {}}
	elif _observers[observer_id].instance_id != observer_instance:
		return _error(&"DUPLICATE_ID", "Observer ID is already owned by another observer.")
	if not _targets.has(target_instance):
		var target_callback := Callable(self, "_on_target_tree_exiting").bind(target_instance)
		target.tree_exiting.connect(target_callback)
		_targets[target_instance] = {"reference": weakref(target), "callback": target_callback, "visuals": _capture_visuals(target), "requests": {}}
	_targets[target_instance].requests[observer_id] = {"overlay": overlay, "priority": priority}
	_observers[observer_id].targets[target_instance] = true
	_apply_target(target_instance)
	return _ok("Highlight request registered.")

func remove_highlight(observer_id: StringName, target: Node3D) -> AISInteractionResult:
	if not _observers.has(observer_id) or target == null or not is_instance_valid(target):
		return _error(&"NOT_FOUND", "Observer or target highlight was not found.")
	_remove_request(observer_id, target.get_instance_id())
	return _ok("Highlight request removed.")

func remove_observer(observer_id: StringName) -> AISInteractionResult:
	if not _observers.has(observer_id):
		return _error(&"NOT_FOUND", "Observer is not registered.")
	_drop_observer(observer_id)
	return _ok("Observer highlights removed.")

func _capture_visuals(target: Node) -> Array[Dictionary]:
	var visuals: Array[Dictionary] = []
	_collect_visuals(target, visuals)
	return visuals

func _collect_visuals(node: Node, visuals: Array[Dictionary]) -> void:
	if node is GeometryInstance3D:
		visuals.append({"reference": weakref(node), "original": (node as GeometryInstance3D).material_overlay})
	for child: Node in node.get_children():
		_collect_visuals(child, visuals)

func _apply_target(target_instance: int) -> void:
	if not _targets.has(target_instance):
		return
	var requests: Dictionary = _targets[target_instance].requests
	if requests.is_empty():
		_restore_target(target_instance)
		return
	var observer_ids: Array = requests.keys()
	observer_ids.sort_custom(func(left: StringName, right: StringName) -> bool:
		var left_priority: int = requests[left].priority
		var right_priority: int = requests[right].priority
		return left_priority > right_priority if left_priority != right_priority else String(left) < String(right)
	)
	var overlay: Material = requests[observer_ids[0]].overlay
	for visual: Dictionary in _targets[target_instance].visuals:
		var instance: GeometryInstance3D = visual.reference.get_ref()
		if instance != null and is_instance_valid(instance):
			instance.material_overlay = overlay

func _restore_target(target_instance: int) -> void:
	if not _targets.has(target_instance):
		return
	for visual: Dictionary in _targets[target_instance].visuals:
		var instance: GeometryInstance3D = visual.reference.get_ref()
		if instance != null and is_instance_valid(instance):
			instance.material_overlay = visual.original
	_drop_target(target_instance)

func _remove_request(observer_id: StringName, target_instance: int) -> void:
	if _targets.has(target_instance):
		_targets[target_instance].requests.erase(observer_id)
		_apply_target(target_instance)
	if _observers.has(observer_id):
		_observers[observer_id].targets.erase(target_instance)
		if _observers[observer_id].targets.is_empty():
			_drop_observer_record(observer_id)

func _drop_observer(observer_id: StringName) -> void:
	if not _observers.has(observer_id):
		return
	var target_ids: Array = _observers[observer_id].targets.keys()
	for target_instance: int in target_ids:
		_remove_request(observer_id, target_instance)
	_drop_observer_record(observer_id)

func _drop_observer_record(observer_id: StringName) -> void:
	if not _observers.has(observer_id):
		return
	var observer: Node = _observers[observer_id].reference.get_ref()
	var callback: Callable = _observers[observer_id].callback
	if observer != null and is_instance_valid(observer) and observer.tree_exiting.is_connected(callback):
		observer.tree_exiting.disconnect(callback)
	_observers.erase(observer_id)

func _drop_target(target_instance: int) -> void:
	if not _targets.has(target_instance):
		return
	var target: Node = _targets[target_instance].reference.get_ref()
	var callback: Callable = _targets[target_instance].callback
	if target != null and is_instance_valid(target) and target.tree_exiting.is_connected(callback):
		target.tree_exiting.disconnect(callback)
	var observer_ids: Array = _targets[target_instance].requests.keys()
	for observer_id: StringName in observer_ids:
		if _observers.has(observer_id):
			_observers[observer_id].targets.erase(target_instance)
			if _observers[observer_id].targets.is_empty():
				_drop_observer_record(observer_id)
	_targets.erase(target_instance)

func _on_observer_tree_exiting(observer_id: StringName) -> void:
	_drop_observer(observer_id)

func _on_target_tree_exiting(target_instance: int) -> void:
	_drop_target(target_instance)

static func _ok(message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", message)

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
