extends RefCounted
## DEV-028A T14 — com as 41 rivais da DEV-025A na carreira de produção: folha, histórico
## e cotação só da equipe do jogador, embora a seção `people` guarde todos os contratos.

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const P := R.P

const EMPTY := {"salary_capped": 0, "salary_other": 0, "salary_driver": 0}


## 3/1, com as rivais nascidas.
static func _career() -> RefCounted:
	var s := R.career()
	C.go_to(s, D.at(1, 3, 2))
	return s


static func _payroll(s: RefCounted) -> Dictionary:
	return P.ask(s, "people:payroll").value


static func _rival_contracts(s: RefCounted) -> Array:
	var team: String = P.F.state(s)["team"]["id"]
	return P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] != team)


static func _departments(payroll: Dictionary) -> Dictionary:
	var out := {}
	for d: Dictionary in payroll["departments"]:
		if d["monthlyCents"] != 0:
			out[d["departmentId"]] = d["monthlyCents"]
	return out


func test_payroll_is_only_the_players(t) -> void:
	var s := _career()
	t.eq(R.contracts(P.people(s)).size(), 41, "controle: as 41 rivais têm contratos, e o jogador nenhum")
	var payroll := _payroll(s)
	t.eq([payroll["monthlyCents"], payroll["staffMonthlyCents"], payroll["byKind"], _departments(payroll)], [0, 0, EMPTY, {}], "equipe vazia: folha zero")
	t.eq(payroll["departments"].size(), P.people_slice()["departmentIds"].size(), "todos os departamentos, zerados")
	P.hire(s, P.MECHANIC)
	P.hire(s, P.ADMINISTRATIVE)
	P.hire_driver(s, P.TITULAR)
	# O esperado sai dos salários que o jogador contratou, e não da consulta.
	var own: Array = R.contracts(P.people(s))[P.F.state(s)["team"]["id"]]
	t.eq(own.size(), 3, "três contratos")
	var staff := {}
	var driver := 0
	for c: Dictionary in own:
		if c["role"] != "":
			driver += c["monthlyCents"]
		else:
			staff[P.people_slice()["functions"][c["functionId"]]["departmentId"]] = c["monthlyCents"]
	var staff_total: int = staff.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	payroll = _payroll(s)
	t.eq([payroll["monthlyCents"], payroll["staffMonthlyCents"], payroll["byKind"]["salary_driver"], _departments(payroll)],
			[staff_total + driver, staff_total, driver, staff], "só os três contratos do jogador")
	t.eq(payroll["byKind"].values().reduce(func(a: int, b: int) -> int: return a + b, 0), payroll["monthlyCents"], "por classe do teto também")


func test_history_is_only_the_players(t) -> void:
	var s := _career()
	for kind in ["staff", "driver"]:
		t.eq(P.ask(s, "people:history", {"kind": kind}).value, [], "%s: nenhuma linha das rivais" % kind)
	var rivals := _rival_contracts(s)
	var sample: Array = []
	for team: String in R.contracts(P.people(s)):
		var of_team := rivals.filter(func(c: Dictionary) -> bool: return c["teamId"] == team)
		sample.append(of_team.filter(func(c: Dictionary) -> bool: return c["role"] == "")[0])
		sample.append(of_team.filter(func(c: Dictionary) -> bool: return c["role"] != "")[0])
	t.eq(sample.size(), 82, "controle: um funcionário e um piloto de cada rival")
	t.eq(sample.filter(func(c: Dictionary) -> bool: return P.ask(s, "people:history", {"personId": c["personId"]}).value != []), [], "pessoa de rival: lista vazia")
	P.hire(s, P.MECHANIC)
	P.hire_driver(s, P.RESERVE)
	var mechanic: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == P.F.state(s)["team"]["id"] and c["role"] == "")[0]
	t.ok(P.terminate(s, mechanic["id"]), "rescinde")
	var rows: Array = P.ask(s, "people:history", {"kind": "staff"}).value
	t.eq(rows.map(func(r: Dictionary) -> Array: return [r["kind"], r["personId"]]), [["terminated", mechanic["personId"]], ["hired", mechanic["personId"]]], "as duas do jogador")
	t.eq(P.ask(s, "people:history", {"kind": "driver"}).value.size(), 1, "e o piloto")


## A pessoa de uma rival não aparece entre os livres; a cotação dela traz a multa (DEV-025B).
func test_market_does_not_reach_them(t) -> void:
	var s := _career()
	var rivals := _rival_contracts(s)
	var hired := {}
	for c: Dictionary in rivals:
		hired[c["personId"]] = true
	var free: Array = P.ask(s, "market:list").value + P.drivers(s)
	t.is_true(free.size() > 0 and free.all(func(p: Dictionary) -> bool: return not hired.has(p["personId"])), "livres: ninguém das rivais")
	var staff: Dictionary = rivals.filter(func(c: Dictionary) -> bool: return c["role"] == "")[0]
	var quote: Dictionary = P.ask(s, "market:quote", {"personId": staff["personId"], "monthlyCents": staff["monthlyCents"], "durationSeasons": 1}).value
	t.is_true(quote["feeCents"] > 0 and not JSON.stringify(quote).contains(staff["teamId"]), "cotação: com a multa, sem dizer o contrato")
