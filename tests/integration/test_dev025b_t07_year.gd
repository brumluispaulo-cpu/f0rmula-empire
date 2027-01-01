extends RefCounted
## DEV-025B T07, T14 e T15 — um ano de produção com um jogador ativo, duas vezes, com o
## mesmo resumo: perdas por equipe, propostas, obras, paradas do turno, tetos de valores e
## os tempos da §4.14. Alvos das M3, M5, M17 e M29.

const Codec := preload("res://persistence/saves/plain_codec.gd")
const Works := preload("res://core/domain/rivals/rival_works.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const Q := preload("res://tests/fixtures/modules/quiet_year.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

const DAY_ONE_MS := 1500
const DAY_TWO_MS := 1000
## Folga para a máquina do CI, como nos outros testes de tempo.
const SLACK := 3


## Joga o ano. `reopen` salva e abre todo mês. Devolve {digest, offers, works, lost:
## {teamId: n}, stops: {motivo: n}, slowest: [dia 1, dia 2], values, persons}.
func _play(t, reopen: bool) -> Dictionary:
	var s := R.career()
	Q.open(s)
	C.accept(s, C.offer(s, "sponsor_slot:front_wing")["id"])
	var out := {"offers": 0, "works": 0, "lost": {}, "stops": {}, "slowest": [0, 0]}
	var me: String = F.state(s)["team"]["id"]
	for month in range(2, 13):
		while D.now(s)["month"] < month and (D.now(s)["day"] < 28 or D.now(s)["hour"] < 20):
			var stopped: String = D.turn(s, 24).value["stoppedBy"]
			out["stops"][stopped] = out["stops"].get(stopped, 0) + 1
		var t0 := Time.get_ticks_msec()
		C.go_to(s, D.at(month, 1))  # os últimos dias do mês não têm vencimento
		var t1 := Time.get_ticks_msec()
		var works: Array = R.section(s)["teams"].map(func(x: Dictionary) -> int: return x["facilityState"]["works"].filter(
				func(w: Dictionary) -> bool: return w["orderedAt"]["month"] == month).size())
		out["works"] += works.reduce(func(a: int, b: int) -> int: return a + b, 0)
		out["offers"] += P.market(s)["offers"].size()
		t.is_true(works.max() <= 1, "uma obra por mês (M3)")
		if reopen:
			s = M.restore(s.capture_snapshot().value, R.registry()).value
		_ask_a_rival(s, month)
		C.go_to(s, D.at(month, 1, 23))
		var t2 := Time.get_ticks_msec()
		C.go_to(s, D.at(month, 2))
		out["slowest"] = [maxi(out["slowest"][0], t1 - t0), maxi(out["slowest"][1], Time.get_ticks_msec() - t2)]
		for l: Dictionary in P.market(s)["losses"]:
			out["lost"][l["teamId"]] = out["lost"].get(l["teamId"], 0) + 1
	C.go_to(s, D.at(12, 31))
	var snapshot: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(snapshot, R.registry()), "31/12 abre: razão, folha, obras e multas de todas")
	out["levels"] = R.section(s)["teams"].all(func(x: Dictionary) -> bool: return x["facilities"].all(func(f: Dictionary) -> bool:
		return f["level"] <= Works.highest_level(R.slice(), x["categoryId"], f["facilityId"])))
	out.merge({"digest": Q.digest(snapshot), "me": me, "bytes": Codec.encode(snapshot).value.size(), "values": _values(snapshot)})
	return out


## Uma proposta do jogador por mês, a um funcionário da Bronze.
static func _ask_a_rival(s: RefCounted, month: int) -> void:
	var team: String = R.slice()["byId"].keys()[month]
	for target: Dictionary in P.ask(s, "market:targets", {"teamId": team}).value:
		if target.has("functionId") and P.offer(s, target["personId"], target["askingMonthlyCents"] * 5 / 4, 2).is_ok:
			return


static func _values(value: Variant) -> int:
	match typeof(value):
		TYPE_DICTIONARY:
			return 1 + value.values().reduce(func(sum: int, v: Variant) -> int: return sum + _values(v), 0)
		TYPE_ARRAY:
			return 1 + value.reduce(func(sum: int, v: Variant) -> int: return sum + _values(v), 0)
	return 1


func test_one_year_twice(t) -> void:
	var first := _play(t, false)
	var second := _play(t, true)
	t.eq(second["digest"], first["digest"], "o mesmo ano, também salvando e abrindo todo mês (A04)")
	var bronze: Array = R.slice()["byId"].keys().filter(func(id: String) -> bool: return R.slice()["byId"][id]["categoryId"] == R.BRONZE)
	var rivals_lost: Array = bronze.map(func(id: String) -> int: return first["lost"].get(id, 0))
	var mine: int = first["lost"].get(first["me"], 0)
	print("[dev025b] ano: %d propostas, %d obras, perdas %d (jogador %d, Bronze %s), paradas %s, dia 1 %d ms, dia 2 %d ms, save %d B, %d valores" % [first["offers"],
			first["works"], first["lost"].values().reduce(func(a: int, b: int) -> int: return a + b, 0), mine, rivals_lost, first["stops"],
			maxi(first["slowest"][0], second["slowest"][0]), maxi(first["slowest"][1], second["slowest"][1]), first["bytes"], first["values"]])
	t.is_true(first["offers"] > 100 and first["works"] > 40, "as rivais agem")
	t.is_true(first["lost"].values().max() <= 11, "no máximo uma perda por mês")
	t.is_true(first["levels"], "nenhum nível acima do limite (M5)")
	t.is_true(first["stops"].get("mandatory", 0) <= mine, "o turno só para pelas perdas do jogador (M29)")
	t.is_true(first["slowest"][0] <= DAY_ONE_MS * SLACK and first["slowest"][1] <= DAY_TWO_MS * SLACK, "virada do mês: %s ms" % [first["slowest"]])
