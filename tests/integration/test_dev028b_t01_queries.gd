extends RefCounted
## DEV-028B T01 a T03 — vagas do elenco, faixas e pontos ganhos nas consultas (§4.8,
## A03, A04, A08).

const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const Estimate := preload("res://core/domain/people/driver_estimate.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Section := preload("res://core/domain/people/people_section.gd")

const INTERNAL := ["values", "potentials", "valueOffsets", "potentialOffsets", "progress", "gainsThisSeason", "reserved"]


func _roster(s: RefCounted) -> Array:
	return P.ask(s, "people:roster").value.map(func(r: Dictionary) -> Array: return [r["role"], r["capacity"], r["occupied"], r["free"]])


func test_roster(t) -> void:
	var s := P.career()
	t.eq(_roster(s), [["titular", 2, 0, 2], ["reserve", 2, 0, 2]], "carreira nova")
	P.hire(s, P.MECHANIC)
	t.eq(_roster(s), [["titular", 2, 0, 2], ["reserve", 2, 0, 2]], "funcionário não conta")
	P.hire_driver(s, P.TITULAR)
	t.eq(_roster(s), [["titular", 2, 1, 1], ["reserve", 2, 0, 2]], "1 + 0")
	P.hire_driver(s, P.TITULAR)
	P.hire_driver(s, P.RESERVE, 2)
	t.eq(_roster(s), [["titular", 2, 2, 0], ["reserve", 2, 2, 0]], "2 + 2")
	t.ok(P.terminate(s, P.ask(s, "people:drivers").value[-1]["contractId"]), "rescinde um reserva")
	t.eq(_roster(s), [["titular", 2, 2, 0], ["reserve", 2, 1, 1]], "a vaga volta")
	t.eq(P.ask(s, "people:roster", {"x": 1}).context.get("reason"), "unexpected_params", "sem parâmetros")
	t.eq(P.ask(M.session(P.registry()), "people:roster").context.get("reason"), "career_not_created", "sem equipe")


## Com as 41 rivais e os pilotos delas na mesma seção, só os do jogador ocupam vaga.
func test_roster_with_rivals(t) -> void:
	var s := R.career()
	C.go_to(s, D.at(1, 3, 2))
	var team: String = F.state(s)["team"]["id"]
	var theirs: Array = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] != team and c["role"] != "")
	t.eq(theirs.size(), 164, "controle: quatro pilotos em cada rival")
	t.eq(_roster(s), [["titular", 2, 0, 2], ["reserve", 2, 0, 2]], "nenhum deles ocupa vaga")
	t.eq(P.ask(s, "people:drivers").value, [], "nem aparece no elenco")
	P.hire_driver(s, P.TITULAR)
	P.hire_driver(s, P.RESERVE, 2)
	t.eq(_roster(s), [["titular", 2, 1, 1], ["reserve", 2, 2, 0]], "só os do jogador")
	t.eq(P.ask(s, "people:drivers").value.size(), 3, "elenco")
	var id: String = P.drivers(s, P.PROSPECT)[0]["personId"]
	t.eq([P.TITULAR, P.RESERVE].map(func(role: String) -> int: return P.ask(s, "market:quote", {"personId": id, "role": role}).value["freeVacancies"]), [1, 0], "e a cotação conta igual")


func test_driver_bands(t) -> void:
	var expected: Array = P.payload(S.DRIVER_SALARY_BANDS)["items"].filter(func(b: Dictionary) -> bool: return b.has("order"))
	expected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	expected = expected.map(func(b: Dictionary) -> Dictionary: return {"bandId": b["id"], "order": b["order"]})
	var s := P.career()
	t.eq([P.ask(s, "people:driver_bands").value, expected.size()], [expected, 5], "as cinco, em ordem, antes de haver pilotos")
	C.go_to(s, D.at(1, 2, 1))
	P.hire_driver(s, P.TITULAR, 2, P.ELITE)
	P.hire_driver(s, P.RESERVE, 2, P.ELITE)
	t.eq(P.ask(s, "people:driver_bands").value, expected, "não depende de quantos há livres")
	t.eq(P.ask(M.session(P.registry()), "people:driver_bands").value, expected, "nem da equipe")
	t.eq(P.ask(s, "people:driver_bands", {"x": 1}).context.get("reason"), "unexpected_params", "sem parâmetros")


## Mês a mês, a soma do que o jogador vê subir é o campo; quem assina no ano o leva.
func test_gain_follows_the_season(t) -> void:
	var s := A.career()
	var ids: Array = [A.birthdays(s)[0][0], A.birthdays(s)[1][0]]
	for id: String in ids:
		t.ok(A.fund(s, id), "financia")
	var seen := {}
	var last := {}
	for id: String in ids:
		seen[id] = _zeros()
		last[id] = _shown(A.youth(s, id))
	for month in range(2, 13):
		C.go_to(s, D.at(month, 1, 1))
		for id: String in ids:
			var now := _shown(A.youth(s, id))
			for i in now.size():
				seen[id][i] += now[i] - last[id][i]
			last[id] = now
			t.eq(Estimate.gains(A.youth(s, id)), seen[id], "mês %d" % month)
	t.is_true(ids.any(func(id: String) -> bool: return seen[id].max() > 0), "controle: houve ganho")
	for id: String in ids:
		t.ok(P.offer_driver(s, id, P.TITULAR, A.row(s, id)["titularMonthlyCents"]), "propõe ao jovem de 18")
	C.go_to(s, D.at(12, 2, 1))
	var rows: Array = P.ask(s, "people:drivers").value
	t.eq(rows.size(), 2, "os dois assinaram")
	for row: Dictionary in rows:
		t.eq(_gains(row), seen[row["personId"]], "contratado mostra o que ganhou como jovem")
	t.ok(P.terminate(s, rows[0]["contractId"]), "rescinde")
	var free: Dictionary = P.drivers(s).filter(func(p: Dictionary) -> bool: return p["personId"] == rows[0]["personId"])[0]
	t.eq(_gains(free), seen[free["personId"]], "e livre também")
	t.eq(P.drivers(s).filter(func(p: Dictionary) -> bool: return p["personId"] != free["personId"]).all(
			func(p: Dictionary) -> bool: return _gains(p) == _zeros()), true, "quem nunca treinou, zero")


## Nenhum valor interno nas consultas de piloto, nem campo novo nos jovens (T03).
func test_no_internal_value(t) -> void:
	var s := A.career()
	A.fund(s, A.youth_ids(s)[0])
	P.hire_driver(s, P.TITULAR)
	for case: Array in [["people:drivers", {}], ["people:roster", {}], ["people:driver_bands", {}], ["market:list", {"kind": "driver"}], ["people:youths", {}]]:
		var found := _keys(P.ask(s, case[0], case[1]).value)
		t.eq(INTERNAL.filter(func(k: String) -> bool: return found.has(k)), [], "%s: só estimativas" % case[0])
	var keys := ["attributeId", "value", "potential", "gain"]
	t.eq([P.ask(s, "people:drivers").value[0]["attributes"][0].keys(), P.drivers(s)[0]["attributes"][0].keys()], [keys, keys], "piloto")
	t.eq(P.ask(s, "people:youths").value[0]["attributes"][0].keys(), keys.slice(0, 3), "jovem sem o campo")
	t.eq(P.ask(s, "people:drivers").value[0]["attributes"].map(func(a: Dictionary) -> String: return a["attributeId"]),
			P.people_slice()["drivers"]["attributeIds"], "na ordem do catálogo")


## Ler não muda nada.
func test_queries_do_not_write(t) -> void:
	var s := P.career()
	P.hire_driver(s, P.TITULAR)
	var before: Dictionary = s.capture_snapshot().value
	for type: String in ["people:roster", "people:driver_bands", "people:drivers"]:
		var got: Variant = P.ask(s, type).value
		got.clear()
	t.eq(s.capture_snapshot().value, before, "save igual")


func _zeros() -> Array:
	return Section.no_evolution(16)["gainsThisSeason"]


func _shown(driver: Dictionary) -> Array:
	return Estimate.of(driver, range(16)).map(func(a: Dictionary) -> int: return a["value"])


func _gains(row: Dictionary) -> Array:
	return row["attributes"].map(func(a: Dictionary) -> int: return a["gain"])


## Toda chave, em qualquer profundidade.
func _keys(value: Variant) -> Dictionary:
	var out := {}
	if value is Dictionary:
		for k: Variant in value:
			out[k] = true
			out.merge(_keys(value[k]))
	elif value is Array:
		for item: Variant in value:
			out.merge(_keys(item))
	return out
