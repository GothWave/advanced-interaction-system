@tool
extends EditorNode3DGizmoPlugin

func _init() -> void:
	create_material("ais_range", Color(0.2, 0.75, 1.0, 0.8))
	create_material("ais_angle", Color(1.0, 0.7, 0.2, 0.9))

func _get_gizmo_name() -> String:
	return "AIS Interaction Point"

func _has_gizmo(node: Node3D) -> bool:
	return node is AISInteractionPoint3D

func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	var point := gizmo.get_node_3d() as AISInteractionPoint3D
	if point == null or not is_finite(point.interaction_range) or point.interaction_range <= 0.0:
		return
	var circle := PackedVector3Array()
	const SEGMENTS := 32
	for index: int in range(SEGMENTS):
		var angle_a := TAU * float(index) / float(SEGMENTS)
		var angle_b := TAU * float(index + 1) / float(SEGMENTS)
		circle.append(_range_point(angle_a, point.interaction_range))
		circle.append(_range_point(angle_b, point.interaction_range))
	gizmo.add_lines(circle, get_material("ais_range", gizmo))
	var half_angle := deg_to_rad(point.max_angle_degrees * 0.5)
	var direction_lines := PackedVector3Array([
		Vector3.ZERO,
		_range_point(-half_angle, point.interaction_range),
		Vector3.ZERO,
		_range_point(half_angle, point.interaction_range),
	])
	gizmo.add_lines(direction_lines, get_material("ais_angle", gizmo))

static func _range_point(angle: float, radius: float) -> Vector3:
	return Vector3(sin(angle) * radius, 0.0, -cos(angle) * radius)
