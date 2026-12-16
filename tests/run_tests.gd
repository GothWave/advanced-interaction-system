extends SceneTree

const TEST_SCRIPTS: Array[String] = [
	"res://tests/unit/test_project_setup.gd",
	"res://tests/unit/test_core_dependency_boundary.gd",
	"res://tests/unit/test_shared_types.gd",
	"res://tests/unit/test_definitions.gd",
	"res://tests/unit/test_context.gd",
	"res://tests/unit/test_interactable_component.gd",
	"res://tests/unit/test_points_and_proxies.gd",
	"res://tests/unit/test_interactor_component.gd",
	"res://tests/unit/test_interaction_world.gd",
	"res://tests/unit/test_detection_contracts.gd",
	"res://tests/unit/test_selection.gd",
	"res://tests/unit/test_condition_framework.gd",
	"res://tests/unit/test_builtin_conditions.gd",
	"res://tests/unit/test_execution_contracts.gd",
	"res://tests/unit/test_session_lifecycle.gd",
	"res://tests/unit/test_instant_actions.gd",
	"res://tests/unit/test_progress_actions.gd",
	"res://tests/unit/test_continuous_actions.gd",
	"res://tests/unit/test_session_operations.gd",
	"res://tests/unit/test_multi_stage_actions.gd",
	"res://tests/unit/test_effects_and_chaining.gd",
	"res://tests/unit/test_channels.gd",
	"res://tests/unit/test_ownership.gd",
	"res://tests/unit/test_reservations.gd",
	"res://tests/unit/test_cooldown_usage.gd",
	"res://tests/unit/test_persistence.gd",
	"res://tests/unit/test_reliability_gate.gd",
	"res://tests/unit/test_network_authority.gd",
	"res://tests/unit/test_public_api_contract.gd",
	"res://tests/unit/test_controller_bridge.gd",
	"res://tests/integration/test_core_lifecycle_scene.gd",
	"res://tests/unit/test_input_adapter.gd",
	"res://tests/unit/test_presentation.gd",
	"res://tests/unit/test_highlighting_audio.gd",
	"res://tests/unit/test_physics_module.gd",
	"res://tests/unit/test_mechanical_module.gd",
	"res://tests/unit/test_cooperative_module.gd",
	"res://tests/unit/test_editor_foundation.gd",
	"res://tests/unit/test_scene_validator.gd",
	"res://tests/unit/test_debug_module.gd",
	"res://tests/integration/test_demo_environments.gd",
	"res://tests/integration/test_example_objects.gd",
	"res://tests/integration/test_documentation_examples.gd",
	"res://tests/unit/test_release_metadata.gd",
]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for script_path: String in TEST_SCRIPTS:
		var test_script: Script = load(script_path)
		if test_script == null:
			check(false, "could not load %s" % script_path)
			continue
		await test_script.run(self)

	if OS.get_cmdline_user_args().has("--self-test-failure"):
		check(false, "deliberate runner self-test failure")

	print("Test summary: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
