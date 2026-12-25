extends RefCounted
## DEV-015 T04 — ofertas: abertura, geração mensal, vencimento, falta de
## candidatos e de catálogo, e save sem a seção (A03, A04, A11, A15, B1).

const Result := preload("res://core/contracts/result.gd")
const Terms := preload("res://core/domain/commercial/commercial_terms.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const SLOTS := ["sponsor_slot:main", "sponsor_slot:front_wing", "sponsor_slot:rear_wing", "sponsor_slot:sidepods",
		"sponsor_slot:engine_cover", "sponsor_slot:uniforms", "sponsor_slot:helmets"]


func test_opening(t) -> void:
	var s := C.career()
	var section := C.section(s)
	var offers: Array = section["offers"]
	t.eq(offers.map(func(o: Dictionary) -> String: return o["slotId"]), _twice(SLOTS), "duas por espaço, na ordem do catálogo")
	t.eq(_distinct(offers, "sponsorId").size(), 14, "nenhuma marca repetida")
	for o: Dictionary in offers:
		var annual := 240000000 if o["slotId"] == C.MAIN else 48000000
		t.eq([o["annualValueCents"], o["season1ValueCents"], o["createdAt"], o["expiresAt"]], [annual, annual, D.at(1, 1), D.at(1, 31, 23)],
				"%s: referência × 0,80, 12/12, até o fim do mês" % o["id"])
		t.is_true(o["durationSeasons"] >= 1 and o["durationSeasons"] <= 5, "duração de 1 a 5")
	t.eq([section["contracts"], section["nextBroadcastAt"], section["nextOffersAt"]], [[], D.at(1, 1), D.at(2, 1)], "agenda da abertura")
	var ids := offers.map(func(o: Dictionary) -> String: return o["id"])
	t.eq(C.log_of(s), [["offers_generated", {"at": D.at(1, 1), "offerIds": ids}]], "um único evento")
	t.eq(int((ids[-1] as String).get_slice(":", 1)) + 1, F.state(s)["nextEntitySequence"], "IDs do alocador da carreira")


func test_monthly_until_december(t) -> void:
	var s := C.career()
	for month in range(2, 13):
		t.ok(C.run_to(s, D.at(month, 1)), "mês %d" % month)
		var offers: Array = C.section(s)["offers"]
		t.eq(offers.map(func(o: Dictionary) -> String: return o["slotId"]), SLOTS, "mês %d: uma por espaço, nenhuma do mês anterior" % month)
		var expected: int = Terms.season_value(240000000, month).value
		t.eq([offers[0]["createdAt"], offers[0]["season1ValueCents"]], [D.at(month, 1), expected], "mês %d: proporção" % month)
		t.eq(C.section(s)["nextOffersAt"], null if month == 12 else D.at(month + 1, 1), "mês %d: próxima" % month)
	t.ok(C.run_to(s, D.at(12, 31, 23)), "fim da temporada")
	t.eq([C.section(s)["offers"].size(), C.log_of(s, "offers_generated").size()], [7, 12], "as de dezembro ficam até a virada")


func test_occupied_slot_gets_no_offer(t) -> void:
	var s := C.career()
	t.ok(C.accept(s, C.offers_of(s, C.MAIN)[0]["id"]), "assina o principal")
	var brand: String = C.section(s)["contracts"][0]["sponsorId"]
	for month in range(2, 7):
		C.run_to(s, D.at(month, 1))
		var offers: Array = C.section(s)["offers"]
		t.eq(offers.map(func(o: Dictionary) -> String: return o["slotId"]), SLOTS.slice(1), "mês %d: só os vagos" % month)
		t.is_false(_distinct(offers, "sponsorId").has(brand), "mês %d: sem a marca contratada" % month)


## A geração não para o turno e a oferta vale até as 23h do último dia.
func test_expiry_boundary(t) -> void:
	var payroll := [["obligation_requested", E.commitment("folha", [E.due(1, D.at(2, 1))])]]
	var s := C.career(30, [E.client("staff")])
	E.emit(s, payroll)
	C.run_to(s, D.at(1, 31, 23))
	t.ok(C.accept(s, C.offers_of(s, C.FRONT)[0]["id"]), "31/1 às 23h ainda vale")
	var old: Dictionary = C.offers_of(s, C.MAIN)[0]
	D.step(s, D.at(2, 1))
	D.step(s, D.at(2, 1))
	t.eq(D.position(s), {"instant": D.at(2, 1), "phase": "payroll"}, "1/2 às 0h, antes da nova geração")
	t.eq(C.offers_of(s, C.MAIN).size(), 2, "as antigas ainda estão na seção")
	t.is_true(C.ask(s, "offers").value["slots"].all(func(slot: Dictionary) -> bool: return slot["offers"].is_empty()), "e a consulta não as mostra")
	var before: Dictionary = C.section(s)
	t.eq(C.reason(C.accept(s, old["id"])), "offer_expired", "vencida")
	t.eq([C.section(s), C.entries(s, "sponsor_income").size()], [before, 2], "nada muda: só a assinatura e a parcela já pagas")
	var turn := D.turn(s)
	t.eq([turn.value["stoppedBy"], C.offers_of(s, C.MAIN).size()], ["limit", 1], "segue sem parar o turno")


func test_few_candidates_and_no_draw(t) -> void:
	var draw := C.LastDraw.new()
	var made: Dictionary = TeamCommercial.open(C.team(), C.slice(3), C.now(1), draw).value
	t.eq(made["section"]["offers"].map(func(o: Dictionary) -> Array: return [o["slotId"], o["sponsorId"]]),
			[[SLOTS[0], "sponsor:t03"], [SLOTS[0], "sponsor:t02"], [SLOTS[1], "sponsor:t01"]], "acabaram os candidatos")
	t.eq(draw.bounds, [3, 5, 2, 5, 1, 5], "sem candidato não há sorteio")
	var s := C.career(0)
	t.eq([C.section(s)["offers"], C.ask(s, "offers").value["catalogMissing"]], [[], false], "catálogo sem ativos")
	t.eq(C.log_of(s, "offers_generated"), [["offers_generated", {"at": D.at(1, 1), "offerIds": []}]], "geração vazia também avisa")


func test_without_catalog(t) -> void:
	var s := C.career(-1)
	var asked: Dictionary = C.ask(s, "offers").value
	t.eq([asked["catalogMissing"], asked["slots"].size(), C.section(s)["offers"]], [true, 7, []], "sem ofertas")
	t.ok(C.run_to(s, D.at(3, 2)), "o tempo segue")
	t.eq([C.section(s)["offers"], C.entries(s, "broadcast_income").size()], [[], 1], "e a transmissão é paga")
	t.eq(F.state(s)["nextEntitySequence"], F.state(M.created(D.registry([])))["nextEntitySequence"], "nenhum ID consumido")


## Save de antes da DEV-015, em 4/3 às 0h e em 1/1 às 5h (B1): nada no passado,
## transmissão uma vez e uma oferta por espaço no dia seguinte.
func test_save_without_the_section(t) -> void:
	for c: Array in [[D.at(3, 4), D.at(3, 5), D.at(4, 1)], [D.at(1, 1, 5), D.at(1, 2), D.at(2, 1)], [D.at(12, 30, 7), D.at(12, 31), null]]:
		var label := str(c[0])
		var before := M.created(D.registry([]))
		D.move_to(before, c[0])
		var s: RefCounted = M.restore(before.capture_snapshot().value, C.registry()).value
		t.eq([C.section(s)["nextBroadcastAt"], C.section(s)["nextOffersAt"], C.section(s)["offers"]], [c[1], c[1], []], "%s: dia seguinte" % label)
		t.eq(C.ask(s, "next_due").value["at"], c[1], "%s: próximo vencimento" % label)
		t.ok(D.turn(s, mini(72, 24 * 2)) if c[2] != null else C.run_to(s, D.at(12, 31, 23)), "%s: turno funciona" % label)
		t.eq(C.section(s)["offers"].map(func(o: Dictionary) -> String: return o["slotId"]), SLOTS, "%s: uma por espaço" % label)
		t.eq([C.entries(s, "broadcast_income").size(), C.section(s)["nextBroadcastAt"], C.section(s)["nextOffersAt"]], [1, null, c[2]],
				"%s: transmissão uma vez e agenda seguinte" % label)
	var last := M.created(D.registry([]))
	D.move_to(last, D.at(12, 31, 3))
	var ended: RefCounted = M.restore(last.capture_snapshot().value, C.registry()).value
	t.eq([C.section(ended)["nextBroadcastAt"], C.section(ended)["nextOffersAt"], C.ask(ended, "next_due").value], [null, null, null], "31/12: nada a agendar")


func _twice(ids: Array) -> Array:
	var out := []
	for id: String in ids:
		out.append_array([id, id])
	return out


func _distinct(items: Array, field: String) -> Dictionary:
	var out := {}
	for i: Dictionary in items:
		out[i[field]] = true
	return out
