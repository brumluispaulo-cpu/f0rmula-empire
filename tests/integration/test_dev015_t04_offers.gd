extends RefCounted
## DEV-015 T04 — geração das ofertas na abertura e no dia 1, vencimento, falta de
## candidatos e de catálogo, e saves que nasceram sem a seção (B1, A11, A15).

const Result := preload("res://core/contracts/result.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


static func _field(items: Array, key: String) -> Array:
	return items.map(func(i: Dictionary) -> Variant: return i[key])


static func _unique(values: Array) -> int:
	var seen := {}
	for v: Variant in values:
		seen[v] = true
	return seen.size()


func test_opening_offers(t) -> void:
	var draft := M.session(C.registry())
	t.eq(C.section(draft), {"offers": [], "contracts": [], "nextBroadcastAt": null, "nextOffersAt": null}, "rascunho: seção vazia")
	F.set_draft(draft, F.ready_patch(F.options(draft), 1))
	var first: int = F.state(C.career(-1))["nextEntitySequence"]
	var confirmed := F.confirm(draft)
	t.ok(confirmed, "cria a equipe")
	var section := C.section(draft)
	var offers: Array = section["offers"]
	var twice: Array = []
	for slot in C.SLOTS:
		twice.append_array([slot, slot])
	t.eq(_field(offers, "slotId"), twice, "duas por espaço, na ordem do catálogo")
	t.eq(_field(offers, "id"), range(14).map(func(i: int) -> String: return "sponsor_offer:%d" % (first + i)), "IDs em sequência")
	t.eq(_unique(_field(offers, "sponsorId")), 14, "nenhuma marca repetida")
	t.eq(_field(offers, "annualValueCents"), [240000000, 240000000] + range(12).map(func(_i: int) -> int: return 48000000), "referência × 0,80")
	t.is_true(offers.all(func(o: Dictionary) -> bool: return o["createdAt"] == D.at(1, 1) and o["expiresAt"] == D.at(1, 31, 23) \
			and o["durationSeasons"] >= 1 and o["durationSeasons"] <= 5 and o["season1ValueCents"] == o["annualValueCents"]), "datas, duração e 12/12")
	t.eq([section["nextBroadcastAt"], section["nextOffersAt"]], [D.at(1, 1), D.at(2, 1)], "transmissão hoje, ofertas em 1/2")
	t.eq(C.events(confirmed),
			[["commercial.offers_generated", {"at": D.at(1, 1), "offerIds": _field(offers, "id")}]], "um único evento")


func test_monthly_offers(t) -> void:
	var s := C.career()
	t.ok(C.accept(s, C.offer(s, C.SLOTS[2])["id"]), "um contrato")
	var signed: String = C.section(s)["contracts"][0]["sponsorId"]
	C.go_to(s, D.at(1, 31, 23))
	t.eq(C.section(s)["offers"].size(), 12, "23h do último dia ainda vale")
	var next: int = F.state(s)["nextEntitySequence"]
	D.turn(s, 1)
	var offers: Array = C.section(s)["offers"]
	t.eq(_field(offers, "slotId"), C.SLOTS.filter(func(id: String) -> bool: return id != C.SLOTS[2]), "uma por espaço vago")
	t.eq(_field(offers, "id"), range(6).map(func(i: int) -> String: return "sponsor_offer:%d" % (next + i)), "as vencidas saíram")
	t.eq([offers[0]["createdAt"], offers[0]["expiresAt"], C.section(s)["nextOffersAt"]], [D.at(2, 1), D.at(2, 28, 23), D.at(3, 1)], "datas")
	t.eq([offers[0]["annualValueCents"], offers[0]["season1ValueCents"]], [240000000, 220000000], "11/12 em fevereiro")
	t.is_false(_field(offers, "sponsorId").has(signed), "a marca contratada não volta")
	C.go_to(s, D.at(12, 31, 23))
	var last := C.section(s)
	t.eq([last["nextOffersAt"], last["offers"].size(), last["offers"][0]["createdAt"], last["offers"][0]["expiresAt"]],
			[null, 6, D.at(12, 1), D.at(12, 31, 23)], "as de dezembro ficam; nada agendado depois")


func test_missing_candidates_and_catalog(t) -> void:
	var few := C.career(3)
	t.eq(_field(C.section(few)["offers"], "slotId"), [C.SLOTS[0], C.SLOTS[0], C.SLOTS[1]], "acabaram os candidatos")
	C.go_to(few, D.at(2, 1))
	t.eq(_field(C.section(few)["offers"], "slotId"), C.SLOTS.slice(0, 3), "as vencidas voltam a ser candidatas")
	for count: int in [0, -1]:
		var s := C.career(count)
		t.eq([C.section(s)["offers"], C.ask(s, "offers").value["catalogMissing"]], [[], count < 0], "%d patrocinadores" % count)
		t.eq(s.capture_snapshot().value["payload"]["rng"]["state"], F.SEED, "nenhum sorteio")
		t.eq(D.turn(s).value["stoppedBy"], "limit", "o turno segue")
		C.go_to(s, D.at(3, 2))
		t.eq([C.section(s)["offers"], C.ledger(s, "broadcast_income").size()], [[], 1], "nada quebra, transmissão paga")


## Save sem a seção: nada no passado, uma oferta por espaço no dia seguinte, a
## transmissão uma única vez.
func test_save_without_the_section(t) -> void:
	for at: Dictionary in [D.at(3, 4), D.at(1, 1, 5), D.at(1, 31, 5), D.at(12, 30, 23)]:
		var old := M.created(M.registry([CalendarModule.descriptor([] as Array[String])]))
		C.go_to(old, at)
		var restored := M.restore(old.capture_snapshot().value, C.registry())
		t.ok(restored, "abre em %s" % [at])
		var s: RefCounted = restored.value
		var tomorrow := D.SimInstant.add_hours(D.SimInstant.at_hour(at, 0), 24)
		t.eq([C.section(s)["nextBroadcastAt"], C.section(s)["nextOffersAt"], C.section(s)["offers"]], [tomorrow, tomorrow, []], "dia seguinte")
		t.eq(M.restore(s.capture_snapshot().value, C.registry()).value.capture_snapshot().value, s.capture_snapshot().value, "salva e reabre")
		t.ok(D.turn(s, 24), "turno")
		var offers: Array = C.section(s)["offers"]
		t.eq([_field(offers, "slotId"), offers[0]["createdAt"]], [C.SLOTS, tomorrow], "uma oferta por espaço")
		var paid := C.ledger(s, "broadcast_income")
		t.eq([paid.size(), paid[0]["month"], paid[0]["day"], paid[0]["amountCents"]], [1, tomorrow["month"], tomorrow["day"], 200000000], "transmissão")
		t.eq(C.section(s)["nextOffersAt"], null if tomorrow["month"] == 12 else D.at(tomorrow["month"] + 1, 1), "depois, dia 1 do mês seguinte")
		C.go_to(s, D.at(12, 31, 23))
		t.eq(C.ledger(s, "broadcast_income").size(), 1, "uma única vez")


func test_save_without_the_section_on_the_last_day(t) -> void:
	var old := M.created(M.registry([CalendarModule.descriptor([] as Array[String])]))
	C.go_to(old, D.at(12, 31, 3))
	var s: RefCounted = M.restore(old.capture_snapshot().value, C.registry()).value
	t.eq([C.section(s)["nextBroadcastAt"], C.section(s)["nextOffersAt"]], [null, null], "depois de 31/12 não há o que agendar")
	t.eq(D.turn(s).value["stoppedBy"], "season_end", "turno até a fronteira")


## Posição do dia 1 em `notice`, depois do dinheiro, sem parar o turno.
func test_due_positions(t) -> void:
	var s := C.career()
	var due := func() -> Variant: return C.ask(s, "next_due").value
	t.eq(due.call(), {"at": D.at(1, 1), "phase": "income", "items": [{"key": "broadcast", "mandatory": false}]}, "transmissão")
	D.turn(s, 1)
	t.eq(due.call(), {"at": D.at(2, 1), "phase": "notice", "items": [{"key": "offers", "mandatory": false}]}, "ofertas")
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	t.eq(due.call(), {"at": D.at(2, 1), "phase": "income", "items": [{"key": "installments", "mandatory": false}]}, "parcelas antes")
	C.go_to(s, D.at(1, 31))
	var turn := D.turn(s)
	t.eq([turn.value["stoppedBy"], D.trace(turn.value["steps"])], ["limit", ["income:commercial/installments", "notice:commercial/offers"]], "não para")
	t.eq(TeamCommercial.next_due(TeamCommercial.Section.empty()), null, "nada pendente")
