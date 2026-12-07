extends RefCounted
## Porta de fonte aleatória determinística (contrato). Permite que a camada de
## aplicação use o RNG sem depender de `simulation/`. Implementação:
## simulation/rng_pm48271.gd (algoritmo pm48271-v1).
##
## capture_state() -> Dictionary  estado versionado (dado simples, cópia).
## restore_state(snapshot) -> Result  valida tudo antes de alterar; em falha
##                                    o estado atual não muda.
## next_int(bound) -> Result          inteiro em [0, bound) sem viés; bound inválido
##                                    falha sem consumir estado.
## next_unit_float() -> Result      sucesso: float finito em [0, 1) (DEV-005 / R03:
##                                    antes devolvia float e a base dependia de
##                                    assert, o que em release viraria um 0 falso).
## Esta classe base não gera números: responde NOT_IMPLEMENTED / falha de contrato.

const Result := preload("res://core/contracts/result.gd")


func capture_state() -> Dictionary:
	return {}


func restore_state(snapshot: Dictionary) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "random_source", "keys": snapshot.keys()})


func next_int(bound: Variant) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "random_source", "bound": bound})


func next_unit_float() -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "random_source", "reason": "next_unit_float_not_implemented"})
