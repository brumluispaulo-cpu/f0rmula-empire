extends RefCounted
## Faixa salarial de um jovem que vai virar profissional (DEV-023+024 §4.5, L4).
## Pura. A média dos 16 valores internos só existe dentro desta função: é a
## exceção à regra de não haver indicador geral (017.02) e nenhuma consulta a mostra.


## ID da faixa cujo centro está mais perto da média; no empate, a menor. `centres`
## = [{bandId, twice: o dobro do centro}], da menor para a maior: a conta fica inteira.
static func of(values: Array, centres: Array) -> String:
	var twice_sum: int = 2 * values.reduce(func(sum: int, v: int) -> int: return sum + v, 0)
	var best := ""
	var nearest := 0
	for c: Dictionary in centres:
		var distance := absi(twice_sum - c["twice"] * values.size())
		if best.is_empty() or distance < nearest:
			best = c["bandId"]
			nearest = distance
	return best
