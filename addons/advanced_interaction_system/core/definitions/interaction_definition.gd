class_name AISInteractionDefinition
extends Resource

@export var action_id: StringName = &""
@export var label: String = ""
@export var localization_key: StringName = &""
@export var icon: Texture2D
@export var mode: int = AISInteractionTypes.InteractionMode.INSTANT
enum ProgressPolicy { RESET, RETAIN, DECAY }
@export var progress_policy: ProgressPolicy = ProgressPolicy.RESET
@export_range(0.001, 86400.0, 0.001) var progress_decay_seconds: float = 5.0
@export var continuous_minimum: Variant = 0.0
@export var continuous_maximum: Variant = 1.0
@export_range(0.0, 3600.0, 0.01, "or_greater") var duration_seconds: float = 0.0
@export_range(1, 100000, 1, "or_greater") var repeat_count: int = 1
@export var conditions: Array[Resource] = []
@export var effects: Array[Resource] = []
@export var stages: Array[Resource] = []
@export var cancellation_policy: int = 15
@export_range(0.001, 86400.0, 0.001, "or_greater") var timeout_seconds: float = 30.0
@export var clock_policy: int = AISInteractionTypes.ClockPolicy.GAME_SCALED
@export var concurrency_policy: int = AISInteractionTypes.ConcurrencyPolicy.SHARED
@export var ownership_priority: float = 0.0
@export_range(1, 1024, 1, "or_greater") var capacity: int = 1
@export_range(0.0, 86400.0, 0.001, "or_greater") var cooldown_seconds: float = 0.0
@export var maximum_uses: int = -1
@export var resumable: bool = false
@export var channels: Array[StringName] = []
@export var tags: Array[StringName] = []
@export var metadata: Dictionary = {}


func validate_configuration() -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(action_id):
		return _configuration_error("Action ID must be a stable non-empty identifier.")
	if label.strip_edges().is_empty() and not AISInteractionTypes.is_valid_identifier(localization_key):
		return _configuration_error("Set a display label or a valid localization key.")
	if mode < AISInteractionTypes.InteractionMode.INSTANT or mode > AISInteractionTypes.InteractionMode.CUSTOM:
		return _configuration_error("Interaction mode is not supported.")
	if not is_finite(duration_seconds) or duration_seconds < 0.0:
		return _configuration_error("Duration must be finite and non-negative.")
	if mode == AISInteractionTypes.InteractionMode.HOLD and duration_seconds <= 0.0:
		return _configuration_error("Hold actions require a positive duration.")
	if progress_policy < ProgressPolicy.RESET or progress_policy > ProgressPolicy.DECAY or not is_finite(progress_decay_seconds) or progress_decay_seconds <= 0.0:
		return _configuration_error("Progress retention policy or decay duration is invalid.")
	if mode == AISInteractionTypes.InteractionMode.CONTINUOUS and not _continuous_bounds_are_valid():
		return _configuration_error("Continuous input bounds must be finite, matching numeric or vector types, and ordered.")
	if repeat_count < 1:
		return _configuration_error("Repeat count must be at least one.")
	if not is_finite(timeout_seconds) or timeout_seconds <= 0.0:
		return _configuration_error("Timeout must be finite and greater than zero.")
	if not _is_valid_clock_policy(clock_policy):
		return _configuration_error("Clock policy is not supported.")
	if not _is_valid_concurrency_policy(concurrency_policy):
		return _configuration_error("Concurrency policy is not supported.")
	if not is_finite(ownership_priority):
		return _configuration_error("Ownership priority must be finite.")
	if cancellation_policy < 0 or (cancellation_policy & ~15) != 0:
		return _configuration_error("Cancellation policy contains unknown flags.")
	if concurrency_policy == AISInteractionTypes.ConcurrencyPolicy.LIMITED_CAPACITY and capacity < 1:
		return _configuration_error("Limited-capacity actions require capacity of at least one.")
	if capacity < 1:
		return _configuration_error("Capacity must be at least one.")
	if not is_finite(cooldown_seconds) or cooldown_seconds < 0.0:
		return _configuration_error("Cooldown must be finite and non-negative.")
	if maximum_uses != -1 and maximum_uses < 1:
		return _configuration_error("Maximum uses must be -1 (unlimited) or at least one.")
	if not _has_unique_valid_ids(channels):
		return _configuration_error("Channels must be valid unique identifiers.")
	if not _has_unique_valid_ids(tags):
		return _configuration_error("Tags must be valid unique identifiers.")
	if not AISInteractionTypes.is_safe_payload_value(metadata):
		return _configuration_error("Metadata must contain only bounded primitive payload values.")
	if not _all_resources_are_valid_entries(conditions):
		return _configuration_error("Condition list contains an empty resource entry.")
	if not _all_resources_are_valid_entries(effects):
		return _configuration_error("Effect list contains an empty resource entry.")
	if not _all_resources_are_valid_entries(stages):
		return _configuration_error("Stage list contains an empty resource entry.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


static func _has_unique_valid_ids(values: Array[StringName]) -> bool:
	var seen: Dictionary = {}
	for value: StringName in values:
		if not AISInteractionTypes.is_valid_identifier(value) or seen.has(value):
			return false
		seen[value] = true
	return true


static func _all_resources_are_valid_entries(values: Array[Resource]) -> bool:
	for value: Resource in values:
		if value == null:
			return false
	return true


func _continuous_bounds_are_valid() -> bool:
	if typeof(continuous_minimum) != typeof(continuous_maximum):
		return false
	match typeof(continuous_minimum):
		TYPE_INT:
			return continuous_minimum <= continuous_maximum
		TYPE_FLOAT:
			return is_finite(continuous_minimum) and is_finite(continuous_maximum) and continuous_minimum <= continuous_maximum
		TYPE_VECTOR2:
			return _finite_vec2(continuous_minimum) and _finite_vec2(continuous_maximum) and continuous_minimum.x <= continuous_maximum.x and continuous_minimum.y <= continuous_maximum.y
		TYPE_VECTOR3:
			return continuous_minimum.is_finite() and continuous_maximum.is_finite() and continuous_minimum.x <= continuous_maximum.x and continuous_minimum.y <= continuous_maximum.y and continuous_minimum.z <= continuous_maximum.z
		TYPE_VECTOR4:
			return continuous_minimum.is_finite() and continuous_maximum.is_finite() and continuous_minimum.x <= continuous_maximum.x and continuous_minimum.y <= continuous_maximum.y and continuous_minimum.z <= continuous_maximum.z and continuous_minimum.w <= continuous_maximum.w
	return false


static func _finite_vec2(value: Vector2) -> bool:
	return is_finite(value.x) and is_finite(value.y)


static func _is_valid_clock_policy(value: int) -> bool:
	return value in [
		AISInteractionTypes.ClockPolicy.GAME_SCALED,
		AISInteractionTypes.ClockPolicy.REALTIME,
	]


static func _is_valid_concurrency_policy(value: int) -> bool:
	return value >= AISInteractionTypes.ConcurrencyPolicy.SHARED and value <= AISInteractionTypes.ConcurrencyPolicy.CUSTOM


static func _configuration_error(reason: String) -> AISInteractionResult:
	return AISInteractionResult.make(
		AISInteractionTypes.ResultStatus.REJECTED,
		&"INVALID_CONFIGURATION",
		reason
	)
