class_name AISInteractionColliderProxy
extends Node

var _has_collider_reference := false
var _has_target_reference := false
var _has_point_reference := false

@export var collider: CollisionObject3D:
	set(value):
		collider = value
		_has_collider_reference = value != null
@export var target: AISInteractableComponent:
	set(value):
		target = value
		_has_target_reference = value != null
@export var point: AISInteractionPoint3D:
	set(value):
		point = value
		_has_point_reference = value != null


func validate_configuration() -> AISInteractionResult:
	if _has_collider_reference and collider == null:
		return _reference_error(&"STALE_REFERENCE", "Proxy collider reference is stale.")
	var collider_code := _object_validation_code(collider, &"CollisionObject3D")
	if collider_code != &"OK":
		return _reference_error(collider_code, "Proxy must reference a live CollisionObject3D collider.")
	if _has_target_reference and target == null:
		return _reference_error(&"STALE_REFERENCE", "Proxy target reference is stale.")
	var target_code := _object_validation_code(target, &"AISInteractableComponent")
	if target_code != &"OK":
		return _reference_error(target_code, "Proxy must reference a live AISInteractableComponent.")
	if _has_point_reference and point == null:
		return _reference_error(&"STALE_REFERENCE", "Proxy point reference is stale.")
	if _has_point_reference:
		if point.get_interactable() != target:
			return _reference_error(&"INVALID_CONFIGURATION", "Proxy point must belong to its target.")
		var point_result := point.validate_configuration()
		if point_result.code != &"OK":
			return point_result
	return AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")


static func resolve_hit(
	hit_collider: Variant,
	proxies: Array[AISInteractionColliderProxy]
) -> AISInteractionResolution:
	if _object_validation_code(hit_collider, &"CollisionObject3D") != &"OK":
		return _failed_resolution(&"INVALID_ARGUMENT", "Hit must reference a live CollisionObject3D.")
	var match_resolution: AISInteractionResolution
	for proxy: AISInteractionColliderProxy in proxies:
		if proxy == null or proxy.collider != hit_collider:
			continue
		var validation := proxy.validate_configuration()
		if validation.code != &"OK":
			return _failed_resolution(validation.code, validation.message)
		var resolution := AISInteractionResolution.new()
		resolution.target = proxy.target
		resolution.point = proxy.point
		resolution._has_point_reference = proxy.point != null
		resolution.result = AISInteractionResult.make(AISInteractionTypes.ResultStatus.COMPLETED, &"OK")
		if match_resolution != null and match_resolution.deduplication_key() != resolution.deduplication_key():
			return _failed_resolution(&"CONFLICT", "Collider has conflicting target/point proxy mappings.")
		match_resolution = resolution
	if match_resolution == null:
		return _failed_resolution(&"NOT_FOUND", "No proxy maps the hit collider.")
	return match_resolution


static func deduplicate_hits(
	hit_colliders: Array[CollisionObject3D],
	proxies: Array[AISInteractionColliderProxy]
) -> Array[AISInteractionResolution]:
	var resolutions: Array[AISInteractionResolution] = []
	for hit_collider: CollisionObject3D in hit_colliders:
		var resolution := resolve_hit(hit_collider, proxies)
		if resolution.is_valid():
			resolutions.append(resolution)
	return AISInteractionResolution.deduplicate(resolutions)


static func _object_validation_code(value: Variant, required_type: StringName) -> StringName:
	if typeof(value) != TYPE_OBJECT:
		return &"INVALID_ARGUMENT"
	if not is_instance_valid(value):
		return &"STALE_REFERENCE"
	var has_required_type := false
	match required_type:
		&"CollisionObject3D":
			has_required_type = value is CollisionObject3D
		&"AISInteractableComponent":
			has_required_type = value is AISInteractableComponent
	if not has_required_type:
		return &"INVALID_ARGUMENT"
	if value is Node and value.is_queued_for_deletion():
		return &"STALE_REFERENCE"
	return &"OK"


static func _configuration_error(reason: String) -> AISInteractionResult:
	return _reference_error(&"INVALID_CONFIGURATION", reason)


static func _reference_error(code: StringName, reason: String) -> AISInteractionResult:
	return AISInteractionResult.make(
		AISInteractionTypes.ResultStatus.REJECTED,
		code,
		reason
	)


static func _failed_resolution(code: StringName, reason: String) -> AISInteractionResolution:
	var resolution := AISInteractionResolution.new()
	resolution.result = AISInteractionResult.make(AISInteractionTypes.ResultStatus.REJECTED, code, reason)
	return resolution
