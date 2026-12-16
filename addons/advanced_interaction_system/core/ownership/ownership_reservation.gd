class_name AISOwnershipReservation
extends RefCounted

var reservation_id: StringName = &""
var request: AISOwnershipRequest
var deadline: float = 0.0
var priority: float = 0.0
var sequence: int = 0
var allow_priority_interrupt: bool = false
var promoted: bool = false
var expired: bool = false
var token_id: StringName = &""

func is_valid() -> bool:
	return AISInteractionTypes.is_valid_identifier(reservation_id) and request != null and request.is_valid() and is_finite(deadline) and deadline >= 0.0 and is_finite(priority) and sequence > 0 and not (promoted and expired)
