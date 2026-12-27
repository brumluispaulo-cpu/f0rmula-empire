extends RefCounted
## Fim da temporada (DEV-030A §4.9): esta versão para em 31/12 às 23h. Uma resposta
## só, para o Início e para as telas que confirmam uma compra ou uma proposta. Avisa,
## não proíbe. Puro.

const SimInstant := preload("res://core/domain/time/sim_instant.gd")


## O instante `now` é o último da temporada: não há como avançar.
static func is_over(now: Dictionary) -> bool:
	return SimInstant.equals(now, SimInstant.season_end(now["season"]))


## `at` cai depois do fim da temporada de `now`? Os dois são instantes. 31/12 às 23h
## ainda está dentro.
static func passes_end(at: Dictionary, now: Dictionary) -> bool:
	return SimInstant.is_before(SimInstant.season_end(now["season"]), at)
