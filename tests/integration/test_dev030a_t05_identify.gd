extends RefCounted
## DEV-030A T05 — `people:identify` (§4.4): quem é a pessoa, e nada além disso.

const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/time/advance_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _ask(s: RefCounted, ids: Array) -> Variant:
	return P.ask(s, "people:identify", {"personIds": ids}).value


func test_everyone_by_code(t) -> void:
	var s := P.career()
	L.go(s, D.at(1, 3))
	P.hire(s, P.MECHANIC)
	P.hire_driver(s, P.TITULAR)
	var hired: Dictionary = P.ask(s, "people:staff").value.filter(func(d: Dictionary) -> bool: return not d["staff"].is_empty())[0]["staff"][0]
	var driver: Dictionary = P.ask(s, "people:drivers").value[0]
	var free: Dictionary = P.available(s, P.ENGINEER)[0]
	var free_driver: Dictionary = P.drivers(s)[0]
	var youth: Dictionary = P.ask(s, "people:youths").value[0]
	var expected := [[hired, P.MECHANIC], [driver, ""], [free, P.ENGINEER], [free_driver, ""], [youth, ""]].map(func(p: Array) -> Dictionary:
		return {"personId": p[0]["personId"], "name": p[0]["name"], "functionId": p[1]})
	var ids: Array = expected.map(func(p: Dictionary) -> String: return p["personId"])
	t.eq(_ask(s, ids), expected, "contratado, piloto, livres e jovem, só com três campos")
	t.eq(_ask(s, ["person:999999999", ids[1], "", "x"]), [expected[1]], "código desconhecido fica de fora")
	t.eq(_ask(s, []), [], "nenhum")


func test_wrong_params(t) -> void:
	var s := P.career()
	for params: Dictionary in [{}, {"personIds": "person:1"}, {"personIds": [1]}, {"personIds": [], "x": 1}]:
		t.eq(P.ask(s, "people:identify", params).context.get("reason"), "unexpected_params", str(params))
	t.eq(P.ask(M.session(P.registry()), "people:identify", {"personIds": []}).context.get("reason"), "career_not_created", "antes da equipe")
