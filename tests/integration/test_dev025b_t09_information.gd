extends RefCounted
## DEV-025B T09 — o que a rival não sabe não muda a decisão dela (A06), e o que é das
## rivais não sai da sessão (A16). Alvos das M7, M8, M28, M48 e M52.

const Result := preload("res://core/contracts/result.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

static var _eve: Dictionary = {}


## 31/3, 23h: a véspera de uma revisão com propostas a pilotos e funcionários.
static func eve() -> Dictionary:
	if _eve.is_empty():
		var s := R.career()
		C.go_to(s, D.at(3, 31, 23))
		_eve = s.capture_snapshot().value
	return _eve.duplicate(true)


## {teamId: [propostas e obras]} da revisão de 1/4.
static func _decisions(e: Dictionary) -> Dictionary:
	var log: Array = []
	var s: RefCounted = M.restore(e, V.spying(log)).value
	C.go_to(s, D.at(4, 1, 1))
	var out := {}
	for l: Array in log:
		if l[1] == "rivals.offers_requested":
			for o: Dictionary in l[2]["offers"]:
				out.get_or_add(o["teamId"], []).append(o)
	for team: Dictionary in R.section(s)["teams"]:
		for w: Dictionary in team["facilityState"]["works"]:
			out.get_or_add(team["teamId"], []).append([w["facilityId"], w["targetLevel"], w["costCents"]])
	return out


## Troca o dado oculto sem mudar a estimativa de quem está livre; de quem tem contrato,
## muda até a estimativa do potencial, que ninguém pode usar (M7, M52).
func test_hidden_values(t) -> void:
	var base := _decisions(eve())
	t.is_true(base.values().any(func(list: Array) -> bool: return list.any(func(x: Variant) -> bool: return typeof(x) == TYPE_DICTIONARY)), "controle: há propostas")
	var e := eve()
	var hired := {}
	for c: Dictionary in T.section(e, "people")["contracts"]:
		hired[c["personId"]] = true
	var changed := 0
	for d: Dictionary in T.section(e, "people")["drivers"]:
		for i in d["potentials"].size():
			if hired.has(d["personId"]):
				if d["potentials"][i] < 99:
					d["potentials"][i] += 1
					changed += 1
			elif d["potentials"][i] < 99 and d["potentialOffsets"][i] > -4:
				d["potentials"][i] += 1
				d["potentialOffsets"][i] -= 1
				changed += 1
	t.is_true(changed > 100, "controle: %d potenciais trocados" % changed)
	# O que a avaliação dos livres lê continua igual; senão, a igualdade abaixo seria sorte.
	var seen := [eve(), e].map(func(x: Dictionary) -> Array: return P.drivers(M.restore(x, R.registry()).value))
	t.eq(seen[1], seen[0], "a estimativa dos livres não mudou")
	t.eq(_decisions(e), base, "potencial exato, e o estimado de contratado")


## A proposta e o caixa do jogador (M8), e o caixa de outra rival.
func test_other_teams(t) -> void:
	var base := _decisions(eve())
	var wanted: Array = base.values().reduce(func(all: Array, list: Array) -> Array: return all + list, []).filter(
			func(x: Variant) -> bool: return typeof(x) == TYPE_DICTIONARY and x["role"] == "" and x["fromTeamId"] == null)
	var s: RefCounted = M.restore(eve(), R.registry()).value
	var free: Array = P.ask(s, "market:list").value
	var is_wanted := func(p: Dictionary) -> bool: return wanted.any(func(o: Dictionary) -> bool: return o["personId"] == p["personId"])
	free = free.filter(is_wanted) + free
	t.is_true(free.any(func(p: Dictionary) -> bool: return P.offer(s, p["personId"], p["askingMonthlyCents"] * 3, 5).is_ok), "o jogador propõe, de preferência a quem uma rival quer")
	t.eq(_decisions(s.capture_snapshot().value), base, "ninguém vê a proposta dele")
	var e := eve()
	T.post(e, "marketing", T.state(e)["team"]["id"], -T.state(e)["finance"]["cashCents"])
	t.eq(_decisions(e), base, "nem o caixa dele")
	e = eve()
	var poor: String = R.slice()["byId"].keys().filter(func(id: String) -> bool: return base.has(id))[-1]
	for team: Dictionary in T.section(e, "rivals")["teams"]:
		if team["teamId"] == poor:
			team["ledger"]["season"].append({"season": 1, "month": 3, "kind": "marketing", "amountCents": -team["cashCents"]})
			team["cashCents"] = 0
	var without := _decisions(e)
	t.is_true(without.get(poor, []) != base[poor], "controle: a que ficou sem caixa muda")
	var people := func(all: Dictionary) -> Dictionary:
		var out := all.duplicate()
		out.erase(poor)
		return out
	t.eq(people.call(without), people.call(base), "as que decidem antes dela não mudam")


## Nos dias 1 e 2 nada de rival sai nos eventos nem nas propostas que o jogador vê (M48).
func test_nothing_comes_out(t) -> void:
	var s: RefCounted = M.restore(eve(), R.registry()).value
	var seen: Array = []
	for _i in 30:
		seen.append_array(D.step(s, D.at(4, 1, 5)).value["events"])
	t.is_true(P.market(s)["offers"].size() > 5, "controle: propostas pendentes")
	t.eq([P.ask(s, "market:offers").value["pending"], P.ask(s, "market:list").value.any(func(p: Dictionary) -> bool: return p["offerPending"])], [[], false], "nenhuma à vista")
	for _i in 30:
		seen.append_array(D.step(s, D.at(4, 2, 5)).value["events"])
	t.is_false(JSON.stringify(seen).contains("rival_team:"), "eventos públicos")
	for q: Array in [["people:bidding", {"personIds": ["person:3"]}], ["people:contracted", {"at": D.at(4, 3)}]]:
		t.eq(P.ask(s, q[0], q[1]).context, {"reason": "unknown_query", "type": q[0]}, "%s responde como a que não existe" % q[0])


## Da rival, `market:targets` mostra o que `market:list` mostra dos livres, menos o
## potencial (A2).
func test_targets(t) -> void:
	var s := R.career()
	C.go_to(s, D.at(1, 1, 1))
	var rows: Array = P.ask(s, "market:targets", {"teamId": R.TEAM}).value
	t.eq(rows.size(), R.contracts(P.people(s))[R.TEAM].size(), "todos os contratados dela")
	var staff: Dictionary = rows.filter(func(x: Dictionary) -> bool: return x.has("functionId"))[0]
	var driver: Dictionary = rows.filter(func(x: Dictionary) -> bool: return not x.has("functionId"))[0]
	var keys := func(x: Dictionary) -> Array:
		var out := x.keys()
		out.sort()
		return out
	t.eq(keys.call(staff), keys.call(P.ask(s, "market:list").value[0]), "funcionário")
	var allowed: Array = P.drivers(s)[0].keys()
	t.eq(driver.keys().filter(func(k: String) -> bool: return not allowed.has(k)), ["role"], "piloto, mais o papel")
	t.is_false(JSON.stringify(rows).contains("otential") or JSON.stringify(rows).contains("rival_team:"), "sem potencial")
	t.eq(P.ask(s, "market:targets", {"teamId": F.state(s)["team"]["id"]}).context.get("reason"), "unknown_rival_team", "só das rivais")
	t.ok(P.offer(s, staff["personId"], staff["askingMonthlyCents"]), "propõe")
	t.eq(P.ask(s, "market:targets", {"teamId": R.TEAM}).value.filter(func(x: Dictionary) -> bool: return x["offerPending"]).size(), 1, "a proposta dele aparece")


## De livre, contratado, jovem e pessoa de rival: nome e função, nada mais.
func test_identify(t) -> void:
	var s := R.career()
	var people := P.people(s)
	var ids := [people["staff"][0]["personId"], people["drivers"][0]["personId"], people["youths"][0]["personId"], people["contracts"][0]["personId"], "person:999999"]
	var got: Array = P.ask(s, "people:identify", {"personIds": ids}).value
	t.eq(got.map(func(p: Dictionary) -> String: return p["personId"]), ids.slice(0, 4), "quem existe")
	t.is_true(got.all(func(p: Dictionary) -> bool: return p.keys() == ["personId", "name", "functionId"]), "três campos")
