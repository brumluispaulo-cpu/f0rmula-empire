extends RefCounted
## Porta de tempo simulado, somente leitura (DEV-011 §5.7, DEV-013 §4.2). Não
## avança o tempo: isso é do módulo `calendar`. A base não tem data: responde
## NOT_IMPLEMENTED.
##
##   now()          -> Result(SimDate)      data
##   now_instant()  -> Result(SimInstant)   data e hora
##   position()     -> Result({instant, phase})   instante e última fase já
##                     processada nele ("" = nenhuma); ver sim_instant.gd

const Result := preload("res://core/contracts/result.gd")


func now() -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "time"})


func now_instant() -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "time"})


func position() -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "time"})
