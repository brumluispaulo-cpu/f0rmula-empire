extends RefCounted
## Motor de evolução dos atributos de um piloto ou jovem (DEV-023+024 §4.4 e
## §4.6). Puro: devolve um registro novo e não altera o que recebe. Na 0.2.0 só o
## ganho está ligado, pelo treino da academia; declínio e aposentadoria esperam a
## virada de temporada (L1, PEND-024-01).
##
## `record` tem `values`, `potentials`, `progress` e `gainsThisSeason`, listas na
## ordem de `driver_attributes`. `rules` é o `development` do PeopleSlice.
##
## Conta inteira: 1 ponto = UNIT unidades de `progress`, que cabem com folga no
## teto de 10^13 por inteiro do save (SEC-020-A). O mês cheio é exato, então o
## limite anual sai exato em doze meses (B3, R1).

const Result := preload("res://core/contracts/result.gd")

const UNIT := 12_000_000_000
const BP := 10000
const _SCALE := 10_000_000
const ANNOUNCED := "retirementAnnouncedSeason"
## O fechamento da temporada, nesta ordem, antes dos novos contratos (LAC-16,
## 031A.30). Quem a executa é a entrega da virada (Q02).
const AGING_ORDER: Array[String] = ["reset_season_gains", "gains", "decline", "retirements", "youths_leave", "annual_generation"]


## Um mês de treino, com os valores do início da evolução para os 16 atributos.
## `priorities` são índices; `month_fraction_bp`, 10.000 no mês cheio mais a parte
## do mês de entrada (M1).
static func train(record: Dictionary, priorities: Array, month_fraction_bp: int, age_on_jan_1: int, rules: Dictionary) -> Dictionary:
	var limit := annual_limit(rules, age_on_jan_1)
	var learning: int = rules["learningBase"] + rules["learningSlope"] * record["values"][rules["learningIndex"]]
	var next := record
	for i: int in record["values"].size():
		var near := clampi((record["potentials"][i] - record["values"][i]) * rules["nearStep"], rules["nearFloor"], BP)
		var weight: int = rules["priorityWeight"] if priorities.has(i) else rules["otherWeight"]
		next = apply_gain(next, i, limit * weight * learning * near * month_fraction_bp / _SCALE, age_on_jan_1, rules)
	return next


## Soma `inc` unidades ao atributo, até o que falta do limite anual e do
## potencial, e sobe os pontos completos.
static func apply_gain(record: Dictionary, index: int, inc: int, age_on_jan_1: int, rules: Dictionary) -> Dictionary:
	var value: int = record["values"][index]
	var gained: int = record["gainsThisSeason"][index]
	var progress: int = record["progress"][index]
	var points := mini(annual_limit(rules, age_on_jan_1) - gained, record["potentials"][index] - value)
	progress += clampi(points * UNIT - progress, 0, maxi(inc, 0))
	var risen := progress / UNIT
	return record.merged({"values": _with(record["values"], index, value + risen), "gainsThisSeason": _with(record["gainsThisSeason"], index, gained + risen),
			"progress": _with(record["progress"], index, progress - risen * UNIT)}, true)


## Pontos por ano e atributo (029D.09). Idade abaixo da primeira faixa usa a
## primeira: jovem gerado no meio do ano pode ter 15 em 1/1 (§4.2).
static func annual_limit(rules: Dictionary, age_on_jan_1: int) -> int:
	var points: int = rules["limits"][0]["points"]
	for l: Dictionary in rules["limits"]:
		if age_on_jan_1 >= l["minAge"]:
			points = l["points"]
	return points


## Perda anual a partir dos 33, só nos atributos físicos do catálogo (GP-01,
## LAC-11). Um sorteio por atributo; o potencial fica, e o ponto perdido pode
## voltar dentro do limite anual (LAC-12).
static func decline(record: Dictionary, age_on_dec_31: int, draws: RefCounted, rules: Dictionary) -> Result:
	if age_on_dec_31 < rules["declineFromAge"]:
		return Result.success(record)
	var values: Array = record["values"]
	for i: int in rules["declineIndexes"]:
		var draw: Result = draws.next_int(rules["declineMax"] - rules["declineMin"] + 1)
		if not draw.is_ok:
			return draw
		values = _with(values, i, maxi(values[i] - rules["declineMin"] - int(draw.value), 0))
	return Result.success(record.merged({"values": values}, true))


## Chance de anunciar a aposentadoria no ano, em pontos-base (L5).
static func retirement_chance(age_on_dec_31: int, rules: Dictionary) -> int:
	var curve: Dictionary = rules["retirement"]
	if age_on_dec_31 < curve["fromAge"]:
		return 0
	return mini(curve["startBp"] + curve["stepBp"] * (age_on_dec_31 - curve["fromAge"]), curve["maxBp"])


## Sorteio do anúncio no fechamento de `season`. Quem já anunciou não sorteia de
## novo (C8): a parada é a do fechamento seguinte, ver `retires`.
static func announce_retirement(record: Dictionary, age_on_dec_31: int, season: int, draws: RefCounted, rules: Dictionary) -> Result:
	var chance := retirement_chance(age_on_dec_31, rules)
	if chance == 0 or record.has(ANNOUNCED):
		return Result.success(record)
	var draw: Result = draws.next_int(BP)
	if not draw.is_ok:
		return draw
	return Result.success(record.merged({ANNOUNCED: season}) if draw.value < chance else record)


static func retires(record: Dictionary, season: int) -> bool:
	return record.has(ANNOUNCED) and record[ANNOUNCED] < season


static func _with(list: Array, index: int, value: int) -> Array:
	var out := list.duplicate()
	out[index] = value
	return out
