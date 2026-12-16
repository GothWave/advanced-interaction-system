@tool
extends EditorInspectorPlugin

func _can_handle(object: Object) -> bool:
	return object is AISInteractionDefinition or object is AISInteractionPoint3D

func _parse_begin(object: Object) -> void:
	var validation: AISInteractionResult
	if object is AISInteractionDefinition:
		validation = (object as AISInteractionDefinition).validate_configuration()
	else:
		validation = (object as AISInteractionPoint3D).validate_configuration()
	var status := Label.new()
	status.text = "AIS configuration valid" if validation.code == &"OK" else "AIS configuration: %s" % validation.message
	status.modulate = Color(0.4, 0.9, 0.5) if validation.code == &"OK" else Color(1.0, 0.55, 0.35)
	add_custom_control(status)
