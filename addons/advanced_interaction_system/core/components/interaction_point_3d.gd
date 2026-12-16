class_name AISInteractionPoint3D
extends Marker3D

@export var point_id: StringName = &""
@export_range(0.0, 10000.0, 0.01, "or_greater") var interaction_range: float = 2.0
@export_range(0.0, 180.0, 0.1) var max_angle_degrees: float = 180.0
@export var priority: float = 0.0


func validate_configuration() -> AISInteractionResult:
	if not AISInteractionTypes.is_valid_identifier(point_id):
		return _configuration_error("Point ID must be a stable non-empty identifier.")
	if not is_finite(interaction_range) or interaction_range < 0.0:
		return _configuration_error("Point range must be finite and non-negative.")
	if not is_finite(max_angle_degrees) or max_angle_degrees < 0.0 or max_angle_degrees > 180.0:
		return _configuration_error("Point angle must be between zero and 180 degrees.")
	if not is_finite(priority):
		return _configuration_error("Point priority must be finite.")
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


func get_interactable() -> AISInteractableComponent:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is AISInteractableComponent:
			return ancestor
		ancestor = ancestor.get_parent()
	return null


static func validate_unique_points(points: Array[AISInteractionPoint3D]) -> AISInteractionResult:
	var seen: Dictionary = {}
	for point: AISInteractionPoint3D in points:
		if point == null:
			return _configuration_error("Point list contains an empty entry.")
		var result := point.validate_configuration()
		if result.code != &"OK":
			return result
		if seen.has(point.point_id):
			return AISInteractionResult.make(
				AISInteractionTypes.ResultStatus.REJECTED,
				&"DUPLICATE_ID",
				"Point IDs must be unique within the target."
			)
		seen[point.point_id] = true
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


static func _configuration_error(reason: String) -> AISInteractionResult:
	return AISInteractionResult.make(
		AISInteractionTypes.ResultStatus.REJECTED,
		&"INVALID_CONFIGURATION",
		reason
	)
