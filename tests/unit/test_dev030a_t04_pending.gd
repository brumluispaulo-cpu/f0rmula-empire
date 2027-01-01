extends RefCounted
## DEV-030A T04 — pendências (§4.5): a tabela dos assuntos nos dois lados de cada
## limite, com dados sintéticos; a leitura real fica no fim.

const Pending := preload("res://core/application/notices/pending_items.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const Fac := preload("res://tests/fixtures/modules/facilities_lab.gd")
const L := preload("res://tests/fixtures/time/advance_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const CAP := 2500000000


func _date(month: int, day: int, season: int = 1) -> Dictionary:
	return {"season": season, "month": month, "day": day}


## Dados de uma equipe sem nada pendente em 10/6, 0h, mais o que o caso troca.
func _data(extra: Dictionary = {}, now: Dictionary = D.at(6, 10)) -> Dictionary:
	return {"now": now, "delinquency": {"stage": null, "days": null, "oldestDueAt": null, "nextMilestoneAt": null, "overdueCents": 0, "overdue": [], "endedAt": null},
			"cap": {"capCents": CAP, "spentCents": 0, "reservedCents": 0, "marginCents": CAP}, "sponsorOffers": {"slots": []}, "sponsors": [],
			"staff": [], "drivers": [], "market": {"pending": [], "answers": []}, "works": [], "projection": [], "names": {},
			"youths": [], "academy": {"free": 0}, "trainsThisSeason": false}.merged(extra, true)


## A única linha do assunto; {} se não há.
func _one(t, data: Dictionary, id: String) -> Dictionary:
	var found := Pending.list(data).filter(func(i: Dictionary) -> bool: return i["id"] == id)
	t.is_true(found.size() <= 1, "%s: uma linha por assunto" % id)
	return {} if found.is_empty() else found[0]


func _level(t, data: Dictionary, id: String) -> String:
	return _one(t, data, id).get("level", "")


func test_nothing(t) -> void:
	t.eq(Pending.list(_data()), [], "equipe em dia")


func test_debt_is_one_line(t) -> void:
	var late := func(stage: String, days: int, next: Variant, ended: Variant = null) -> Dictionary:
		return _data({"delinquency": {"stage": stage, "days": days, "oldestDueAt": D.at(3, 1), "nextMilestoneAt": next, "overdueCents": 700,
				"overdue": [{}, {}], "endedAt": ended}})
	for case: Array in [["alert", 5, D.at(5, 30), null, "overdue"], ["crisis", 101, D.at(6, 29), null, "crisis"], ["insolvent", 121, null, null, "insolvent"],
			["insolvent", 120, null, D.at(6, 29), "career_ended"]]:
		var data: Dictionary = late.call(case[0], case[1], case[2], case[3])
		var item := _one(t, data, "debt")
		t.eq([item["level"], item["kind"], item["target"]], ["critical", case[4], {"area": "company", "tab": "finances", "itemId": ""}], case[4])
		t.eq(item["args"], {"date": _date(3, 1), "count": 2, "amountCents": 700, "days": case[1],
				"daysLeft": null if case[2] == null else (19 if case[0] == "crisis" else -11)}, "%s: dados" % case[4])


func test_cap(t) -> void:
	for case: Array in [[CAP / 10 + 1, ""], [CAP / 10, "important"], [0, "important"], [-1, "critical"]]:
		t.eq(_level(t, _data({"cap": {"capCents": CAP, "spentCents": 0, "reservedCents": CAP - case[0], "marginCents": case[0]}}), "cap"), case[1], "margem %d" % case[0])
	for spent in [CAP + 5, CAP - 5]:  # gasto acima e abaixo do teto: a margem é negativa nos dois
		var item := _one(t, _data({"cap": {"capCents": CAP, "spentCents": spent, "reservedCents": 10, "marginCents": CAP - spent - 10}}), "cap")
		t.eq([item["kind"], item["args"]["spentCents"], item["args"]["reservedCents"]], ["cap_over", spent, 10], "gasto e comprometido separados")


func test_projected_cash(t) -> void:
	var days := [[1, 5], [2, 0], [3, -1], [4, -9]].map(func(p: Array) -> Dictionary: return {"date": _date(7, p[0]), "balanceCents": p[1]})
	var item := _one(t, _data({"projection": days}), "cash")
	t.eq([item["level"], item["args"]], ["important", {"date": _date(7, 3), "amountCents": -1}], "o primeiro dia abaixo de zero")
	t.eq(_one(t, _data({"projection": days.slice(0, 2)}), "cash"), {}, "zero não é negativo")


func test_sponsor_offers(t) -> void:
	var offers := func(rows: Array) -> Dictionary:
		return _data({"sponsorOffers": {"slots": rows.map(func(r: Array) -> Dictionary: return {"slotId": r[0], "offers": r.slice(1).map(
				func(day: int) -> Dictionary: return {"id": "o", "slotId": r[0], "expiresAt": D.at(6, day, 23)})})}})
	t.eq(_level(t, offers.call([["a", 14]]), "sponsor_offers"), "info", "vence em 4 dias")
	t.eq(_level(t, offers.call([["a", 14], ["b", 13]]), "sponsor_offers"), "important", "uma em 3 dias")
	t.eq(_level(t, offers.call([["a", 10]]), "sponsor_offers"), "important", "hoje")
	t.eq(_level(t, offers.call([["a"], ["b"]]), "sponsor_offers"), "", "nenhuma")
	var one := _one(t, offers.call([["a", 20, 21], ["b"]]), "sponsor_offers")
	t.eq([one["target"], one["args"]], [{"area": "company", "tab": "contracts", "itemId": "a"}, {"date": _date(6, 20), "count": 2}], "um espaço só leva a ele")
	t.eq(_one(t, offers.call([["a", 20], ["b", 21]]), "sponsor_offers")["target"]["itemId"], "", "vários, ao começo")


func test_contract_notice(t) -> void:
	for case: Array in [[_date(10, 1), 1, 91, ""], [_date(10, 2), 1, 90, "info"], [_date(11, 30), 1, 31, "info"], [_date(12, 1), 1, 30, "important"],
			[_date(12, 31), 1, 0, "important"], [_date(12, 31), 2, 365, ""]]:
		t.eq(Pending.contract_notice(case[0], case[1]), {"days": case[2], "level": case[3]}, "%s até a temporada %d" % [case[0], case[1]])
		var now: Dictionary = D.at(case[0]["month"], case[0]["day"], 23)
		for id: String in ["staff_contracts", "driver_contracts", "sponsor_contracts"]:
			var item := _one(t, _contracts(now, case[1], 1), id)
			t.eq([item.get("level", ""), item.get("args", {}).get("days", case[2])], [case[3], case[2]], "%s de acordo com a função" % id)


## `count` contratos de cada tipo até a temporada dada.
func _contracts(now: Dictionary, season: int, count: int) -> Dictionary:
	var rows := range(count).map(func(i: int) -> Dictionary: return {"personId": "person:%d" % i, "name": {"given": "P%d" % i}, "endSeason": season})
	return _data({"staff": [{"departmentId": "x", "staff": rows}, {"departmentId": "y", "staff": []}], "drivers": rows, "sponsors": range(count).map(
			func(i: int) -> Dictionary: return {"id": "sponsor_contract:%d" % i, "sponsorId": "sponsor:%d" % i, "startSeason": season, "durationSeasons": 1})}, now)


func test_contract_targets(t) -> void:
	var places := {"staff_contracts": ["people", "staff", "person:0"], "driver_contracts": ["people", "drivers", "person:0"],
			"sponsor_contracts": ["company", "contracts", "sponsor_contract:0"]}
	for id: String in places:
		var at: Array = places[id]
		t.eq(_one(t, _contracts(D.at(11, 1), 1, 1), id)["target"], {"area": at[0], "tab": at[1], "itemId": at[2]}, "%s: um leva a ele" % id)
		var many := _one(t, _contracts(D.at(11, 1), 1, 3), id)
		t.eq([many["target"]["itemId"], many["args"]["count"], many["args"].has("name")], ["", 3, false], "%s: vários, à lista" % id)
	var mixed := _contracts(D.at(12, 5), 1, 1)
	mixed["staff"][0]["staff"].append({"personId": "person:9", "endSeason": 2})
	t.eq(_one(t, mixed, "staff_contracts")["args"]["count"], 1, "quem termina depois não conta")
	t.eq(Pending.contract_notice(_date(12, 5), 1)["days"], 26, "dias")


func test_offers_to_people(t) -> void:
	var now := D.at(1, 11, 23)
	var data := _data({"market": {"pending": [{"personId": "person:1", "respondsAt": D.at(1, 12)}], "answers": [
			{"personId": "person:2", "answeredAt": D.at(1, 4), "accepted": false}, {"personId": "person:3", "answeredAt": D.at(1, 3), "accepted": true}]},
			"names": {"person:1": {"given": "A"}, "person:2": {"given": "B"}}}, now)
	var sent := _one(t, data, "offers_sent")
	t.eq([sent["level"], sent["args"]["name"], sent["target"]], ["info", {"given": "A"}, {"area": "market", "tab": "hiring", "itemId": "offers"}], "enviada")
	var answered := _one(t, data, "offers_answered")
	t.eq([answered["args"]["count"], answered["args"]["name"], answered["args"]["accepted"], answered["target"]["itemId"]], [1, {"given": "B"}, false, "offers"], "sétimo dia, às 23h")
	data["now"] = D.at(1, 12)
	t.eq(_one(t, data, "offers_answered"), {}, "oitavo dia")
	data["now"] = D.at(1, 5)
	t.eq([_one(t, data, "offers_answered")["args"]["count"], _one(t, data, "offers_answered")["target"]["itemId"]], [2, "offers"], "várias, mesmo destino")


func test_works(t) -> void:
	var works := func(rows: Array) -> Dictionary: return _data({"works": rows.map(func(r: Array) -> Dictionary:
		return {"id": "facility_work:9", "facilityId": r[0], "targetLevel": 2, "completesAt": r[1]})})
	var one := _one(t, works.call([["facility:garage", D.at(12, 31)]]), "works")
	t.eq([one["level"], one["args"], one["target"]], ["info", {"date": _date(12, 31), "count": 1, "lateDate": null, "facilityId": "facility:garage", "level": 2},
			{"area": "company", "tab": "facilities", "itemId": "facility:garage"}], "termina em 31/12, 0h: dentro")
	t.eq(_one(t, works.call([["a", D.at(1, 1, 0, 2)]]), "works")["args"]["lateDate"], _date(1, 1, 2), "um dia depois: passa")
	var many := _one(t, works.call([["a", D.at(3, 1, 0, 2)], ["b", D.at(7, 1)], ["c", D.at(2, 1, 0, 2)]]), "works")
	t.eq([many["args"], many["target"]["itemId"]], [{"date": _date(7, 1), "count": 3, "lateDate": _date(2, 1, 2)}, ""], "várias numa linha")


## Nível, depois data, depois id; a mesma lista em qualquer ordem de entrada.
func test_order(t) -> void:
	var data := _contracts(D.at(12, 5), 1, 1).merged({"cap": {"capCents": 100, "spentCents": 0, "reservedCents": 101, "marginCents": -1},
			"projection": [{"date": _date(12, 6), "balanceCents": -1}], "works": [{"facilityId": "a", "targetLevel": 1, "completesAt": D.at(12, 20)}],
			"market": {"pending": [{"personId": "p", "respondsAt": D.at(12, 6)}], "answers": []}}, true)
	var ids := Pending.list(data).map(func(i: Dictionary) -> String: return i["id"])
	t.eq(ids, ["cap", "cash", "driver_contracts", "sponsor_contracts", "staff_contracts", "offers_sent", "works"], "ordem")


# --- Leitura real ---------------------------------------------------------------

func _read(s: RefCounted) -> Array:
	var r := Pending.read(s)
	return Pending.list(r.value) if r.is_ok else [r.context]


func test_real_session(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 3))
	t.ok(Fac.build(s, Fac.TRAINING), "obra")
	var person := P.propose(s, P.MECHANIC)
	var before: Dictionary = M.fingerprint(s)
	var by_id := {}
	for item: Dictionary in _read(s):
		by_id[item["id"]] = item
	t.eq(M.fingerprint(s), before, "nada foi gravado")
	t.eq([by_id["offers_sent"]["args"]["name"], by_id["works"]["target"]["itemId"]], [person["name"], Fac.TRAINING], "nome da pessoa e código da instalação")
	t.is_true(by_id.has("sponsor_offers"), "ofertas do mês")
	Fac.cancel(s, Fac.ask(s, "works").value[0]["id"])
	t.is_false(_read(s).any(func(i: Dictionary) -> bool: return i["id"] == "works"), "some ao cancelar")
	Fac.build(s, Fac.TRAINING)
	L.go(s, Fac.ask(s, "works").value[0]["completesAt"])
	t.is_false(_read(s).any(func(i: Dictionary) -> bool: return i["id"] == "works"), "some ao concluir")


func test_real_debt(t) -> void:
	var s := L.broke()
	for case: Array in [[D.at(3, 1), "overdue", 90], [D.at(5, 29, 23), "overdue", 1], [D.at(5, 30), "crisis", 30], [D.at(6, 28), "crisis", 1], [D.at(6, 29), "career_ended", null]]:
		L.go(s, case[0])
		var debt: Dictionary = _read(s).filter(func(i: Dictionary) -> bool: return i["id"] == "debt")[0]
		t.eq([debt["kind"], debt["args"]["daysLeft"]], [case[1], case[2]], "%s" % case[0])


func test_draft_has_no_items(t) -> void:
	t.is_false(Pending.read(M.session(P.registry())).is_ok, "sem equipe")


## DEV-028C §4.9: os três assuntos da academia, nos dois lados de cada condição.
func test_academy(t) -> void:
	var y := func(id: String, band: Variant, paid: Variant) -> Dictionary:
		return {"personId": id, "name": {"given": id, "family": "x"}, "band": band, "funding": null if paid == null else {"monthPaid": paid}}
	for case: Array in [[2, true, "info"], [2, false, ""], [0, false, ""]]:
		t.eq(_level(t, _data({"academy": {"free": case[0]}, "trainsThisSeason": case[1]}), "youth_place"), case[2], "vagas %d, treina %s" % [case[0], case[1]])
	var youths := [y.call("a", null, false), y.call("b", "faixa", true), y.call("c", "faixa", null), y.call("d", null, true)]
	var data := _data({"youths": youths})
	t.eq([_one(t, data, "youth_untrained")["level"], _one(t, data, "youth_untrained")["target"]["itemId"], _one(t, data, "youth_untrained")["args"]["date"]], ["important", "a", _date(6, 1)], "sem treino: leva a ele")
	t.eq([_one(t, data, "youth_can_sign")["level"], _one(t, data, "youth_can_sign")["target"]], ["info", {"area": "people", "tab": "academy", "itemId": "b"}], "só financiado com faixa")
	data["youths"] += [y.call("e", "faixa", false)]
	t.eq([_one(t, data, "youth_untrained"), _one(t, data, "youth_can_sign")].map(func(i: Dictionary) -> Array: return [i["args"]["count"], i["target"]["itemId"]]), [[2, "funded"], [2, "funded"]], "vários: a seção")
	data["market"] = {"pending": [{"personId": "b", "respondsAt": D.at(6, 11)}], "answers": []}
	t.eq(_one(t, data, "youth_can_sign")["target"]["itemId"], "e", "com proposta pendente, fora")
