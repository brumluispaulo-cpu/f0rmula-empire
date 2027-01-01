extends RefCounted
## DEV-023+024 T06 e T08, T-14 — filtro, lista de observação e o que as consultas
## mostram (§4.1, §4.8, A10). Alvos das M8, M16 e M17.

const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const TeamAcademy := preload("res://core/domain/academy/team_academy.gd")
const Section := preload("res://core/domain/academy/academy_section.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _filter(s: RefCounted, minimums: Array) -> Array:
	return L.why(A.run(s, "set_filter", {"minimums": minimums.map(func(m: Array) -> Dictionary: return {"attributeId": m[0], "minEstimate": m[1]})}))


func _listed(s: RefCounted, params: Dictionary) -> Array:
	return A.ask(s, "list", params).value.map(func(y: Dictionary) -> String: return y["personId"])


## O filtro olha a estimativa mostrada, não o valor interno (M16).
func test_filter_uses_the_estimate(t) -> void:
	var s := A.career()
	var one: String = A.ids([3])[0]
	var rows: Array = A.ask(s, "list").value
	var shown := func(y: Dictionary) -> int: return y["attributes"][3]["value"]
	var differ := 0
	for minimum in range(20, 51):
		_filter(s, [[one, minimum]])
		var expected: Array = rows.filter(func(y: Dictionary) -> bool: return shown.call(y) >= minimum).map(func(y: Dictionary) -> String: return y["personId"])
		t.eq(_listed(s, {"onlyFilter": true}), expected, "mínimo %d" % minimum)
		var inside: Array = P.people(s)["youths"].filter(func(y: Dictionary) -> bool: return y["values"][3] >= minimum).map(func(y: Dictionary) -> String: return y["personId"])
		differ += 1 if inside != expected else 0
	t.is_true(differ > 0, "controle: pelo valor interno seria outra lista")
	t.eq(_listed(s, {}).size(), 12, "sem o parâmetro, todos")
	_filter(s, [])
	t.eq(_listed(s, {"onlyFilter": true}).size(), 12, "filtro vazio, todos")

	var three := [[0, 30], [3, 32], [7, 28]]
	var passes := func(y: Dictionary, m: Array) -> bool: return y["attributes"][m[0]]["value"] >= m[1]
	var all: Array = rows.filter(func(y: Dictionary) -> bool: return three.all(func(m: Array) -> bool: return passes.call(y, m)))
	_filter(s, three.map(func(m: Array) -> Array: return [A.ids([m[0]])[0], m[1]]))
	t.eq(_listed(s, {"onlyFilter": true}), all.map(func(y: Dictionary) -> String: return y["personId"]), "todos os mínimos ao mesmo tempo")
	t.is_true(all.size() > 0 and three.all(func(m: Array) -> bool: return rows.filter(func(y: Dictionary) -> bool: return passes.call(y, m)).size() > all.size()),
			"controle: cada mínimo sozinho deixaria passar mais")
	A.run(s, "watch", {"personId": all[0]["personId"]})
	A.run(s, "watch", {"personId": rows.filter(func(y: Dictionary) -> bool: return not all.has(y))[0]["personId"]})
	t.eq(_listed(s, {"onlyFilter": true, "onlyWatched": true}), [all[0]["personId"]], "os dois parâmetros juntos: valem os dois")


func test_filter_limits(t) -> void:
	var s := A.career()
	var x := A.ids([0, 1, 2, 3])
	t.ok(A.run(s, "set_filter", {"minimums": [{"attributeId": x[0], "minEstimate": 0}, {"attributeId": x[1], "minEstimate": 100}, {"attributeId": x[2], "minEstimate": 1}]}), "três, de 0 a 100")
	var saved: Dictionary = A.section(s)["filter"]
	for case: Array in [[x.map(func(id: String) -> Array: return [id, 1]), "filter_too_many"], [[["driver_attribute:x", 1]], "filter_attribute_unknown"], [[[x[0], 1], [x[0], 2]], "filter_attribute_repeated"],
			[[[x[0], -1]], "filter_value_out_of_range"], [[[x[0], 101]], "filter_value_out_of_range"], [[[x[0], 1.0]], "filter_shape"]]:
		t.eq(_filter(s, case[0]), ["INVALID_STATE", case[1]], case[1])
	t.eq(L.why(A.run(s, "set_filter", {"minimums": [7]})), ["INVALID_STATE", "filter_shape"], "malformado")
	t.eq(A.section(s)["filter"], saved, "a recusa mantém o anterior")
	t.eq(A.section(A.open(A.snapshot(s)))["filter"], saved, "guardado e restaurado")


func test_watchlist(t) -> void:
	var s := A.career()
	var ids := A.youth_ids(s)
	var run := func(name: String, id: String) -> Array: return L.why(A.run(s, name, {"personId": id}))
	for i: int in [4, 1]:
		t.ok(A.run(s, "watch", {"personId": ids[i]}), "observa")
	t.eq([_listed(s, {"onlyWatched": true}), A.section(s)["watchlist"]], [[ids[1], ids[4]], [ids[4], ids[1]]], "lista em ordem de ID")
	t.eq([A.row(s, ids[1])["watched"], A.row(s, ids[2])["watched"]], [true, false], "marca na linha")
	t.eq([run.call("watch", ids[1]), run.call("unwatch", ids[0]), run.call("watch", P.people(s)["drivers"][0]["personId"]), run.call("watch", "person:0")],
			[["INVALID_STATE", "already_watched"], ["INVALID_STATE", "not_watched"], ["INVALID_STATE", "not_youth"], ["INVALID_STATE", "not_youth"]], "recusas")
	t.eq(A.section(A.open(A.snapshot(s)))["watchlist"], [ids[4], ids[1]], "guardada e restaurada")
	t.eq(L.entries(s, "academy_fee"), [], "sem efeito econômico")
	t.ok(A.run(s, "unwatch", {"personId": ids[4]}), "deixa de observar")
	t.eq(A.section(s)["watchlist"], [ids[1]], "e sai")


## Só há 12 jovens na 0.2.0: o teto de 24 se testa na regra pura.
func test_watchlist_limit(t) -> void:
	var section := Section.empty(D.at(1, 1))
	for i in 24:
		section = TeamAcademy.watch(section, P.academy_slice(), {"personId": "person:%d" % (i + 1)}).value["section"]
	t.eq(L.why(TeamAcademy.watch(section, P.academy_slice(), {"personId": "person:99"})), ["INVALID_STATE", "watchlist_full"], "a 25ª")
	t.eq(section["watchlist"].size(), 24, "no máximo do catálogo")


## O limite do save é do código e cobre o do catálogo; se este baixar, o comando
## passa a recusar e o save antigo continua abrindo (rev. 1.3, D2).
func test_smaller_catalog(t) -> void:
	var slice := P.academy_slice()
	t.is_true(Section.SAVE_MAX_WATCHED >= slice["watchlistMax"] and Section.SAVE_MAX_FILTER_MINIMUMS >= slice["filterMax"], "o save aceita tudo o que os comandos aceitam")
	var s := A.career()
	var ids := A.youth_ids(s)
	for i in 3:
		A.run(s, "watch", {"personId": ids[i]})
	_filter(s, [[A.ids([0])[0], 1], [A.ids([1])[0], 2]])
	var smaller := P.registry([], true, P.Production.random_source, slice.merged({"watchlistMax": 2, "filterMax": 1}, true))
	var opened := M.restore(A.snapshot(s), smaller)
	t.ok(opened, "abre")
	if opened.is_ok:
		t.eq(A.section(opened.value), A.section(s), "com tudo o que tinha")
		t.eq(L.why(A.run(opened.value, "watch", {"personId": ids[5]})), ["INVALID_STATE", "watchlist_full"], "mas não observa mais ninguém")
		t.eq(_filter(opened.value, [[A.ids([0])[0], 1], [A.ids([1])[0], 2]]), ["INVALID_STATE", "filter_too_many"], "nem grava dois mínimos")


## Nem valor interno, nem média, nem progresso (A06, M8).
func test_nothing_internal(t) -> void:
	var s := A.career()
	var id: String = A.birthdays(s)[0][0]
	A.fund(s, id)
	C.go_to(s, A.day(A.birthdays(s)[0][1]))
	for y: Dictionary in A.ask(s, "list").value:
		t.eq(y.keys(), ["personId", "name", "countryId", "age", "attributes", "band", "titularMonthlyCents", "reserveMonthlyCents", "watched", "funding"], "colunas")
		t.eq([y["attributes"].size(), y["attributes"][0].keys()], [16, ["attributeId", "value", "potential", "gain"]], "estimativas, com a variação na temporada (DEV-028C)")
		t.eq(y["band"] != null, y["age"] >= 18, "faixa só a partir dos 18")
	var line: Dictionary = A.row(s, id)
	var asking: Dictionary = P.people_slice()["drivers"]["asking"][line["band"]]
	t.eq([line["age"], line["titularMonthlyCents"], line["reserveMonthlyCents"]], [18, asking["titular"], asking["reserve"]], "salário pedido, 40% na reserva")
	t.eq(line["funding"].keys(), ["since", "priorities", "paidFeesCents", "monthPaid", "overdueCents", "pendingCents"], "financiamento")
	var before := A.youth(s, id)
	var said := ""
	while D.now(s)["month"] < 11:
		said += str(D.step(s, D.at(11, 1, 1)).value)
	t.is_true(A.youth(s, id) != before and said.contains("economy.due_processed"), "controle: treinou, e há eventos nas respostas")
	t.is_true(not said.contains("training_requested") and not said.contains("people_generated"), "os eventos internos não saem da carreira")


func test_capacity(t) -> void:
	var s := A.career(1)
	A.fund(s, A.youth_ids(s)[0])
	t.eq(A.ask(s, "capacity").value, {"level": 1, "capacity": 1, "occupied": 1, "free": 0, "maxCapacity": 4, "isMaximum": false}, "nível 1: uma vaga")
	t.eq(A.ask(P.career(), "capacity").value, {"level": 0, "capacity": 0, "occupied": 0, "free": 0, "maxCapacity": 4, "isMaximum": false}, "sem centro")
	t.eq(range(1, 11).map(func(level: int) -> int: return Section.vacancies([{"facilityId": L.TRAINING, "level": level}], P.academy_slice())), [1, 2, 3, 4, 4, 4, 4, 4, 4, 4], "vagas por nível (LAC-18)")
	t.eq(A.ask(A.career(4), "capacity").value["isMaximum"], true, "no máximo")


func test_texts(t) -> void:
	for table: Dictionary in LocalizationSetup.tables().values():
		for reason: String in ["not_youth", "out_of_age", "already_funded", "no_vacancy", "cash_unavailable", "not_funded", "too_many_priorities", "priority_unknown", "priority_repeated",
				"capacity_occupied", "underage", "filter_too_many", "filter_attribute_unknown", "filter_attribute_repeated", "filter_value_out_of_range", "already_watched", "not_watched",
				"watchlist_full"]:
			t.is_true(table["REASONS"].has(reason), reason)
