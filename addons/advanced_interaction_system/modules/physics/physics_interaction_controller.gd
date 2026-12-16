class_name AISPhysicsInteractionController
extends Node

@export_range(0.01, 100000.0, 0.01) var max_force := 1200.0
@export_range(0.01, 100000.0, 0.01) var max_impulse := 35.0
@export_range(0.01, 100000.0, 0.01) var max_torque_impulse := 20.0
@export_range(0.01, 1000.0, 0.01) var max_distance := 4.0
@export_range(0.0, 10000.0, 0.01) var spring_strength := 80.0
@export_range(0.0, 10000.0, 0.01) var damping := 18.0

var _grabbed_body: RigidBody3D
var _anchor: Node3D
var _body_exit_callback: Callable
var _anchor_exit_callback: Callable

func _exit_tree() -> void:
	release_grab()

func begin_grab(body: RigidBody3D, anchor: Node3D, session: AISInteractionSession = null) -> AISInteractionResult:
	if not _configuration_is_valid() or _grabbed_body != null:
		return _error(&"INVALID_STATE", "Physics controller is invalid or already holding a body.")
	if body == null or not is_instance_valid(body) or body.is_queued_for_deletion() or anchor == null or not is_instance_valid(anchor) or anchor.is_queued_for_deletion():
		return _error(&"STALE_REFERENCE", "Grab body and anchor must be live nodes.")
	if not body.is_inside_tree() or not anchor.is_inside_tree() or body.global_position.distance_to(anchor.global_position) > max_distance:
		return _error(&"OUT_OF_RANGE", "Grab body is outside the configured range or scene tree.")
	_grabbed_body = body
	_anchor = anchor
	_body_exit_callback = Callable(self, "release_grab")
	_anchor_exit_callback = Callable(self, "release_grab")
	body.tree_exiting.connect(_body_exit_callback, CONNECT_ONE_SHOT)
	anchor.tree_exiting.connect(_anchor_exit_callback, CONNECT_ONE_SHOT)
	set_physics_process(true)
	if session != null:
		var cleanup := session.add_cleanup(Callable(self, "release_grab"))
		if cleanup.code != &"OK":
			release_grab()
			return cleanup
	return _ok("Grab constraint started.")

func release_grab() -> AISInteractionResult:
	if _grabbed_body != null and is_instance_valid(_grabbed_body) and _grabbed_body.tree_exiting.is_connected(_body_exit_callback):
		_grabbed_body.tree_exiting.disconnect(_body_exit_callback)
	if _anchor != null and is_instance_valid(_anchor) and _anchor.tree_exiting.is_connected(_anchor_exit_callback):
		_anchor.tree_exiting.disconnect(_anchor_exit_callback)
	_grabbed_body = null
	_anchor = null
	_body_exit_callback = Callable()
	_anchor_exit_callback = Callable()
	set_physics_process(false)
	return _ok("Grab constraint released.")

func apply_push(body: RigidBody3D, direction: Vector3, magnitude: float) -> AISInteractionResult:
	return _apply_impulse(body, direction, magnitude)

func apply_pull(body: RigidBody3D, direction: Vector3, magnitude: float) -> AISInteractionResult:
	return _apply_impulse(body, -direction, magnitude)

func apply_rotate(body: RigidBody3D, axis: Vector3, magnitude: float) -> AISInteractionResult:
	if not _valid_body(body) or not axis.is_finite() or axis.is_zero_approx() or not is_finite(magnitude) or magnitude <= 0.0:
		return _error(&"INVALID_ARGUMENT", "Body, rotation axis and magnitude must be valid.")
	body.apply_torque_impulse(axis.normalized() * minf(magnitude, max_torque_impulse))
	return _ok("Bounded rotation impulse applied.")

func is_grabbing() -> bool:
	return _grabbed_body != null and is_instance_valid(_grabbed_body) and _anchor != null and is_instance_valid(_anchor)

func _physics_process(_delta: float) -> void:
	if not is_grabbing():
		release_grab()
		return
	var offset := _anchor.global_position - _grabbed_body.global_position
	if offset.length() > max_distance:
		release_grab()
		return
	var force := calculate_spring_force(_grabbed_body.global_position, _anchor.global_position, _grabbed_body.linear_velocity, spring_strength, damping, max_force)
	_grabbed_body.apply_central_force(force)

func _apply_impulse(body: RigidBody3D, direction: Vector3, magnitude: float) -> AISInteractionResult:
	if not _valid_body(body) or not direction.is_finite() or direction.is_zero_approx() or not is_finite(magnitude) or magnitude <= 0.0:
		return _error(&"INVALID_ARGUMENT", "Body, direction and impulse magnitude must be valid.")
	body.apply_central_impulse(direction.normalized() * minf(magnitude, max_impulse))
	return _ok("Bounded linear impulse applied.")

func _valid_body(body: RigidBody3D) -> bool:
	return body != null and is_instance_valid(body) and not body.is_queued_for_deletion() and body.is_inside_tree()

func _configuration_is_valid() -> bool:
	return is_finite(max_force) and max_force > 0.0 and is_finite(max_impulse) and max_impulse > 0.0 and is_finite(max_torque_impulse) and max_torque_impulse > 0.0 and is_finite(max_distance) and max_distance > 0.0 and is_finite(spring_strength) and spring_strength >= 0.0 and is_finite(damping) and damping >= 0.0

static func calculate_spring_force(body_position: Vector3, target_position: Vector3, velocity: Vector3, strength: float, damping_value: float, force_limit: float) -> Vector3:
	if not body_position.is_finite() or not target_position.is_finite() or not velocity.is_finite() or not is_finite(strength) or not is_finite(damping_value) or not is_finite(force_limit) or strength < 0.0 or damping_value < 0.0 or force_limit <= 0.0:
		return Vector3.ZERO
	var force := (target_position - body_position) * strength - velocity * damping_value
	return force.limit_length(force_limit)

static func _ok(message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK", message)

static func _error(code: StringName, message: String) -> AISInteractionResult:
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, message)
