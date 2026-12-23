extends RefCounted
## Porta de tempo simulado, somente leitura (DEV-011 §5.7).
## now() -> Result(SimDate). Não avança o tempo: isso é do DEV-013.
## A base não tem data: responde NOT_IMPLEMENTED.

const Result := preload("res://core/contracts/result.gd")


func now() -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "time"})
