extends RefCounted
## DEV-028A T03 — `people:history` e `staffMonthlyCents` (§4.8). Alvos de M14 e M15.

const Composition := preload("res://ui/composition/career_composition.gd")
const Queries := preload("res://modules/people/people_queries.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const KEYS := ["at", "kind", "personId", "name", "functionId", "role", "contractId", "monthlyCents", "endSeason", "penaltyCents"]


static func _ask(s: RefCounted, params: Dictionary) -> Variant:
	return P.ask(s, "people:history", params).value


static func _brief(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> Array: return [r["personId"], r["kind"], r["at"]["month"], r["at"]["day"]])


func test_hired_left_and_hired_again(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 3, 2))
	var people := P.available(s, P.MECHANIC, 2)
	var a: String = people[0]["personId"]
	var b: String = people[1]["personId"]
	t.eq(_ask(s, {"kind": "staff"}), [], "ninguém ainda")
	P.offer(s, b, 500000, 3)
	P.offer(s, a, 460000, 2)
	C.go_to(s, D.at(1, 4, 1))
	P.hire_driver(s, P.TITULAR)
	var first := P.contract(s, a)
	var second := P.contract(s, b)
	var penalty: int = P.ask(s, "people:terminate_quote", {"contractId": first["id"]}).value["penaltyCents"]
	t.ok(P.terminate(s, first["id"]), "rescisão")
	P.offer(s, a, 450000, 1)
	C.go_to(s, D.at(1, 6, 1))
	# Empate às 0h de 4/1: o contrato de número maior vem antes.
	t.eq(_brief(_ask(s, {"kind": "staff"})), [[a, "hired", 1, 6], [a, "terminated", 1, 5], [a, "hired", 1, 4], [b, "hired", 1, 4]], "da mais nova para a mais antiga, com quem saiu")
	var rows: Array = _ask(s, {"personId": a})
	t.eq(_brief(rows), [[a, "hired", 1, 6], [a, "terminated", 1, 5], [a, "hired", 1, 4]], "só a pessoa")
	t.eq(rows[1], {"at": D.at(1, 5, 1), "kind": "terminated", "personId": a, "name": people[0]["name"], "functionId": P.MECHANIC, "role": "", "contractId": first["id"],
			"monthlyCents": 460000, "endSeason": 2, "penaltyCents": penalty}, "rescisão com os dados da contratação")
	t.eq([rows[2].keys(), rows[2]["penaltyCents"], rows[2]["monthlyCents"], rows[2]["endSeason"]], [KEYS, null, 460000, 2], "contratação")
	t.eq(_ask(s, {"personId": b})[0]["contractId"], second["id"], "contrato")
	var drivers: Array = _ask(s, {"kind": "driver"})
	t.eq([drivers.size(), drivers[0]["functionId"], drivers[0]["role"], drivers[0].keys()], [1, "", "titular", KEYS], "piloto, sem valor interno")
	t.eq(_ask(s, {"personId": drivers[0]["personId"]}), drivers, "piloto pela pessoa")
	t.eq([_ask(s, {"personId": P.available(s, P.ENGINEER)[0]["personId"]}), _ask(s, {"personId": "person:999999999"}), _ask(s, {"personId": ""})], [[], [], []], "livre e desconhecido")
	# Depois de salvar e reabrir, e sem dividir memória com o estado (A10).
	var before: Array = _ask(s, {"kind": "staff"})
	var again: RefCounted = Composition.restore(s.capture_snapshot().value, P.registry()).value
	t.eq(_ask(again, {"kind": "staff"}), before, "igual depois de reabrir")
	before[0]["name"]["given"] = "x"
	before[0]["at"]["day"] = 30
	t.is_true(_ask(s, {"kind": "staff"})[0]["name"]["given"] != "x" and _ask(s, {"kind": "staff"})[0]["at"]["day"] == 6, "cópia")


## Contratação e rescisão do mesmo contrato na mesma hora: a rescisão antes.
func test_same_instant(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 3, 2))
	P.propose(s, P.MECHANIC)
	D.move_to(s, D.at(1, 4, 0))
	var contract: Dictionary = P.people(s)["contracts"][0]
	t.ok(P.terminate(s, contract["id"]), "rescisão às 0h")
	t.eq(_brief(_ask(s, {"kind": "staff"})), [[contract["personId"], "terminated", 1, 4], [contract["personId"], "hired", 1, 4]], "ordem")


## Só da equipe do jogador: uma entrada de outra equipe não aparece.
func test_only_the_players_team(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 3, 2))
	P.hire(s, P.MECHANIC)
	var section := P.people(s).duplicate(true)
	var career: Dictionary = P.F.state(s)
	var person: Dictionary = section["persons"].filter(func(p: Dictionary) -> bool: return not p["history"].is_empty())[0]
	var view := {"section": section, "career": career}
	t.eq(Queries.history(view, P.F.qry("people:history", {"kind": "staff"})).value.size(), 1, "da equipe")
	person["history"][0]["data"]["teamId"] = "team:99"
	t.eq(Queries.history(view, P.F.qry("people:history", {"kind": "staff"})).value, [], "de outra")


func test_wrong_params(t) -> void:
	var s := P.career()
	for params: Dictionary in [{}, {"kind": "youth"}, {"kind": 1}, {"personId": 3}, {"personId": "person:1", "kind": "staff"}, {"x": 1}]:
		t.eq(P.ask(s, "people:history", params).context.get("reason"), "unexpected_params", str(params))
	t.eq(P.ask(M.session(P.registry()), "people:history", {"kind": "staff"}).context.get("reason"), "career_not_created", "antes da equipe")


func test_staff_payroll(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 3, 2))
	var total := func() -> Array:
		var payroll: Dictionary = P.ask(s, "people:payroll").value
		return [payroll["monthlyCents"], payroll["staffMonthlyCents"]]
	t.eq(total.call(), [0, 0], "ninguém")
	P.hire_driver(s, P.TITULAR)
	var driver: int = P.ask(s, "people:drivers").value[0]["monthlyCents"]
	t.eq(total.call(), [driver, 0], "só piloto")
	P.hire(s, P.MECHANIC)
	P.hire(s, P.ADMINISTRATIVE)
	var staff: int = P.available(s, P.MECHANIC, 1)[0]["askingMonthlyCents"] + P.available(s, P.ADMINISTRATIVE, 1)[0]["askingMonthlyCents"]
	t.eq(total.call(), [driver + staff, staff], "os dois")
