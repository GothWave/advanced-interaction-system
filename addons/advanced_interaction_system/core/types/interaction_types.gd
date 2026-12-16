class_name AISInteractionTypes
extends RefCounted

enum InteractionMode {
	INSTANT,
	HOLD,
	REPEATED,
	CONTINUOUS,
	SESSION,
	CUSTOM,
}

enum ResultStatus {
	REJECTED,
	ACCEPTED,
	RUNNING,
	COMPLETED,
	FAILED,
	CANCELLED,
}

enum PayloadKind {
	NIL,
	BOOLEAN,
	INTEGER,
	FLOAT,
	STRING,
	STRING_NAME,
	VECTOR2,
	VECTOR2I,
	VECTOR3,
	VECTOR3I,
	VECTOR4,
	VECTOR4I,
	COLOR,
	ARRAY,
	DICTIONARY,
}

enum ClockPolicy {
	GAME_SCALED,
	REALTIME,
}

enum ConcurrencyPolicy {
	SHARED,
	EXCLUSIVE_ACTION,
	EXCLUSIVE_POINT,
	EXCLUSIVE_OBJECT,
	LIMITED_CAPACITY,
	COOPERATIVE,
	CUSTOM,
}

enum CancellationPolicy {
	NONE = 0,
	INPUT_RELEASE = 1,
	RANGE_EXIT = 2,
	LOS_LOSS = 4,
	DISABLED = 8,
}

const MAX_IDENTIFIER_LENGTH := 128
const MAX_PAYLOAD_DEPTH := 16
const MAX_CONTAINER_ITEMS := 256
const VALID_RESULT_CODES: Array[StringName] = [
	&"OK", &"INVALID_ARGUMENT", &"INVALID_CONFIGURATION", &"INVALID_STATE", &"NOT_FOUND",
	&"DUPLICATE_ID", &"STALE_REFERENCE", &"DISABLED", &"UNAVAILABLE", &"UNSUPPORTED",
	&"CONDITION_FAILED", &"OUT_OF_RANGE", &"UNAUTHORIZED", &"CONFLICT", &"CAPACITY_EXCEEDED",
	&"BUSY", &"TIMEOUT", &"CANCELLED", &"PARTICIPANT_LOST", &"ADAPTER_UNAVAILABLE",
	&"ADAPTER_REJECTED", &"ADAPTER_FAILED", &"PERSISTENCE_INVALID",
	&"PERSISTENCE_VERSION_UNSUPPORTED", &"EFFECT_COMMIT_FAILED", &"PARTIAL_COMMIT", &"RESERVATION_PENDING", &"RESERVATION_EXPIRED", &"INTERNAL_ERROR",
]


static func is_valid_identifier(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING and typeof(value) != TYPE_STRING_NAME:
		return false
	var text := String(value)
	if text.is_empty() or text.length() > MAX_IDENTIFIER_LENGTH:
		return false
	for index: int in range(text.length()):
		var character := text.unicode_at(index)
		var is_letter_or_digit := (
			(character >= 48 and character <= 57)
			or (character >= 65 and character <= 90)
			or (character >= 97 and character <= 122)
		)
		if index == 0 and not is_letter_or_digit:
			return false
		if not is_letter_or_digit and character not in [45, 46, 47, 58, 95]:
			return false
	return true


static func normalize_identifier(value: Variant) -> StringName:
	if not is_valid_identifier(value):
		return &""
	return StringName(value)


static func is_valid_result_code(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING and typeof(value) != TYPE_STRING_NAME:
		return false
	return StringName(value) in VALID_RESULT_CODES


static func payload_kind_for(value: Variant) -> int:
	match typeof(value):
		TYPE_NIL:
			return PayloadKind.NIL
		TYPE_BOOL:
			return PayloadKind.BOOLEAN
		TYPE_INT:
			return PayloadKind.INTEGER
		TYPE_FLOAT:
			return PayloadKind.FLOAT
		TYPE_STRING:
			return PayloadKind.STRING
		TYPE_STRING_NAME:
			return PayloadKind.STRING_NAME
		TYPE_VECTOR2:
			return PayloadKind.VECTOR2
		TYPE_VECTOR2I:
			return PayloadKind.VECTOR2I
		TYPE_VECTOR3:
			return PayloadKind.VECTOR3
		TYPE_VECTOR3I:
			return PayloadKind.VECTOR3I
		TYPE_VECTOR4:
			return PayloadKind.VECTOR4
		TYPE_VECTOR4I:
			return PayloadKind.VECTOR4I
		TYPE_COLOR:
			return PayloadKind.COLOR
		TYPE_ARRAY:
			return PayloadKind.ARRAY
		TYPE_DICTIONARY:
			return PayloadKind.DICTIONARY
	return -1


static func is_safe_payload_value(value: Variant, depth: int = 0) -> bool:
	if depth > MAX_PAYLOAD_DEPTH:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_VECTOR2:
			return is_finite(value.x) and is_finite(value.y)
		TYPE_VECTOR3:
			return is_finite(value.x) and is_finite(value.y) and is_finite(value.z)
		TYPE_VECTOR4:
			return is_finite(value.x) and is_finite(value.y) and is_finite(value.z) and is_finite(value.w)
		TYPE_COLOR:
			return is_finite(value.r) and is_finite(value.g) and is_finite(value.b) and is_finite(value.a)
		TYPE_ARRAY:
			if value.size() > MAX_CONTAINER_ITEMS:
				return false
			for item: Variant in value:
				if not is_safe_payload_value(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			if value.size() > MAX_CONTAINER_ITEMS:
				return false
			for key: Variant in value.keys():
				if typeof(key) != TYPE_STRING and typeof(key) != TYPE_STRING_NAME:
					return false
				if not is_safe_payload_value(value[key], depth + 1):
					return false
			return true
	return false
