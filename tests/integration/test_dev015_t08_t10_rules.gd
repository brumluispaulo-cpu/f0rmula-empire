extends RefCounted
## DEV-015 T08, T09 e T10 — ordem fixa e repetição dos sorteios, evento de
## insolvência e a mesma regra para o jogador e para outra equipe (A08, A10, A14).

const Result := preload("res://core/contracts/result.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


## Patrocinador e depois duração, por oferta, na ordem dos espaços e dos IDs.
func test_t08_draw_order(t) -> void:
	var script := C.ScriptedDraws.new([4, 2, 0, 4, 1, 0])
	var made: Dictionary = TeamCommercial.open(C.team(), C.slice(16), D.at(1, 1), script).value
	var expected: Array = []
	for i in 14:
		expected.append_array([16 - i, 5])
	t.eq(script.bounds, expected, "next_int(n) e next_int(5), 14 vezes")
	var offers: Array = made["section"]["offers"]
	t.eq(offers.slice(0, 4).map(func(o: Dictionary) -> Array: return [o["slotId"], o["sponsorId"], o["durationSeasons"]]),
			[[C.SLOTS[0], "sponsor:s005", 3], [C.SLOTS[0], "sponsor:s001", 5], [C.SLOTS[1], "sponsor:s003", 1], [C.SLOTS[1], "sponsor:s002", 1]],
			"o índice é o da lista em ordem do texto, sem os já usados")
	script = C.ScriptedDraws.new([])
	TeamCommercial.open(C.team(), C.slice(2), D.at(1, 1), script)
	t.eq(script.bounds, [2, 5, 1, 5], "sem candidato, nenhum sorteio")


func test_t08_failed_draw_is_propagated(t) -> void:
	var closed := C.draws()
	closed.close()
	t.eq(TeamCommercial.open(C.team(), C.slice(), D.at(1, 1), closed).context.get("reason"), "draw_scope_closed", "falha da fonte")


static func _play(s: RefCounted, from: int, to: int) -> Array:
	var log: Array = []
	for i in range(from, to):
		var offers: Array = C.section(s)["offers"]
		var r: Result = D.turn(s, 60)
		if i % 3 == 0 and not offers.is_empty():
			r = C.accept(s, offers[i % offers.size()]["id"])
		elif i % 3 == 1 and not offers.is_empty():
			r = C.decline(s, offers[i % offers.size()]["id"])
		log.append([r.code, r.value if r.is_ok else r.context])
	return log


func test_t08_replay_with_save_in_the_middle(t) -> void:
	var reg := C.registry()
	var a := M.created(reg, 77)
	var log := _play(a, 0, 40)
	var b := M.created(reg, 77)
	var half := _play(b, 0, 20)
	var resumed: RefCounted = M.restore(Codec.decode(Codec.encode(b.capture_snapshot().value).value).value, reg).value
	t.eq(half + _play(resumed, 20, 40), log, "mesmas ofertas, valores e eventos")
	var bytes: PackedByteArray = Codec.encode(a.capture_snapshot().value).value
	t.is_true(Codec.encode(resumed.capture_snapshot().value).value == bytes, "mesmos bytes")
	t.is_true(C.section(a)["contracts"].size() >= 2, "com contratos: %d" % C.section(a)["contracts"].size())
	t.is_false(C.section(M.created(reg, 78))["offers"] == C.section(M.created(reg, 77))["offers"], "controle: outra semente")


func test_t09_insolvency_event(t) -> void:
	var s := C.career(40, [C.crisis()], {C.CRISIS: C.INSOLVENCY})
	var r: Result = s.execute(F.cmd("crisis:raise"))
	t.ok(r, "evento aplicado")
	t.eq(C.events(r), [["commercial.reputation_changed", {"eventId": C.INSOLVENCY, "fromTenths": 100, "toTenths": 0}]], "de 10,0 a 0,0")
	t.ok(s.execute(F.cmd("crisis:raise")), "de novo")
	t.eq(F.state(s)["reputation"], 0, "não fica negativa")
	C.go_to(s, D.at(2, 1))
	t.eq(C.offer(s, C.SLOTS[0])["annualValueCents"], 225000000, "as ofertas novas usam 0,75")
	t.ok(M.restore(s.capture_snapshot().value, C.registry(40, [C.crisis()], {C.CRISIS: C.INSOLVENCY})), "salva e reabre")


func test_t09_dormant_event_is_refused(t) -> void:
	var s := C.career(40, [C.crisis()], {C.CRISIS: "reputation_event:race_win"})
	var before := M.fingerprint(s)
	t.eq(s.execute(F.cmd("crisis:raise")).context.get("reason"), "reputation_event_dormant", "vitória é da 0.4.0")
	t.eq(M.fingerprint(s), before, "nada mudou")


## As regras puras sobre outra equipe dão o que a sessão deu ao jogador.
func test_t10_player_and_other_team(t) -> void:
	var slice := C.slice()
	var player := C.career()
	var first: int = F.state(C.career(-1))["nextEntitySequence"]
	var draws := C.draws()
	var box := [C.team({"teamId": "team:900", "nextEntityId": first})]
	var advance := func(done: Result) -> Dictionary:
		box[0] = box[0].merged({"section": done.value["section"], "nextEntityId": box[0]["nextEntityId"] + done.value["newIds"].size()}, true)
		return done.value
	advance.call(TeamCommercial.open(box[0], slice, D.at(1, 1), draws))
	t.eq(box[0]["section"], C.section(player), "mesma abertura")
	var chosen: String = C.offer(player, C.SLOTS[0])["id"]
	C.accept(player, chosen)
	var signed: Dictionary = advance.call(TeamCommercial.accept(box[0], slice, D.at(1, 1), chosen))
	t.eq([box[0]["section"], signed["incomes"][0]["amountCents"]], [C.section(player), F.state(player)["finance"]["ledger"][-1]["amountCents"]], "mesmo contrato")
	var paid: Dictionary = advance.call(TeamCommercial.collect(box[0], slice, D.at(1, 1)))
	t.eq(paid["incomes"], [{"kind": "broadcast_income", "amountCents": 200000000, "referenceId": "team:900", "key": "broadcast"}], "transmissão da própria equipe")
	C.go_to(player, D.at(2, 1))
	advance.call(TeamCommercial.collect(box[0], slice, D.at(2, 1)))
	advance.call(TeamCommercial.generate(box[0], slice, D.at(2, 1), draws, TeamCommercial.MONTHLY_OFFERS))
	t.eq([box[0]["section"], box[0]["nextEntityId"]], [C.section(player), F.state(player)["nextEntitySequence"]], "mesmas parcelas e ofertas de fevereiro")


## As regras não alteram a entrada: a seção confirmada é travada.
func test_t10_rules_do_not_touch_the_input(t) -> void:
	var slice := C.slice()
	var section: Dictionary = TeamCommercial.open(C.team(), slice, D.at(1, 1), C.draws()).value["section"]
	var copy := section.duplicate(true)
	var team := C.team({"section": section, "nextEntityId": 40})
	for done: Result in [TeamCommercial.accept(team, slice, D.at(1, 1), section["offers"][0]["id"]), TeamCommercial.decline(team, section["offers"][0]["id"]),
			TeamCommercial.collect(team, slice, D.at(1, 1)), TeamCommercial.generate(team, slice, D.at(2, 1), C.draws(), 1)]:
		t.ok(done, "regra")
	t.eq(section, copy, "entrada intacta")
