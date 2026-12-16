extends RefCounted


static func run(runner: Object) -> void:
	_test_identifiers(runner)
	_test_payloads(runner)
	_test_results(runner)


static func _test_identifiers(runner: Object) -> void:
	var stable_id := AISInteractionTypes.normalize_identifier("door:left-hinge.1")
	runner.check(stable_id == &"door:left-hinge.1", "valid stable identifier normalizes")
	runner.check(
		AISInteractionTypes.normalize_identifier(String(stable_id)) == stable_id,
		"stable identifier survives string round-trip"
	)
	runner.check(
		AISInteractionTypes.normalize_identifier("bad id") == &"",
		"identifier with whitespace is rejected"
	)
	runner.check(
		AISInteractionTypes.normalize_identifier("../escape") == &"",
		"identifier with invalid leading character is rejected"
	)
	runner.check(
		AISInteractionTypes.normalize_identifier("x".repeat(AISInteractionTypes.MAX_IDENTIFIER_LENGTH + 1)) == &"",
		"oversized identifier is rejected"
	)


static func _test_payloads(runner: Object) -> void:
	var input_data := {"direction": Vector3(0.0, 1.0, 0.0), "steps": [1, 2, 3]}
	runner.check(
		AISInteractionTypes.is_safe_payload_value(input_data),
		"nested vector and scalar payload values are safe"
	)
	var payload := AISInteractionPayload.from_variant(input_data)
	runner.check(payload != null and payload.is_valid(), "typed dictionary payload validates")
	if payload == null:
		return
	var restored := AISInteractionPayload.from_dictionary(payload.to_dictionary())
	runner.check(
		restored != null and restored.value == input_data,
		"typed payload round-trips nested values"
	)
	runner.check(
		AISInteractionPayload.from_variant(NAN) == null,
		"non-finite numeric payload is rejected"
	)
	var node_reference := Node3D.new()
	runner.check(AISInteractionPayload.from_variant(node_reference) == null, "object reference payload is rejected")
	node_reference.free()
	runner.check(
		AISInteractionPayload.from_variant(Vector3(INF, 0.0, 0.0)) == null,
		"non-finite vector payload is rejected"
	)
	var oversized := []
	for index: int in range(AISInteractionTypes.MAX_CONTAINER_ITEMS + 1):
		oversized.append(index)
	runner.check(
		AISInteractionPayload.from_variant(oversized) == null,
		"oversized payload container is rejected"
	)
	runner.check(
		AISInteractionPayload.from_dictionary({"schema_version": 1, "kind": AISInteractionTypes.PayloadKind.STRING, "value": 42}) == null,
		"payload kind/value mismatch is rejected"
	)


static func _test_results(runner: Object) -> void:
	runner.check(AISInteractionTypes.is_valid_result_code(&"OK"), "success result code is registered")
	runner.check(
		AISInteractionTypes.is_valid_result_code(&"PERSISTENCE_VERSION_UNSUPPORTED"),
		"persistence version result code is registered"
	)
	runner.check(
		AISInteractionTypes.is_safe_payload_value({"uses": 1, "position": Vector3.ONE}),
		"structured result data values are safe"
	)
	runner.check(
		AISInteractionTypes.is_valid_identifier(&"request-01"),
		"request identifier is valid"
	)
	var result := AISInteractionResult.make(
		AISInteractionTypes.ResultStatus.COMPLETED,
		&"OK",
		"completed",
		{"uses": 1, "position": Vector3.ONE},
		&"request-01",
		&"session-01"
	)
	runner.check(result.is_valid() and result.is_terminal(), "terminal interaction result validates")
	var restored := AISInteractionResult.from_dictionary(result.to_dictionary())
	runner.check(
		restored.is_valid() and restored.to_dictionary() == result.to_dictionary(),
		"structured result round-trips"
	)
	var invalid := AISInteractionResult.make(
		AISInteractionTypes.ResultStatus.COMPLETED,
		&"NOT_A_CODE",
		"invalid code"
	)
	runner.check(
		invalid.status == AISInteractionTypes.ResultStatus.REJECTED and invalid.code == &"INVALID_ARGUMENT",
		"unknown result code returns structured invalid-argument result"
	)
	runner.check(
		AISInteractionResult.from_dictionary({"schema_version": 99}).code == &"PERSISTENCE_VERSION_UNSUPPORTED",
		"unsupported result schema version is reported"
	)
	runner.check(
		AISInteractionResult.from_dictionary({}).code == &"INVALID_ARGUMENT",
		"missing result schema version is malformed data"
	)
	runner.check(
		AISInteractionResult.make(
			AISInteractionTypes.ResultStatus.COMPLETED,
			&"OK",
			"invalid request ID",
			{},
			"bad request id"
		).code == &"INVALID_ARGUMENT",
		"malformed request ID is rejected instead of discarded"
	)
	runner.check(
		AISInteractionResult.make(99, &"OK").code == &"INVALID_ARGUMENT",
		"out-of-range result status is rejected"
	)
	runner.check(
		AISInteractionResult.make(
			AISInteractionTypes.ResultStatus.COMPLETED,
			&"OK",
			"bad data",
			{"not_finite": INF}
		).code == &"INVALID_ARGUMENT",
		"non-finite structured result data is rejected"
	)
