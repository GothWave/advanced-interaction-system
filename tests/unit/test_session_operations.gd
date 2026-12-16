extends RefCounted

class FakeBridge extends AISExternalOperationBridge:
	var synchronous := false
	var requests: Array[AISExternalOperationRequest] = []
	var cancellations: Array[StringName] = []
	func request_operation(request: AISExternalOperationRequest) -> AISInteractionResult:
		requests.append(request)
		if synchronous:
			operation_completed.emit(request.operation_id, AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "synchronous"))
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK")
	func cancel_operation(operation_id: StringName, _reason: StringName) -> AISInteractionResult:
		cancellations.append(operation_id)
		return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")

static func run(runner: Object) -> void:
	var root := Node.new()
	runner.root.add_child(root)
	var target := AISInteractableComponent.new()
	root.add_child(target)
	var actor := AISInteractorComponent.new()
	root.add_child(actor)
	var definition := AISInteractionDefinition.new()
	definition.action_id = &"operation.test"
	definition.label = "Operation"
	var binding := AISActionBinding.new()
	binding.binding_id = &"operation_test"
	binding.definition = definition
	target.register_binding(binding)
	var context := AISInteractionContext.create(&"operation_context", actor, target, binding)
	var manager := AISInteractionSessionManager.new()
	root.add_child(manager)
	var bridge := FakeBridge.new()
	var coordinator := AISSessionOperationCoordinator.new()
	coordinator.session_manager = manager
	coordinator.bridge = bridge
	root.add_child(coordinator)
	var completed: Array[StringName] = []
	coordinator.operation_completed.connect(func(_session_id: StringName, operation_id: StringName, _result: AISInteractionResult) -> void: completed.append(operation_id))
	var sync_session := manager.start_session(context)
	bridge.synchronous = true
	var sync_dispatch := coordinator.request_operation(sync_session.session_id, &"align", 2.0, &"open_door")
	runner.check(sync_dispatch.code == &"OK" and completed.size() == 1, "synchronous completion correlates because ID is registered before dispatch")
	bridge.synchronous = false
	var delayed_session := manager.start_session(context)
	var delayed_dispatch := coordinator.request_operation(delayed_session.session_id, &"animate", 2.0)
	var delayed_id: StringName = delayed_dispatch.data.operation_id
	bridge.operation_completed.emit(delayed_id, AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "delayed"))
	bridge.operation_completed.emit(delayed_id, AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "duplicate"))
	runner.check(completed.size() == 2 and not delayed_session.session_id.is_empty() and not manager.get_session(delayed_session.session_id).pending_operations.has(delayed_id), "delayed and duplicate callbacks complete exactly once")
	var timeout_session := manager.start_session(context)
	var timeout_dispatch := coordinator.request_operation(timeout_session.session_id, &"align", 0.5)
	var timeout_id: StringName = timeout_dispatch.data.operation_id
	var failed: Array[StringName] = []
	coordinator.operation_failed.connect(func(_session_id: StringName, operation_id: StringName, code: StringName, _message: String) -> void:
		if code == &"TIMEOUT": failed.append(operation_id)
	)
	coordinator.tick(float(Time.get_ticks_usec()) / 1000000.0 + 1.0)
	runner.check(failed == [timeout_id] and bridge.cancellations.has(timeout_id), "operation timeout cancels adapter work and emits a structured failure")
	bridge.operation_completed.emit(timeout_id, AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK"))
	runner.check(failed.size() == 1 and completed.size() == 2, "late callback after timeout is ignored")
	var cancelled_session := manager.start_session(context)
	var cancelled_dispatch := coordinator.request_operation(cancelled_session.session_id, &"align", 2.0)
	var cancelled_id: StringName = cancelled_dispatch.data.operation_id
	manager.cancel_session(cancelled_session.session_id)
	runner.check(bridge.cancellations.has(cancelled_id), "terminal session cleanup cancels its pending external operation")
	bridge.operation_completed.emit(cancelled_id, AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK"))
	runner.check(completed.size() == 2, "callback after session cancellation is ignored")
	root.free()
