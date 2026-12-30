extends RefCounted
## DEV-015 T05 — aceite e recusa, espaço ocupado, marca repetida, oferta vencida,
## atomicidade com o `economy`, consultas e bloqueios da 0.2.0 (A02, A03, A06, A12).

const Result := preload("res://core/contracts/result.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


static func _cash(s: RefCounted) -> int:
	return F.state(s)["finance"]["cashCents"]


static func _why(r: Result) -> Array:
	return [r.code, r.context.get("reason")]


func test_accept(t) -> void:
	var s := C.career()
	var chosen := C.offer(s, C.SLOTS[0])
	var before := [_cash(s), F.state(s)["nextEntitySequence"]]
	var r := C.accept(s, chosen["id"])
	t.ok(r, "aceita")
	var contract: Dictionary = C.section(s)["contracts"][0]
	var id := "sponsor_contract:%d" % before[1]
	t.eq(contract.merged({"schedule": contract["schedule"].size()}, true), {"id": id, "slotId": C.SLOTS[0], "sponsorId": chosen["sponsorId"],
			"startSeason": 1, "durationSeasons": chosen["durationSeasons"], "annualValueCents": 240000000, "season1ValueCents": 240000000,
			"signedAt": D.at(1, 1), "schedule": 11, "finalShareCents": 36000000, "finalShareStatus": "dormant"}, "contrato")
	t.eq(_cash(s) - before[0], 116000000, "assinatura e parcela de janeiro, sem a parte final")
	var entry: Dictionary = F.state(s)["finance"]["ledger"][-1]
	t.eq([entry["kind"], entry["referenceId"], entry["amountCents"]], ["sponsor_income", id, 116000000], "lançamento com o contrato")
	t.eq(C.events(r), [["commercial.income_requested", {"kind": "sponsor_income", "amountCents": 116000000, "referenceId": id, "key": "signature"}],
			["commercial.sponsor_signed", {"contractId": id, "slotId": C.SLOTS[0], "sponsorId": chosen["sponsorId"],
			"season1ValueCents": 240000000}]], "eventos")
	t.is_true(C.section(s)["offers"].all(func(o: Dictionary) -> bool: return o["slotId"] != C.SLOTS[0]), "as duas ofertas do espaço saem")
	t.eq(C.section(s)["offers"].size(), 12, "as dos outros espaços ficam")
	t.eq(_why(C.accept(s, chosen["id"])), [Result.NOT_FOUND, "unknown_offer"], "não aceita de novo")


func test_decline_and_expiry_leave_money_alone(t) -> void:
	var s := C.career()
	var before := [_cash(s), F.state(s)["finance"]["ledger"].size(), C.section(s)["contracts"]]
	var chosen := C.offer(s, C.SLOTS[3])
	var r := C.decline(s, chosen["id"])
	t.eq([r.is_ok, r.value["events"].size(), C.section(s)["offers"].size()], [true, 0, 13], "recusada")
	t.eq(_why(C.decline(s, chosen["id"])), [Result.NOT_FOUND, "unknown_offer"], "já não existe")
	t.eq([_cash(s), F.state(s)["finance"]["ledger"].size(), C.section(s)["contracts"]], before, "caixa e contratos iguais")
	var late := C.offer(s, C.SLOTS[4])
	C.go_to(s, D.at(2, 1))
	t.eq(_why(C.accept(s, late["id"])), [Result.NOT_FOUND, "unknown_offer"], "vencida em janeiro")
	t.eq([C.section(s)["contracts"], C.ledger(s, "sponsor_income")], [[], []], "sem efeito")


## Em 1º de fevereiro, entre a fase das receitas e a que renova as ofertas, as de
## janeiro ainda estão na seção, mas já não valem.
func test_expired_offers_between_phases(t) -> void:
	var s := C.career()
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	C.go_to(s, D.at(1, 31, 23))
	var offered := func() -> int: return C.ask(s, "offers").value["slots"].reduce(
			func(sum: int, slot: Dictionary) -> int: return sum + slot["offers"].size(), 0)
	t.eq(offered.call(), C.section(s)["offers"].size(), "última hora do mês: ainda valem")
	D.step(s, D.at(2, 1))
	var stale: Array = C.section(s)["offers"]
	t.eq([D.position(s)["phase"], stale.is_empty(), offered.call()], ["income", false, 0], "consulta não mostra vencida")
	t.eq(_why(C.accept(s, stale[0]["id"])), [Result.INVALID_STATE, "offer_expired"], "aceite recusado")


## As recusas que a geração normal evita: só aparecem com uma seção montada à mão.
func test_refusals_of_the_pure_rule(t) -> void:
	var slice := C.slice()
	var now := D.at(1, 10, 7)
	var opened: Dictionary = TeamCommercial.open(C.team(), slice, D.at(1, 1), C.draws()).value["section"]
	var section: Dictionary = TeamCommercial.accept(C.team({"section": opened, "nextEntityId": 50}), slice, now, opened["offers"][0]["id"]).value["section"]
	var signed: Dictionary = section["contracts"][0]
	var with := func(change: Dictionary) -> Result:
		var data := section.duplicate(true)
		data["offers"][0].merge(change, true)
		return TeamCommercial.accept(C.team({"section": data, "nextEntityId": 60}), slice, now, data["offers"][0]["id"])
	t.ok(with.call({}), "controle")
	t.eq(_why(with.call({"slotId": signed["slotId"]})), [Result.INVALID_STATE, "slot_occupied"], "espaço ocupado")
	t.eq(_why(with.call({"sponsorId": signed["sponsorId"]})), [Result.INVALID_STATE, "sponsor_already_contracted"], "marca repetida")
	t.eq(_why(with.call({"expiresAt": D.at(1, 10, 6)})), [Result.INVALID_STATE, "offer_expired"], "vencida há uma hora")
	t.ok(with.call({"expiresAt": now}), "na última hora ainda vale")
	# A mesma marca em outro espaço: o aceite de uma retira a outra.
	var twin := opened.duplicate(true)
	twin["offers"][5]["sponsorId"] = twin["offers"][0]["sponsorId"]
	var left: Array = TeamCommercial.accept(C.team({"section": twin}), slice, now, twin["offers"][0]["id"]).value["section"]["offers"]
	t.eq(left.map(func(o: Dictionary) -> String: return o["id"]), [2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13].map(
			func(i: int) -> String: return twin["offers"][i]["id"]), "saem as do espaço e as da marca")


func test_malformed_commands(t) -> void:
	var draft := M.session(C.registry())
	t.eq(_why(C.accept(draft, "sponsor_offer:7")), [Result.INVALID_STATE, "career_not_created"], "antes da equipe")
	var s := C.career()
	var before := M.fingerprint(s)
	for type: String in ["commercial:accept_offer", "commercial:decline_offer"]:
		for payload: Dictionary in [{}, {"offerId": 7}, {"offerId": "sponsor_offer:7", "amountCents": 1}, {"id": "sponsor_offer:7"}]:
			t.eq(_why(s.execute(F.cmd(type, payload))), [Result.INVALID_ARGUMENT, "invalid_payload"], "%s %s" % [type, payload])
		t.eq(_why(s.execute(F.cmd(type, {"offerId": "sponsor_offer:999"}))), [Result.NOT_FOUND, "unknown_offer"], type)
	t.eq(M.fingerprint(s), before, "nada mudou")


## O `economy` recusa o recebimento: nem contrato, nem ofertas removidas.
func test_accept_is_atomic(t) -> void:
	var refusing := M.descriptor("economy", {"publishes": ["economy.insolvency_declared"], "subscribes": {"commercial.income_requested": func(_ctx: Dictionary, _e) -> Result:
		return Result.failure(Result.OVERFLOW, {"reason": "synthetic"})}})
	var s := D.career([CommercialModule.descriptor(C.slice()), refusing])
	var before := M.fingerprint(s)
	t.eq(_why(C.accept(s, C.offer(s, C.SLOTS[0])["id"])), [Result.OVERFLOW, "synthetic"], "recusado")
	t.eq(M.fingerprint(s), before, "tudo como antes")


func test_queries(t) -> void:
	var s := C.career()
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	var contract: Dictionary = C.section(s)["contracts"][0]
	var offers: Dictionary = C.ask(s, "offers").value
	t.eq([offers["catalogMissing"], offers["slots"].map(func(x: Dictionary) -> Array: return [x["slotId"], x["offers"].size()])],
			[false, C.SLOTS.map(func(id: String) -> Array: return [id, 0 if id == C.SLOTS[0] else 2])], "ofertas por espaço")
	t.eq(C.ask(s, "contracts").value, [contract.merged({"endSeason": contract["durationSeasons"], "remainingCents": C.total(contract["schedule"])})], "contratos")
	t.eq(C.ask(s, "reputation").value, {"tenths": 100, "points": 10.0, "multiplierBp": 8000, "activeEventIds": [C.INSOLVENCY],
			"band": {"id": "reputation_band:unknown", "namePtBr": "Desconhecida", "nameEn": "Little-known"}}, "reputação")
	var investor: Dictionary = F.state(s)["team"]["initialInvestor"]
	t.eq(C.ask(s, "investor").value, investor.merged({"settlement": "dormant"}), "investidor da criação, sem acerto (GP-06)")
	var scheduled: Array = C.ask(s, "scheduled_income", {"until": {"season": 1, "month": 3, "day": 1}}).value
	t.eq(scheduled, [{"at": D.at(1, 1), "kind": "broadcast_income", "referenceId": F.state(s)["team"]["id"], "amountCents": 200000000},
			{"at": D.at(2, 1), "kind": "sponsor_income", "referenceId": contract["id"], "amountCents": 8000000},
			{"at": D.at(3, 1), "kind": "sponsor_income", "referenceId": contract["id"], "amountCents": 8000000}], "agenda até 1/3, inclusive")
	t.eq(C.total(C.ask(s, "scheduled_income", {"until": {"season": 1, "month": 12, "day": 31}}).value), 200000000 + 88000000, "sem a parte final")
	t.eq(C.ask(s, "guaranteed_revenue", {"season": 1}).value, {"season": 1, "amountCents": 200000000 + 240000000 - 36000000}, "receita garantida")
	D.turn(s)
	t.eq([C.ask(s, "guaranteed_revenue", {"season": 1}).value["amountCents"], C.ask(s, "scheduled_income", {"until": {"season": 1, "month": 1, "day": 31}}).value],
			[404000000, []], "a garantida não cai com o recebimento; a agenda, sim")
	C.accept(s, C.offer(s, C.SLOTS[1])["id"])
	var refs: Array = C.ask(s, "scheduled_income", {"until": {"season": 1, "month": 2, "day": 1}}).value.map(func(i: Dictionary) -> String: return i["referenceId"])
	t.eq(refs, [contract["id"], C.section(s)["contracts"][1]["id"]], "um item por contrato, na ordem do número do ID")


func test_query_refusals(t) -> void:
	var s := C.career()
	for bad: Array in [["offers", {"x": 1}, "unexpected_params"], ["scheduled_income", {}, "unexpected_params"],
			["scheduled_income", {"until": {"season": 1, "month": 2, "day": 30}}, "invalid_date"],
			["guaranteed_revenue", {"season": 2}, "season_not_available"], ["guaranteed_revenue", {"season": 1.0}, "season_not_available"]]:
		t.eq(C.ask(s, bad[0], bad[1]).context.get("reason"), bad[2], "%s %s" % [bad[0], bad[1]])
	var draft := M.session(C.registry())
	for name: String in ["reputation", "offers", "contracts", "investor"]:
		t.eq(_why(C.ask(draft, name)), [Result.INVALID_STATE, "career_not_created"], "rascunho: " + name)
	t.eq(C.ask(draft, "next_due").value, null, "rascunho: nenhum vencimento")


## Nada libera acerto, troca de investidor, parte final ou reputação à mão (A12).
func test_no_way_around_the_locks(t) -> void:
	var d := CommercialModule.descriptor(C.slice())
	t.eq(d["commands"].keys(), ["commercial:accept_offer", "commercial:decline_offer"], "dois comandos")
	t.eq([CommercialModule.REPUTATION_SOURCES, d["subscribes"].keys()], [{"economy.insolvency_declared": C.INSOLVENCY},
			["career.team_created", "calendar.due", "economy.insolvency_declared"]], "só a insolvência mexe na reputação em produção (DEV-017)")
	t.eq(d["dependsOn"], [], "não depende do economy")
