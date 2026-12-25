extends RefCounted
## DEV-015 T05 — aceite e recusa: pagamento, remoção das outras ofertas, recusas
## e atomicidade com o `economy` (A02, A03, A06).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


func test_accept_pays_signature_and_first_installment(t) -> void:
	var s := C.career()
	var cash: int = E.balance(s)["cashCents"]
	var offer: Dictionary = C.offers_of(s, C.MAIN)[1]
	t.ok(C.accept(s, offer["id"]), "aceita")
	var contract: Dictionary = C.section(s)["contracts"][0]
	# 45% de 2,4 milhões + 1/12 de 40%.
	t.eq(E.balance(s)["cashCents"] - cash, 108000000 + 8000000, "assinatura e parcela de janeiro juntas")
	t.eq(C.entries(s, "sponsor_income"), [[contract["id"], 1, 116000000]], "um lançamento, com o contrato por referência")
	t.eq(contract["schedule"].map(func(p: Dictionary) -> Array: return [p["installment"], p["amountCents"], p["dueAt"]]),
			range(2, 13).map(func(m: int) -> Array: return [m - 1, 8000000, D.at(m, 1)]), "onze parcelas de fevereiro a dezembro")
	t.eq([contract["finalShareCents"], contract["finalShareStatus"], contract["startSeason"], contract["signedAt"]], [36000000, "dormant", 1, D.at(1, 1)], "final dormente")
	for key: String in ["slotId", "sponsorId", "durationSeasons", "annualValueCents", "season1ValueCents"]:
		t.eq(contract[key], offer[key], "%s igual ao da oferta" % key)
	t.eq(C.log_of(s).slice(1), [
			["income_requested", {"kind": "sponsor_income", "amountCents": 116000000, "referenceId": contract["id"], "key": contract["id"] + ":0"}],
			["sponsor_signed", {"contractId": contract["id"], "slotId": C.MAIN, "sponsorId": offer["sponsorId"], "season1ValueCents": 240000000}]], "eventos")
	t.eq([C.offers_of(s, C.MAIN), C.section(s)["offers"].size()], [[], 12], "saem as duas ofertas do espaço")


## As ofertas da marca em outros espaços também saem. O sorteio não repete marca:
## a repetição é sintética.
func test_offers_of_the_same_brand_removed(t) -> void:
	var slice := C.slice()
	var made: Dictionary = TeamCommercial.open(C.team(), slice, C.now(1), C.LastDraw.new()).value
	var section: Dictionary = made["section"].duplicate(true)
	section["offers"][2]["sponsorId"] = section["offers"][0]["sponsorId"]
	var team := C.team({"section": section, "nextEntityId": 15})
	var signed: Dictionary = TeamCommercial.accept(team, slice, C.now(1), section["offers"][0]["id"]).value
	t.eq(signed["section"]["offers"].size(), 11, "duas do espaço e a da marca no outro")
	t.eq(section["offers"].size(), 14, "a entrada não muda")


func test_refusals(t) -> void:
	var slice := C.slice()
	var opened: Dictionary = TeamCommercial.open(C.team(), slice, C.now(1), C.LastDraw.new()).value["section"]
	var first: Dictionary = opened["offers"][0]
	var signed: Dictionary = TeamCommercial.accept(C.team({"section": opened, "nextEntityId": 15}), slice, C.now(1), first["id"]).value["section"]
	var with_offer := func(offer: Dictionary) -> Dictionary:
		return C.team({"section": signed.merged({"offers": [offer]}, true), "nextEntityId": 16})
	var other_brand: Dictionary = first.merged({"sponsorId": "sponsor:t01"}, true)
	var other_slot: Dictionary = first.merged({"slotId": C.FRONT}, true)
	for c: Array in [["slot_occupied", other_brand, C.now(1)], ["sponsor_already_contracted", other_slot, C.now(1)], ["offer_expired", first, C.now(2)]]:
		var r := TeamCommercial.accept(with_offer.call(c[1]), slice, c[2], first["id"])
		t.eq([r.code, C.reason(r)], [Result.INVALID_STATE, c[0]], c[0])
	t.ok(TeamCommercial.accept(with_offer.call(first.merged({"slotId": C.FRONT, "sponsorId": "sponsor:t01"}, true)), slice, C.now(1, 31, 23), first["id"]), "controle")


func test_commands_refused(t) -> void:
	var s := C.career()
	var before: Dictionary = s.capture_snapshot().value
	for c: Array in [[{"offerId": "sponsor_offer:999"}, Result.INVALID_STATE, "offer_not_found"], [{}, Result.INVALID_ARGUMENT, "unexpected_field"],
			[{"offerId": 7}, Result.INVALID_ARGUMENT, "wrong_type"], [{"offerId": "x", "valor": 1}, Result.INVALID_ARGUMENT, "unexpected_field"]]:
		for type: String in ["commercial:accept_offer", "commercial:decline_offer"]:
			var r: Result = s.execute(F.cmd(type, c[0]))
			t.eq([r.code, C.reason(r)], [c[1], c[2]], "%s %s" % [type, c[0]])
	t.eq(s.capture_snapshot().value, before, "nada muda")
	var draft := M.session(C.registry())
	for r: Result in [C.accept(draft, "sponsor_offer:1"), C.decline(draft, "sponsor_offer:1"), C.ask(draft, "offers"), C.ask(draft, "reputation")]:
		t.eq(C.reason(r), "career_not_created", "rascunho")


func test_decline_only_removes_the_offer(t) -> void:
	var s := C.career()
	var before: Dictionary = s.capture_snapshot().value["payload"]
	var id: String = C.offers_of(s, C.FRONT)[0]["id"]
	t.ok(C.decline(s, id), "recusa")
	var after: Dictionary = s.capture_snapshot().value["payload"]
	t.eq(after["state"], before["state"], "caixa, razão e IDs iguais")
	t.eq(C.section(s)["offers"], before["modules"]["commercial"]["data"]["offers"].filter(func(o: Dictionary) -> bool: return o["id"] != id), "só ela sai")
	t.eq(C.reason(C.accept(s, id)), "offer_not_found", "recusada não volta")


## O caixa não cabe no int64: o `economy` recusa e o contrato não nasce.
func test_atomic_with_the_economy(t) -> void:
	var s := C.career(30, [E.client("staff")])
	t.ok(E.emit(s, [["income_requested", E.charge("sponsor_income", Int64.MAX - E.balance(s)["cashCents"] - 1, "cheio")]]), "caixa no limite")
	var before: Dictionary = s.capture_snapshot().value
	t.fails(C.accept(s, C.offers_of(s, C.MAIN)[0]["id"]), Result.OVERFLOW, "não cabe")
	t.eq(s.capture_snapshot().value, before, "seção, razão, IDs e sorteio intactos")


func test_queries(t) -> void:
	var s := C.career()
	C.accept(s, C.offers_of(s, C.MAIN)[0]["id"])
	var contract: Dictionary = C.section(s)["contracts"][0]
	t.eq(C.ask(s, "contracts").value, [contract], "contratos")
	var slots: Array = C.ask(s, "offers").value["slots"]
	t.eq([slots[0], slots[1]["offers"].size()], [{"slotId": C.MAIN, "occupied": true, "offers": []}, 2], "por espaço")
	var scheduled: Array = C.ask(s, "scheduled_income", {"until": {"season": 1, "month": 3, "day": 1}}).value["items"]
	t.eq(scheduled, [{"at": D.at(1, 1), "kind": "broadcast_income", "amountCents": 200000000, "referenceId": "team:1"},
			{"at": D.at(2, 1), "kind": "sponsor_income", "amountCents": 8000000, "referenceId": contract["id"]},
			{"at": D.at(3, 1), "kind": "sponsor_income", "amountCents": 8000000, "referenceId": contract["id"]}], "receita agendada até 1/3")
	var guaranteed := {"season": 1, "broadcastCents": 200000000, "sponsorsCents": 204000000, "totalCents": 404000000}
	t.ok_value(C.ask(s, "guaranteed_revenue", {"season": 1}), guaranteed, "garantida, sem a parte final")
	C.run_to(s, D.at(5, 2))
	t.ok_value(C.ask(s, "guaranteed_revenue", {"season": 1}), guaranteed, "a mesma depois de paga em parte")
	for c: Array in [["scheduled_income", {}, "unexpected_params"], ["scheduled_income", {"until": {"season": 1, "month": 5, "day": 1}}, "until_out_of_range"],
			["guaranteed_revenue", {"season": 2}, "season_out_of_range"], ["guaranteed_revenue", {"season": "1"}, "season_out_of_range"], ["offers", {"x": 1}, "unexpected_params"]]:
		t.eq(C.reason(C.ask(s, c[0], c[1])), c[2], "%s %s" % [c[0], c[1]])


## D6 e A12: o investidor da criação, com o acerto bloqueado.
func test_investor(t) -> void:
	var s := C.career()
	var got: Dictionary = C.ask(s, "investor").value
	t.eq(got, F.state(s)["team"]["initialInvestor"].merged({"settlement": "dormant", "settlementBlockedBy": ["GP-06"]}), "o da criação")
	for kind: String in ["investor_settlement", "race_prize"]:
		var rich := C.career(30, [E.client("staff")])
		t.fails(E.emit(rich, [["income_requested", E.charge(kind, 1, "x")]]), Result.NOT_IMPLEMENTED, "%s continua bloqueado" % kind)
