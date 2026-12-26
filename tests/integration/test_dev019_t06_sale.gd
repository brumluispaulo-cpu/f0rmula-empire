extends RefCounted
## DEV-019 T06 — venda de instalação com vaga ocupada: o `people` recusa e a
## transação inteira se desfaz (§4.3, DEV-018 B2). Alvo da M7.

const Result := preload("res://core/contracts/result.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func test_sale_with_occupied_seats(t) -> void:
	var s := P.career([L.AERO, L.RESEARCH[1]])
	P.hire(s, P.ENGINEER, 3)
	P.hire(s, P.ENGINEER, 2, 2)
	t.ok(L.sell(s, L.RESEARCH[1]), "cinco engenheiros cabem no outro centro")
	t.eq(P.staff_count(s), 5, "ninguém saiu")
	var before := M.fingerprint(s)
	t.eq(L.why(L.sell(s, L.AERO)), [Result.INVALID_STATE, "capacity_occupied"], "o último centro, não")
	t.eq(M.fingerprint(s), before, "a venda se desfez inteira")


## Garagem no nível 2: 12 vagas para mecânicos e engenheiros de corrida.
func test_shared_seats_in_the_sale(t) -> void:
	var s := P.career()
	t.ok(L.upgrade(s, P.GARAGE), "obra")
	C.go_to(s, D.at(2, 1))
	t.eq(L.of(s, P.GARAGE)["level"], 2, "nível 2")
	P.hire(s, P.MECHANIC, 3)
	P.hire(s, P.RACE_ENGINEER, 3)
	t.eq(_garage(s), [12, 6, 6], "seis ocupadas de doze")
	var again: RefCounted = M.restore(s.capture_snapshot().value, P.registry()).value
	t.ok(L.sell(again, P.GARAGE), "seis cabem no nível 1")
	t.eq(_garage(again), [6, 6, 0], "cheia")
	P.hire(s, P.MECHANIC, 1, 2)
	t.eq(L.why(L.sell(s, P.GARAGE)), [Result.INVALID_STATE, "capacity_occupied"], "sete não cabem")
	t.eq([L.of(s, P.GARAGE)["level"], _garage(s)], [2, [12, 7, 5]], "nada mudou")


func _garage(s: RefCounted) -> Array:
	for g: Dictionary in P.ask(s, "people:capacity").value:
		if g["groupId"] == P.GARAGE:
			return [g["capacity"], g["occupied"], g["free"]]
	return []
