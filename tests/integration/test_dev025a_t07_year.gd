extends RefCounted
## DEV-025A T07 e T10 — uma temporada inteira com as 41 rivais: reproduzível, igual
## salvando e reabrindo em cada mês, sem parar o turno, sem atraso e sem mudar nada do
## jogador além dos números dos IDs. Alvos das M3, M5, M7, M11, M13, M21 e M22.

const Delinquency := preload("res://core/domain/economy/delinquency.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

const PLAYER_SECTIONS := ["commercial", "economy", "facilities", "market", "academy", "calendar"]


## O jogador assina três patrocínios e contrata em janeiro; depois só avança o tempo.
func _play_january(s: RefCounted) -> void:
	C.go_to(s, D.at(1, 1, 1))
	for slot in ["sponsor_slot:main", "sponsor_slot:front_wing", "sponsor_slot:rear_wing"]:
		C.accept(s, C.offer(s, slot)["id"])
	P.hire(s, P.MECHANIC, 2)
	P.hire_driver(s, P.TITULAR)


## Turnos de 72 h até 31/12. [[posição, motivo da parada]].
func _turns(s: RefCounted, months: Callable = Callable()) -> Array:
	var stops: Array = []
	while true:
		var month: int = F.state(s)["month"]
		var r := D.turn(s)
		if not r.is_ok:
			return stops + [[D.position(s), r.context.get("reason")]]
		stops.append([D.position(s), r.value["stoppedBy"]])
		if r.value["stoppedBy"] == "season_end":
			return stops
		if months.is_valid() and F.state(s)["month"] != month:
			s = months.call(s)
	return stops


## O que é do jogador, com cada ID trocado pela ordem em que aparece.
func _of_player(s: RefCounted) -> String:
	var e: Dictionary = s.capture_snapshot().value
	var rivals := {}
	var people: Dictionary = e["payload"]["modules"]["people"]["data"]
	for c: Dictionary in people["contracts"]:
		if c["teamId"].begins_with("rival_team:"):
			rivals[c["personId"]] = true
	var out := {}
	for part: String in people:
		out[part] = people[part].filter(func(i: Dictionary) -> bool: return not rivals.has(i.get("personId", i["id"] if i.has("id") else "")))
	for id: String in PLAYER_SECTIONS:
		out[id] = e["payload"]["modules"][id]["data"]
	var state: Dictionary = e["payload"]["state"]
	state.erase("nextEntitySequence")
	out["state"] = state
	var text := JSON.stringify(out)
	var names := {}
	var done := ""
	var at := 0
	for found: RegExMatch in RegEx.create_from_string("\"([a-z_]+):[0-9]+\"").search_all(text):
		done += text.substr(at, found.get_start() - at) + "\"%s:#%d\"" % [found.get_string(1), names.get_or_add(found.get_string(), names.size())]
		at = found.get_end()
	return done + text.substr(at)


## Com a revisão das rivais desligada: desde a DEV-025B elas disputam o mercado, e o ano
## com decisões é o do test_dev025b_t07.
func test_a_whole_season(t) -> void:
	var s: RefCounted = M.restore(R.created(), V.quiet(true)).value
	_play_january(s)
	var other := M.created(R.without_rivals())
	_play_january(other)
	t.eq(_of_player(s), _of_player(other), "janeiro: o jogador igual ao de uma carreira sem rivais (M3)")
	var stops := _turns(s)
	t.eq([stops[-1][1], stops], ["season_end", _turns(other)], "os mesmos turnos e paradas (M7)")
	t.eq(_of_player(s), _of_player(other), "31/12: mercado, ofertas, dinheiro e pessoas do jogador iguais")
	for team: Dictionary in R.section(s)["teams"]:
		var id: String = team["teamId"]
		t.eq([RivalLedger.total(team["ledger"]).value == team["cashCents"], team["cashCents"] > 0, team["economy"]["obligations"], team["economy"]["overdueSince"]],
				[true, true, [], null], "%s: caixa conferido, tudo pago" % id)
		var totals := R.totals(team["ledger"])
		t.is_true(range(1, 13).all(func(m: int) -> bool: return totals.has("1/%d/salary_capped" % m) and totals.has("1/%d/facility_maintenance" % m) \
				and totals.has("1/%d/sponsor_income" % m)), "%s: salário, manutenção e patrocínio em todos os dias 1" % id)
		t.eq([team["commercial"]["offers"], team["commercial"]["nextOffersAt"]], [[], null], "%s: sem agenda de oferta" % id)


## Salvar e reabrir em cada mês não muda nada, e outra execução dá o mesmo hash.
func test_reopened_every_month(t) -> void:
	var straight := R.career()
	_turns(straight)
	var months := {}
	var last := {}
	var reopen := func(s: RefCounted) -> RefCounted:
		var e: Dictionary = s.capture_snapshot().value
		months[e["payload"]["state"]["month"]] = true
		var again := M.restore(e, R.registry())
		if not again.is_ok:
			t.ok(again, "mês %d" % e["payload"]["state"]["month"])
			return s
		last["s"] = again.value
		return again.value
	_turns(R.career(), reopen)
	t.eq(months.size(), 11, "reaberta em fevereiro a dezembro")
	t.eq(hash(var_to_bytes(last["s"].capture_snapshot().value)), hash(var_to_bytes(straight.capture_snapshot().value)), "o mesmo estado em 31/12")


## O dia 1 salvo antes, entre e depois das fases.
func test_saved_around_the_first_day(t) -> void:
	var s := R.career()
	C.go_to(s, D.at(1, 31, 23))
	for i in 6:
		t.ok(M.restore(s.capture_snapshot().value, R.registry()), "abre em %s" % D.position(s))
		D.step(s, D.at(2, 1))
	t.eq(D.position(s)["instant"], D.at(2, 1), "passou por todas as fases de 1/2 à 0h")
	t.is_true(R.section(s)["teams"].all(func(x: Dictionary) -> bool: return Delinquency.oldest_due(x["economy"]["obligations"]).is_empty()), "em dia")

