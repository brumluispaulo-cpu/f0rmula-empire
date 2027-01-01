extends RefCounted
## DEV-028C T01 a T03 — `academy:filter`, mensalidades vencidas e pendentes no
## financiamento e `gain` dos jovens (§4.8, A03, A05, A08). Alvos de M1, M10 e M15.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const Queries := preload("res://modules/academy/academy_queries.gd")
const A := Y.A
const C := Y.C
const D := Y.D
const M := Y.M
const P := Y.P
const KEYS := ["minimums", "maxMinimums", "lowestEstimate", "highestEstimate", "maxPriorities", "watched", "maxWatched", "attributeIds"]
const INTERNAL := ["values", "potentials", "valueOffsets", "potentialOffsets", "progress", "gainsThisSeason", "reserved"]


func test_filter(t) -> void:
	var s := A.career()
	var slice := P.academy_slice()
	var got: Dictionary = A.ask(s, "filter").value
	t.eq(got.keys(), KEYS, "campos")
	t.eq([got["minimums"], got["maxMinimums"], got["lowestEstimate"], got["highestEstimate"], got["maxPriorities"], got["watched"], got["maxWatched"]],
			[[], slice["filterMax"], slice["minEstimate"], slice["maxEstimate"], slice["maxPriorities"], 0, slice["watchlistMax"]], "vazio, com os limites do catálogo")
	t.eq(got["attributeIds"], P.people_slice()["drivers"]["attributeIds"], "os 16, na ordem do catálogo")
	for minimums: Array in [[[0, 35]], [[5, 10], [2, 20], [9, 0]]]:
		Y.set_filter(s, minimums)
		var expected: Array = minimums.map(func(m: Array) -> Dictionary: return {"attributeId": A.ids([m[0]])[0], "minEstimate": m[1]})
		t.eq(A.ask(s, "filter").value["minimums"], expected, "%d, na ordem em que foi salvo" % minimums.size())
		t.eq(A.ask(A.open(A.snapshot(s)), "filter").value["minimums"], expected, "e igual depois de reabrir")
	A.run(s, "watch", {"personId": A.youth_ids(s)[3]})
	t.eq(A.ask(s, "filter").value["watched"], 1, "observados")


func test_filter_is_a_copy(t) -> void:
	var s := A.career()
	Y.set_filter(s, [[0, 35], [1, 20]])
	var before := A.snapshot(s)
	var got: Dictionary = A.ask(s, "filter").value
	got["minimums"][0]["minEstimate"] = 99
	got["minimums"].clear()
	got["attributeIds"].clear()
	t.eq([A.snapshot(s), A.ask(s, "filter").value["attributeIds"].size()], [before, 16], "mexer na resposta não muda o save nem o catálogo")
	# A sessão já copia o que entrega; a consulta também não pode devolver a própria seção.
	var section: Dictionary = A.section(s)
	var raw: Dictionary = Queries.filter({"career": {"team": {}}, "section": section}, Y.Lab.Query.create("academy:filter").value, P.academy_slice()).value
	raw["minimums"][0]["minEstimate"] = 99
	raw["attributeIds"].clear()
	t.eq([section["filter"]["minimums"][0]["minEstimate"], P.academy_slice()["attributeIds"].size()], [35, 16], "nem por dentro")


func test_filter_refusals_and_catalog(t) -> void:
	var s := A.career()
	t.eq(Y.L.why(A.ask(s, "filter", {"x": 1})), ["INVALID_ARGUMENT", "unexpected_params"], "parâmetro")
	t.eq(Y.L.why(A.ask(M.session(P.registry()), "filter")), ["INVALID_STATE", "career_not_created"], "sem equipe")
	Y.set_filter(s, [[0, 1], [1, 2], [2, 3]])
	for i in 3:
		A.run(s, "watch", {"personId": A.youth_ids(s)[i]})
	var smaller := P.registry([], true, P.Production.random_source, P.academy_slice().merged({"filterMax": 1, "watchlistMax": 2, "maxPriorities": 2}, true))
	var got: Dictionary = A.ask(M.restore(A.snapshot(s), smaller).value, "filter").value
	t.eq([got["minimums"].size(), got["maxMinimums"], got["watched"], got["maxWatched"], got["maxPriorities"]], [3, 1, 3, 2, 2], "o gravado inteiro, com os limites novos")


func _check_money(t, s: RefCounted, id: String, label: String) -> Array:
	var f: Dictionary = A.row(s, id)["funding"]
	t.eq([f["overdueCents"], f["pendingCents"]], [Y.owed(s, id, "overdue"), Y.owed(s, id, "pending")], "%s: iguais a economy:obligations" % label)
	return [f["overdueCents"], f["pendingCents"], f["monthPaid"]]


func test_overdue_and_pending(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id)
	A.fund(s, A.youth_ids(s)[1])
	t.eq(_check_money(t, s, id, "em dia"), [0, 11 * A.FEE, true], "só deste jovem")
	Y.miss_fee(s, 3)
	t.eq(_check_money(t, s, id, "uma vencida"), [A.FEE, 9 * A.FEE, false], "a vencida não soma às pendentes")
	C.go_to(s, D.at(4, 1, 5))
	t.eq(_check_money(t, s, id, "duas vencidas"), [2 * A.FEE, 8 * A.FEE, false], "várias")
	Y.money(s)
	C.go_to(s, D.at(4, 2, 5))
	t.eq(_check_money(t, s, id, "quitadas"), [0, 8 * A.FEE, true], "quitadas")
	C.go_to(s, D.at(12, 2))
	t.eq(_check_money(t, s, id, "dezembro"), [0, 0, true], "nada mais a vencer")


## Encerrado com vencida e financiado de novo: a dívida antiga não é do financiamento novo.
func test_fund_again(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id)
	Y.miss_fee(s, 3)
	A.run(s, "end_funding", {"personId": id})
	t.eq(A.row(s, id)["funding"], null, "encerrado")
	Y.money(s)
	C.go_to(s, D.at(3, 2, 5))
	t.ok(A.fund(s, id), "de novo")
	t.eq(_check_money(t, s, id, "refinanciado"), [0, 9 * A.FEE, true], "conta do zero")


## Vencida antiga com o mês corrente pago, e a regra pura nos outros casos.
func test_old_debt_with_the_month_paid(t) -> void:
	var Fees := preload("res://core/domain/academy/academy_fees.gd")
	var due := func(key: String, status: String, cents: int, who: String = "academy") -> Dictionary:
		return {"requester": who, "key": key, "status": status, "amountCents": cents}
	t.eq(Fees.open_cents("a", []).value, {"overdueCents": 0, "pendingCents": 0}, "nada")
	t.eq(Fees.open_cents("a", [due.call("a", "overdue", 5), due.call("a", "pending", 7), due.call("a", "pending", 11), due.call("b", "overdue", 100),
			due.call("a", "overdue", 1000, "people")]).value, {"overdueCents": 5, "pendingCents": 18}, "só as deste financiamento")


## O ganho é a variação da estimativa vista mês a mês, e não os pontos internos.
func test_gain(t) -> void:
	var s := A.career()
	var id: String = A.birthdays(s)[0][0]
	var first := _values(s, id)
	t.ok(A.fund(s, id), "financia")
	for month in range(2, 13):
		C.go_to(s, D.at(month, 1, 1))
		t.eq(_gains(A.row(s, id)), range(16).map(func(i: int) -> int: return _values(s, id)[i] - first[i]), "mês %d" % month)
	var seen := _gains(A.row(s, id))
	t.is_true(seen.max() > 0, "controle: houve ganho")
	t.is_true(A.ask(s, "list").value.filter(func(y: Dictionary) -> bool: return y["personId"] != id).all(
			func(y: Dictionary) -> bool: return _gains(y).max() == 0), "quem não treina, zero")
	t.ok(P.offer_driver(s, id, "titular", A.row(s, id)["titularMonthlyCents"]), "propõe")
	C.go_to(s, D.at(12, 2, 1))
	t.eq(_gains(P.ask(s, "people:drivers").value[0]), seen, "conservado ao assinar")


## Perto de 0, o ganho interno é maior que o que a estimativa mostra: sai o que se vê.
func test_gain_is_of_the_estimate(t) -> void:
	var save := A.snapshot(A.career())
	var y: Dictionary = save["payload"]["modules"]["people"]["data"]["youths"][0]
	y["values"][0] = 4
	y["valueOffsets"][0] = -3
	y["gainsThisSeason"][0] = 4
	var opened := M.restore(save, A.registry())
	t.ok(opened, "o save abre")
	var shown: Dictionary = A.row(opened.value, y["personId"])["attributes"][0]
	t.eq([shown["value"], shown["gain"]], [1, 1], "subiu 1 à vista, e não 4")


func test_nothing_internal(t) -> void:
	var s := A.career()
	A.fund(s, A.youth_ids(s)[0])
	C.go_to(s, D.at(4, 1, 1))
	for type in ["people:youths", "academy:list", "academy:filter", "academy:capacity"]:
		var keys := _keys(P.ask(s, type).value)
		t.eq(INTERNAL.filter(func(k: String) -> bool: return keys.has(k)), [], "%s: nada interno" % type)
	t.eq(P.ask(s, "people:youths").value[0]["attributes"][0].keys(), ["attributeId", "value", "potential", "gain"], "atributo")


static func _values(s: RefCounted, id: String) -> Array:
	return A.row(s, id)["attributes"].map(func(a: Dictionary) -> int: return a["value"])


static func _gains(row: Dictionary) -> Array:
	return row["attributes"].map(func(a: Dictionary) -> int: return a["gain"])


static func _keys(value: Variant) -> Dictionary:
	var out := {}
	if value is Dictionary:
		for k: Variant in value:
			out[k] = true
			out.merge(_keys(value[k]))
	elif value is Array:
		for v: Variant in value:
			out.merge(_keys(v))
	return out
