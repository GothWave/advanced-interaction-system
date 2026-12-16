class_name AISMechanicalController
extends Node

signal value_changed(previous_value: float, current_value: float)

enum MechanismKind { DOOR, DRAWER, SWITCH, LEVER, VALVE }

@export var mechanism_id: StringName = &"mechanism"
@export var kind: MechanismKind = MechanismKind.DOOR
@export_range(-1000000.0, 1000000.0, 0.001) var minimum_value := 0.0
@export_range(-1000000.0, 1000000.0, 0.001) var maximum_value := 1.0
@export_range(-1000000.0, 1000000.0, 0.001) var initial_value := 0.0

var value := 0.0
var host_callback: Callable

func _ready() -> void:
	if validate_configuration().code != &"OK":
		push_warning("AISMechanicalController has invalid state limits.")
		return
	value = initial_value

func validate_configuration() -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(mechanism_id) or kind < MechanismKind.DOOR or kind > MechanismKind.VALVE:
		return _error(&"INVALID_CONFIGURATION", "Mechanism ID or kind is invalid.")
	if not is_finite(minimum_value) or not is_finite(maximum_value) or not is_finite(initial_value) or minimum_value >= maximum_value or initial_value < minimum_value or initial_value > maximum_value:
		return _error(&"INVALID_CONFIGURATION", "Mechanical state limits or initial value are invalid.")
	if kind == MechanismKind.SWITCH and (minimum_value != 0.0 or maximum_value != 1.0 or initial_value not in [0.0, 1.0]):
		return _error(&"INVALID_CONFIGURATION", "Switch state must use binary zero-to-one limits.")
	if host_callback.is_valid() and host_callback.get_argument_count() != 4:
		return _error(&"INVALID_CONFIGURATION", "Host callback must accept mechanism ID, kind, previous and next values.")
	return _ok("Mechanical configuration is valid.")

func set_value(next_value: float) -> AISInteractionResult:
	var configuration := validate_configuration()
	if configuration.code != &"OK":
		return configuration
	if not is_finite(next_value) or next_value < minimum_value or next_value > maximum_value:
		return _error(&"OUT_OF_RANGE", "Requested value is outside mechanical limits.")
	if is_equal_approx(next_value, value):
		return _ok("Mechanical state is unchanged.")
	if host_callback.is_valid():
		var host_result: Variant = host_callback.call(mechanism_id, kind, value, next_value)
		if not (host_result is AISInteractionResult) or not host_result.is_valid():
			return _error(&"INTERNAL_ERROR", "Host callback returned an invalid result.")
		if host_result.code != &"OK":
			return host_result
	var previous := value
	value = next_value
	value_changed.emit(previous, value)
	return _ok("Mechanical state changed.")

func adjust(direction: float, amount: float) -> AISInteractionResult:
	if not is_finite(direction) or not is_finite(amount) or amount <= 0.0 or direction == 0.0:
		return _error(&"INVALID_ARGUMENT", "Direction and adjustment amount must be finite and nonzero.")
	return set_value(value + signf(direction) * amount)

func toggle() -> AISInteractionResult:
	if kind not in [MechanismKind.SWITCH, MechanismKind.LEVER]:
		return _error(&"UNSUPPORTED", "Only switch and lever mechanisms support toggle.")
	return set_value(maximum_value if is_equal_approx(value, minimum_value) else minimum_value)

static func _ok(message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", message)

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
