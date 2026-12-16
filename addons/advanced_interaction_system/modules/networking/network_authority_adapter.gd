class_name AISNetworkAuthorityAdapter
extends AISInteractionAuthority

## Server-side, transport-neutral intent handler. A transport RPC should pass
## its authenticated sender ID to process_intent; clients never submit results.

var multiplayer_api: MultiplayerAPI
var world: AISInteractionWorld
var executor: AISInstantActionExecutor
var session_manager: AISInteractionSessionManager
var _peer_interactor_ids: Dictionary = {}

var _last_sequence_by_peer: Dictionary = {}
var _responses_by_peer: Dictionary = {}
var _generation_by_peer: Dictionary = {}
var _active_peer_id := 0


func validate_request(context: AISInteractionContext) -> AISInteractionResult:
	if not _is_server():
		return _error(&"UNAUTHORIZED", "Only the server may authorize interaction effects.")
	if context == null or not context.is_valid() or _active_peer_id <= 0:
		return _error(&"UNAUTHORIZED", "Request is not executing inside an authenticated peer intent.")
	var expected_interactor: Variant = _peer_interactor_ids.get(_active_peer_id, &"")
	if not AISInteractionTypes.is_valid_identifier(expected_interactor) or context.interactor.persistent_id != StringName(expected_interactor):
		return _error(&"UNAUTHORIZED", "Peer identity does not own the requested interactor.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "Server authorized the peer intent.")


func process_intent(
	peer_id: int,
	sequence: int,
	interactor_id: Variant,
	object_id: Variant,
	binding_id: Variant,
	input_payload: Variant = null
) -> AISInteractionResult:
	if not _is_server():
		return _error(&"UNAUTHORIZED", "Client instances cannot process authoritative intents.")
	if peer_id <= 0 or not _peer_interactor_ids.has(peer_id):
		return _error(&"UNAUTHORIZED", "Peer is not authenticated for interaction requests.")
	var peer_cache: Dictionary = _responses_by_peer.get(peer_id, {})
	if peer_cache.has(sequence):
		return AISInteractionResult.from_dictionary(peer_cache[sequence])
	var last_sequence := int(_last_sequence_by_peer.get(peer_id, 0))
	if sequence <= last_sequence:
		return _error(&"CONFLICT", "Intent sequence is stale or already evicted.")
	_last_sequence_by_peer[peer_id] = sequence
	var result := _execute_intent(peer_id, sequence, interactor_id, object_id, binding_id, input_payload)
	peer_cache[sequence] = result.to_dictionary()
	while peer_cache.size() > 128:
		var oldest_sequence := int(peer_cache.keys().min())
		peer_cache.erase(oldest_sequence)
	_responses_by_peer[peer_id] = peer_cache
	return result


func connect_peer(peer_id: int, interactor_id: Variant) -> AISInteractionResult:
	if not _is_server():
		return _error(&"UNAUTHORIZED", "Only the server may bind a peer to an interactor.")
	if peer_id <= 0 or not AISInteractionTypes.is_valid_identifier(interactor_id) or world == null or world.get_interactor_by_stable_id(StringName(interactor_id)) == null:
		return _error(&"INVALID_ARGUMENT", "Peer ID or interactor stable ID is invalid or unresolved.")
	if _peer_interactor_ids.has(peer_id):
		return _error(&"CONFLICT", "Peer already has an interactor mapping.")
	for mapped_interactor: Variant in _peer_interactor_ids.values():
		if StringName(mapped_interactor) == StringName(interactor_id):
			return _error(&"CONFLICT", "Interactor is already mapped to another peer.")
	_generation_by_peer[peer_id] = int(_generation_by_peer.get(peer_id, 0)) + 1
	_peer_interactor_ids[peer_id] = StringName(interactor_id)
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.ACCEPTED, &"OK", "Peer identity mapped for this connection generation.", {"generation": _generation_by_peer[peer_id]})


func disconnect_peer(peer_id: int) -> AISInteractionResult:
	if peer_id <= 0 or not _peer_interactor_ids.has(peer_id):
		return _error(&"NOT_FOUND", "Peer is not connected to this authority adapter.")
	var interactor_id := StringName(_peer_interactor_ids[peer_id])
	_peer_interactor_ids.erase(peer_id)
	_last_sequence_by_peer.erase(peer_id)
	_responses_by_peer.erase(peer_id)
	if session_manager != null:
		for session: AISInteractionSession in session_manager.get_all_sessions():
			if session.context != null and session.context.interactor is AISInteractorComponent and session.context.interactor.persistent_id == interactor_id:
				session_manager.cancel_session(session.session_id, &"peer_disconnected")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", "Peer identity and owned sessions were cleared.")


func _execute_intent(peer_id: int, sequence: int, interactor_id: Variant, object_id: Variant, binding_id: Variant, input_payload: Variant) -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(interactor_id) or not AISInteractionTypes.is_valid_identifier(object_id) or not AISInteractionTypes.is_valid_identifier(binding_id) or not AISInteractionTypes.is_safe_payload_value(input_payload):
		return _error(&"INVALID_ARGUMENT", "Intent stable IDs or input payload are malformed.")
	if StringName(_peer_interactor_ids[peer_id]) != StringName(interactor_id):
		return _error(&"UNAUTHORIZED", "Peer identity does not match the supplied interactor ID.")
	if world == null or not is_instance_valid(world) or executor == null or not is_instance_valid(executor):
		return _error(&"ADAPTER_UNAVAILABLE", "Server world or instant executor is not configured.")
	var actor := world.get_interactor_by_stable_id(StringName(interactor_id))
	var target := world.get_interactable(StringName(object_id))
	if actor == null or target == null:
		return _error(&"NOT_FOUND", "Stable interactor or object ID was not found in this world.")
	var binding: AISActionBinding
	for candidate: AISActionBinding in target.get_registered_bindings():
		if candidate.binding_id == StringName(binding_id):
			binding = candidate
			break
	if binding == null:
		return _error(&"NOT_FOUND", "Stable binding ID was not found on the requested object.")
	var capability_snapshot: Dictionary = {}
	for capability_id: StringName in actor.capabilities:
		capability_snapshot[capability_id] = true
	var context := AISInteractionContext.create(
		StringName("net_%d_%d_%d_%d" % [get_instance_id(), peer_id, int(_generation_by_peer.get(peer_id, 1)), sequence]), actor, target, binding,
		input_payload, null, world, capability_snapshot
	)
	if not context.is_valid():
		return _error(&"INVALID_CONTEXT", "Server rejected the resolved intent context.")
	var previous_authority := executor.authority
	executor.authority = self
	_active_peer_id = peer_id
	var result := executor.execute(context)
	_active_peer_id = 0
	executor.authority = previous_authority
	return result


func _is_server() -> bool:
	return multiplayer_api != null and multiplayer_api.is_server()


static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
