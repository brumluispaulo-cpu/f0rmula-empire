extends "res://persistence/saves/local_save_fs.gd"
## Sistema de arquivos de teste com injeção de falhas (DEV-008 T03/T07).
## Conta as operações que alteram o disco (make_dir, write, rename, remove)
## e as leituras; `fail_on` = [operação, n-ésima ocorrência (1-based)]
## falha exatamente aquela chamada. `partial_write` grava só metade dos
## bytes antes de falhar (disco cheio). `deny` = operações sempre negadas
## (permissão). `fail_from` = [operação, n]: falha a n-ésima e todas as
## seguintes (mídia que deixa de responder). `log` registra a sequência.

var fail_on: Array = []
var partial_write := false
var deny: Array = []
var fail_from: Array = []
var log: Array[String] = []
var _counts := {}


func _hit(op: String) -> bool:
	_counts[op] = int(_counts.get(op, 0)) + 1
	log.append(op)
	if deny.has(op):
		return true
	if fail_from.size() == 2 and fail_from[0] == op and _counts[op] >= fail_from[1]:
		return true
	return fail_on.size() == 2 and fail_on[0] == op and fail_on[1] == _counts[op]


func count(op: String) -> int:
	return int(_counts.get(op, 0))


func make_dir(path: String) -> Error:
	if _hit("make_dir"):
		return ERR_FILE_NO_PERMISSION
	return super(path)


func write(path: String, bytes: PackedByteArray) -> Error:
	if _hit("write"):
		if partial_write:
			super(path, bytes.slice(0, bytes.size() / 2))
		return ERR_FILE_CANT_WRITE
	return super(path, bytes)


func read(path: String, max_bytes: int):
	if _hit("read"):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "read_failed"})
	return super(path, max_bytes)


func rename(from: String, to: String) -> Error:
	if _hit("rename"):
		return ERR_FILE_CANT_WRITE
	return super(from, to)


func remove(path: String) -> Error:
	if _hit("remove"):
		return ERR_FILE_NO_PERMISSION
	return super(path)
