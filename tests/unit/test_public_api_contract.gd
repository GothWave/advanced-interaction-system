extends RefCounted

static func run(runner: Object) -> void:
	var context := AISInteractionContext.new()
	var world := AISInteractionWorld.new()
	var interactor := AISInteractorComponent.new()
	var target := AISInteractableComponent.new()
	var sessions := AISInteractionSessionManager.new()
	var network := AISNetworkAuthorityAdapter.new()
	runner.check(_has_method(context, "validate_references") and _has_method(context, "get_input_payload"), "context contract exposes typed validation and snapshot accessors")
	runner.check(_has_method(world, "register_interactor") and _has_method(world, "register_interactable") and _has_method(world, "get_interactable"), "world contract exposes explicit scoped registration and lookup")
	runner.check(_has_method(interactor, "request_interaction") and _has_method(interactor, "query_actions"), "interactor contract exposes request and query facade")
	runner.check(_has_method(target, "register_binding") and _has_method(target, "get_binding_runtime_state"), "interactable contract exposes binding lifecycle and state snapshots")
	runner.check(_has_method(sessions, "start_session") and _has_method(sessions, "cancel_session") and _has_method(sessions, "get_all_sessions"), "session manager contract exposes lifecycle operations and copied session list")
	var network_source := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/modules/networking/network_authority_adapter.gd")
	runner.check(_has_method(network, "connect_peer") and _has_method(network, "process_intent") and _has_method(network, "disconnect_peer") and network_source.contains("var _peer_interactor_ids") and not network_source.contains("var peer_interactor_ids"), "network contract exposes peer lifecycle while keeping mapping storage internal")
	var interactor_source := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/core/components/interactor_component.gd")
	var session_source := FileAccess.get_file_as_string("res://addons/advanced_interaction_system/core/sessions/session_manager.gd")
	runner.check(interactor_source.contains("binding: AISActionBinding,") and interactor_source.contains("target: AISInteractableComponent,") and interactor_source.contains("payload: Variant = null,") and session_source.contains("context: AISInteractionContext, timeout_seconds: float = 30.0"), "public request and session signatures retain their audited argument types")
	var version := FileAccess.get_file_as_string("res://API_VERSION").strip_edges()
	var changelog := FileAccess.get_file_as_string("res://docs/contracts/api-changelog.md")
	var current_heading := ""
	for line: String in changelog.split("\n"):
		if line.begins_with("## "):
			current_heading = line.trim_prefix("## ").split(" — ")[0]
	var version_parts := version.split(".")
	var version_is_numeric := version_parts.size() == 3
	for part: String in version_parts:
		version_is_numeric = version_is_numeric and part.is_valid_int()
	runner.check(version_is_numeric and current_heading == version, "API_VERSION matches the latest changelog entry")
	var contract := FileAccess.get_file_as_string("res://docs/contracts/core-api.md")
	runner.check(contract.contains("schema version 1") and contract.contains("No schema 0 migration") and contract.contains("0.2.0"), "public contract documents save schema and current version policy")
	world.free()
	interactor.free()
	target.free()
	sessions.free()


static func _has_method(instance: Object, method_name: String) -> bool:
	for descriptor: Dictionary in instance.get_method_list():
		if descriptor.get("name") == method_name:
			return true
	return false
