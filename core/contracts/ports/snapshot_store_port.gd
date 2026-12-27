extends RefCounted
## Porta de armazenamento de snapshot (contrato). Implementação de produção:
## DEV-008 (saves transacionais, compactados, duas cópias). Sem IO nesta entrega.
##
## write_snapshot(slot_id, snapshot, origin) -> Result
##   - slot_id: ID estável do slot; snapshot: ValidatedSnapshot, e só ele (DEV-026A
##     §4.1): quem grava não valida de novo, e um Dictionary é recusado.
##   - origin: slot a que a sessão já pertence, "" se nenhum.
##   - Escrita é tudo-ou-nada: em falha, o snapshot anterior do slot permanece.
##   - Erros: INVALID_ARGUMENT (slot inválido ou snapshot não validado), INTERNAL_ERROR (falha de
##     armazenamento), NOT_IMPLEMENTED (porta sem implementação).
##
## read_snapshot(slot_id) -> Result
##   - Sucesso: value = cópia do envelope gravado (o chamador é dono da cópia).
##   - Erros: INVALID_ARGUMENT, NOT_FOUND (slot vazio), INVALID_STATE (dado
##     corrompido), NOT_IMPLEMENTED (versão não suportada ou sem implementação).
## Esta classe base responde NOT_IMPLEMENTED.

const Result := preload("res://core/contracts/result.gd")


func write_snapshot(slot_id: String, _snapshot: Variant, _origin: String = "") -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "snapshot_store", "op": "write", "slot_id": slot_id})


func read_snapshot(slot_id: String) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "snapshot_store", "op": "read", "slot_id": slot_id})
