extends "res://persistence/saves/local_slot_store.gd"
## FIXTURE DE TESTE (DEV-026A) — o serviço de slots de produção, que recebe também
## um snapshot em Dictionary e o valida antes, com o validador dado, para os testes
## de armazenamento que partem de um envelope. Nada mais muda; que o serviço de
## produção recusa o Dictionary está em test_dev026a_t01.


func write_snapshot(slot_id: String, snapshot: Variant, origin: String = "") -> Result:
	if typeof(snapshot) != TYPE_DICTIONARY:
		return super(slot_id, snapshot, origin)
	var checked: Result = _validator.call(snapshot)
	if not checked.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_snapshot", "cause": checked.context.get("reason")})
	return super(slot_id, checked.value, origin if not origin.is_empty() else slot_id)
