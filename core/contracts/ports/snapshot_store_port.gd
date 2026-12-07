extends RefCounted
## Porta de armazenamento de snapshot (contrato). Implementação de produção:
## DEV-008 (saves transacionais, compactados, duas cópias). Sem IO nesta entrega.
##
## write_snapshot(slot_id, envelope) -> Result
##   - slot_id: ID estável do slot; envelope: {"schemaVersion", "payload"} simples.
##   - A porta armazena uma CÓPIA; alterações posteriores do chamador não a afetam.
##   - Escrita é tudo-ou-nada: em falha, o snapshot anterior do slot permanece.
##   - Erros: INVALID_ARGUMENT (slot/envelope inválido), INTERNAL_ERROR (falha de
##     armazenamento), NOT_IMPLEMENTED (porta sem implementação).
##
## read_snapshot(slot_id) -> Result
##   - Sucesso: value = cópia do envelope gravado (o chamador é dono da cópia).
##   - Erros: INVALID_ARGUMENT, NOT_FOUND (slot vazio), INVALID_STATE (dado
##     corrompido), NOT_IMPLEMENTED (versão não suportada ou sem implementação).
## Esta classe base responde NOT_IMPLEMENTED.

const Result := preload("res://core/contracts/result.gd")


func write_snapshot(slot_id: String, envelope: Dictionary) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "snapshot_store", "op": "write", "slot_id": slot_id, "keys": envelope.keys()})


func read_snapshot(slot_id: String) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "snapshot_store", "op": "read", "slot_id": slot_id})
