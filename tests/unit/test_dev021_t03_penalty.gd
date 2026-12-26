extends RefCounted
## DEV-021 T03 — multa de rescisão (Q05, GP-02, GP-03; B2). Alvos das M6 e M7.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Termination := preload("res://core/domain/people/termination.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _penalty(monthly: int, end_season: int, at: Dictionary, bp: int = 2500) -> Result:
	return Termination.penalty({"monthlyCents": monthly, "endSeason": end_season}, at, bp)


func test_examples(t) -> void:
	t.eq(P.people_slice()["terminationPenaltyBp"], 2500, "25% do catálogo")
	for case: Array in [
			[1000000, 1, D.at(6, 15), 1633333, "15/6 da temporada 1"], [1000000, 1, D.at(12, 20), 96774, "20/12"],
			[1000000, 2, D.at(12, 20), 3096774, "20/12, até a temporada 2"], [1000000, 2, D.at(6, 15, 0, 2), 1633333, "15/6 da temporada 2"],
			[1000000, 2, D.at(12, 20, 0, 2), 96774, "20/12 da temporada 2"], [1000000, 1, D.at(1, 1), 3000000, "o ano inteiro"],
			[1000000, 5, D.at(1, 1), 15000000, "contrato de 5 temporadas"], [1000000, 1, D.at(12, 31), 8065, "um dia"],
			[1000000, 1, D.at(2, 1), 2750000, "primeiro dia de 28"], [1000000, 1, D.at(2, 28), 2508929, "último dia de 28"],
			[1000000, 1, D.at(4, 1), 2250000, "primeiro dia de 30"], [1000000, 1, D.at(4, 30), 2008333, "último dia de 30"],
			[1000000, 1, D.at(1, 31), 2758065, "último dia de 31"]]:
		t.ok_value(_penalty(case[0], case[1], case[2]), case[3], case[4])


## Meio centavo para longe de zero, e um só arredondamento (GP-03): somar 25% de
## cada mês já arredondado daria outro valor.
func test_rounding(t) -> void:
	t.ok_value(_penalty(2, 1, D.at(12, 1)), 1, "0,5 vira 1")
	t.ok_value(_penalty(6, 1, D.at(12, 1)), 2, "1,5 vira 2")
	t.ok_value(_penalty(1, 1, D.at(12, 1)), 0, "0,25 vira 0")
	t.ok_value(_penalty(250001, 1, D.at(6, 15)), 408335, "uma conta: 408.334,97")
	t.ok_value(_penalty(3, 1, D.at(1, 1)), 9, "12 meses de 0,75: 9, não 12")
	t.is_true(_penalty(200000, 1, D.at(12, 31)).value > 0, "positiva no último dia com o menor salário do catálogo")


func test_refusals(t) -> void:
	t.eq([_penalty(1000000, 1, D.at(1, 1, 0, 2)).context.get("reason"), _penalty(Int64.MAX / 100, 1, D.at(1, 1)).code], ["contract_expired", Result.OVERFLOW],
			"contrato terminado; conta que não cabe")
