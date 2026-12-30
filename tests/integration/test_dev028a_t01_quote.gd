extends RefCounted
## DEV-028A T01 — `market:quote` com salário e duração (§4.8): a chamada antiga não muda,
## cada parâmetro vale sozinho e junto, limites, recusas iguais às do comando e datas.
## Alvos de M1, M4 e M7.

const Int64 := preload("res://core/domain/values/int64.gd")
const Scoring := preload("res://core/domain/market/offer_scoring.gd")
const Queries := preload("res://modules/market/market_queries.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

## Os campos que a consulta já tinha, na ordem.
const OLD := ["personId", "role", "askingMonthlyCents", "freeVacancies", "startsAt", "immediateCents", "untilSeasonEndCents", "payrollMonthlyCents",
		"payrollMonthlyAfterCents", "insideCap", "freeCashCents", "freeMarginCents", "blockedBy"]


static func ask(s: RefCounted, person_id: String, extra: Dictionary = {}) -> Dictionary:
	return P.ask(s, "market:quote", {"personId": person_id}.merged(extra)).value


## Valores medidos na `main` bdbc3cd, antes da mudança, com a mesma chamada.
func test_old_call_keeps_its_values(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 10, 15))
	P.hire(s, P.MECHANIC)
	var row: Dictionary = P.available(s, P.MECHANIC, 3)[0]
	var got := ask(s, row["personId"])
	t.eq(got.keys().slice(0, OLD.size()), OLD, "campos antigos")
	t.eq([got["askingMonthlyCents"], got["freeVacancies"], got["startsAt"], got["payrollMonthlyCents"], got["payrollMonthlyAfterCents"], got["insideCap"], got["blockedBy"]],
			[row["askingMonthlyCents"], 5, D.at(1, 12), 250000, 250000 + row["askingMonthlyCents"], true, null], "valores")
	var driver: Dictionary = P.drivers(s, P.ROOKIE)[0]
	for role in ["titular", "reserve"]:
		var quote := ask(s, driver["personId"], {"role": role})
		t.eq([quote["role"], quote["askingMonthlyCents"], quote["monthlyCents"], quote["durationSeasons"]], [role, driver[role + "MonthlyCents"], driver[role + "MonthlyCents"], 1], role)


## Salário e duração, cada um e juntos: só muda o que depende deles.
func test_salary_and_duration(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 31, 5))
	var row: Dictionary = P.available(s, P.MECHANIC, 2)[0]
	var asking: int = row["askingMonthlyCents"]
	var base := ask(s, row["personId"])
	t.eq([base["monthlyCents"], base["durationSeasons"], base["endSeason"], base["minSeasons"], base["maxSeasons"], base["pendingOffers"]], [asking, 1, 1, 1, 5, 0], "sem parâmetros")
	var longer := ask(s, row["personId"], {"durationSeasons": 3})
	t.eq([longer["durationSeasons"], longer["endSeason"]], [3, 3], "duração")
	t.eq(longer.merged({"durationSeasons": 1, "endSeason": 1}, true), base, "duração não muda dinheiro")
	var paid := ask(s, row["personId"], {"monthlyCents": asking + 10000})
	t.eq([paid["monthlyCents"], paid["immediateCents"], paid["untilSeasonEndCents"], paid["payrollMonthlyAfterCents"], paid["askingMonthlyCents"]],
			[asking + 10000, asking + 10000, 11 * (asking + 10000), asking + 10000, asking], "salário, a partir de 1/2")
	var both := ask(s, row["personId"], {"monthlyCents": asking + 10000, "durationSeasons": 3})
	t.eq(both, paid.merged({"durationSeasons": 3, "endSeason": 3}, true), "juntos")


## O custo cotado é o cobrado, em cada tipo de dia (A04).
func test_quoted_cost_is_charged(t) -> void:
	for start: Dictionary in [D.at(1, 1, 1), D.at(4, 30, 10), D.at(6, 14, 3), D.at(12, 5, 0)]:
		var s := P.career()
		C.go_to(s, start)
		var row: Dictionary = P.available(s, P.MECHANIC, 4)[0]
		var monthly: int = row["askingMonthlyCents"] + 30000
		var quote := ask(s, row["personId"], {"monthlyCents": monthly, "durationSeasons": 2})
		var free: int = quote["freeCashCents"]
		t.ok(P.offer(s, row["personId"], monthly, 2), "envio")
		C.go_to(s, quote["startsAt"].merged({"hour": 1}, true))
		var contract := P.contract(s, row["personId"])
		t.eq([contract["monthlyCents"], contract["endSeason"], C.ledger(s, "salary_capped", contract["id"])[0]["amountCents"]],
				[monthly, quote["endSeason"], -quote["immediateCents"]], "%s: contrato e parte imediata" % start)
		t.eq(P.ask(s, "economy:balance").value["freeCashCents"], free - quote["untilSeasonEndCents"], "%s: compromisso até 31/12" % start)


## Em 31/12 a pessoa começa em 1/1: compromisso e fim contam da temporada 2 (M4).
func test_last_day_belongs_to_the_next_season(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(12, 31, 23))
	var row: Dictionary = P.available(s, P.MECHANIC)[0]
	var quote := ask(s, row["personId"], {"monthlyCents": 600000, "durationSeasons": 1})
	t.eq([quote["startsAt"], quote["endSeason"], quote["untilSeasonEndCents"]], [D.at(1, 1, 0, 2), 2, 7200000], "temporada 2 inteira")
	t.eq(ask(s, row["personId"], {"durationSeasons": 5})["endSeason"], 6, "cinco temporadas")


## O menor salário que chega ao limite: um centavo a menos não chega (M7).
func test_top_salary(t) -> void:
	var s := P.career()
	var limit: int = P.market_slice()["scoring"]["ratioLimitBp"]
	for function_id in P.FUNCTIONS:
		for band in range(1, 6):
			var row: Dictionary = P.available(s, function_id, band)[0]
			var top: int = ask(s, row["personId"])["topMonthlyCents"]
			t.eq([Scoring.ratio_bp(top, row["askingMonthlyCents"], limit), Scoring.ratio_bp(top - 1, row["askingMonthlyCents"], limit) < limit], [limit, true], "%s, faixa %d" % [function_id, band])
	for asking in [1, 3, 7, 283333, 333333, 999999]:
		var top := Queries._top_cents(asking, limit)
		t.eq([Scoring.ratio_bp(top, asking, limit), Scoring.ratio_bp(top - 1, asking, limit) < limit], [limit, true], "pedido %d, que não divide exato" % asking)


## Os mesmos códigos do comando, e nenhum parâmetro estranho.
func test_refusals(t) -> void:
	var s := P.career()
	var id: String = P.available(s, P.MECHANIC)[0]["personId"]
	for case: Array in [[{"durationSeasons": 0}, "invalid_duration"], [{"durationSeasons": 6}, "invalid_duration"], [{"monthlyCents": 0}, "amount_not_positive"],
			[{"monthlyCents": -1}, "amount_not_positive"], [{"monthlyCents": Int64.MAX}, "salary_out_of_range"], [{"role": "titular"}, "invalid_role"],
			[{"monthlyCents": 0, "durationSeasons": 0}, "invalid_duration"]]:
		var payload: Dictionary = {"personId": id, "monthlyCents": 500000, "durationSeasons": 1}.merged(case[0], true)
		t.eq(P.ask(s, "market:quote", {"personId": id}.merged(case[0])).context.get("reason"), case[1], "cotação: %s" % case[0])
		t.eq(s.execute(P.F.cmd("market:offer", payload)).context.get("reason"), case[1], "comando: %s" % case[0])
	for extra: Dictionary in [{"monthlyCents": 1.0}, {"monthlyCents": "1"}, {"durationSeasons": null}, {"x": 1}, {"role": "capitão"}]:
		t.eq(P.ask(s, "market:quote", {"personId": id}.merged(extra)).context.get("reason"), "unexpected_params", str(extra))
	t.eq(P.ask(s, "market:quote", {"monthlyCents": 1}).context.get("reason"), "unexpected_params", "sem pessoa")
	# Em dezembro o custo até 31/12 é menor que o salário: a folha é que não cabe.
	C.go_to(s, D.at(12, 30, 23))
	P.hire(s, P.MECHANIC)
	t.eq(P.ask(s, "market:quote", {"personId": P.available(s, P.MECHANIC)[0]["personId"], "monthlyCents": Int64.MAX / 31}).is_ok, true, "valor alto que ainda cabe")
