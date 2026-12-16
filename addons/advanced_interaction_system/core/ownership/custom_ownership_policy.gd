class_name AISCustomOwnershipPolicy
extends Resource

func allows(_existing: AISOwnershipRequest, _requested: AISOwnershipRequest) -> bool:
	return false
