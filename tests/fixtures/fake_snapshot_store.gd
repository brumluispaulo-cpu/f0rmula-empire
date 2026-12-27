extends "res://core/contracts/ports/snapshot_store_port.gd"
## FAKE DE TESTE — armazenamento em memória da porta de snapshot. Só existe em
## tests/fixtures; não é registrado no aplicativo e não faz IO.

const SchemaEnvelope := preload("res://core/contracts/schema_envelope.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

var supported_versions: Array[int] = [1]
var _slots: Dictionary = {}


func write_snapshot(slot_id: String, envelope: Variant, _origin: String = "") -> Result:
	if not StableId.is_valid(slot_id):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_slot"})
	var v := SchemaEnvelope.validate(envelope, supported_versions)
	if not v.is_ok:
		return v
	_slots[slot_id] = v.value  # já é cópia
	return Result.success(slot_id)


func read_snapshot(slot_id: String) -> Result:
	if not StableId.is_valid(slot_id):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_slot"})
	if not _slots.has(slot_id):
		return Result.failure(Result.NOT_FOUND, {"slot_id": slot_id})
	return Result.success((_slots[slot_id] as Dictionary).duplicate(true))
