extends RefCounted
## DEV-015 T07 — migração v1, v2 e v3 -> atual (estado e prova), catálogo 2.0.0 ->
## atual, reputação adulterada, slots, app anterior e seção adulterada (A09, A13).

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const AcademySection := preload("res://core/domain/academy/academy_section.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const FacilitiesSection := preload("res://core/domain/facilities/facilities_section.gd")
const RivalsSection := preload("res://core/domain/rivals/rivals_section.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_snapshots.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


## Save da DEV-014: v3, catálogo 2.0.0, `economy` e `calendar`, sem `commercial`.
static func _from_dev014(snapshot: Dictionary) -> Dictionary:
	var out := Legacy.as_v3(snapshot)
	out["payload"]["modules"].erase("commercial")
	out["payload"]["modules"]["economy"]["sectionVersion"] = 1
	for key: String in ["loans", "nextMilestoneAt"]:  # DEV-017
		out["payload"]["modules"]["economy"]["data"].erase(key)
	for part: String in ["state", "creation"]:
		if out["payload"][part] != null:
			out["payload"][part]["catalogVersion"] = "2.0.0"
	return out


## Reputação e catálogo do estado mudam; a prova só na reputação; surge a seção.
func test_save_of_dev014_opens_converted(t) -> void:
	var before := D.registry([M.descriptor("commercial")] + _economy())
	var created := M.created(before)
	C.go_to(created, D.at(3, 4, 6))
	for s: RefCounted in [M.session(before), created]:
		var native: Dictionary = s.capture_snapshot().value
		var old := _from_dev014(native)
		var copy := old.duplicate(true)
		var lab := Lab.open(M.production())
		lab.plant(1, "a", 1, old)
		var files: Dictionary = lab._files()
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, "abre")
		var got: Dictionary = Composition.open(loaded.value["validated"]).value.capture_snapshot().value
		var expected := native.duplicate(true)
		var tomorrow: Variant = null if native["payload"]["creation"] == null else D.at(3, 5)
		expected["payload"]["modules"]["commercial"]["data"] = {"offers": [], "contracts": [], "nextBroadcastAt": tomorrow, "nextOffersAt": tomorrow}
		var facilities := FacilitiesSection.empty() if tomorrow == null else FacilitiesSection.for_existing(native["payload"]["state"]["facilities"], D.at(3, 4))
		expected["payload"]["modules"]["facilities"] = {"sectionVersion": 1, "data": facilities}  # DEV-018
		expected["payload"]["modules"]["people"] = {"sectionVersion": 5, "data": PeopleSection.empty()}  # DEV-019+020
		expected["payload"]["modules"]["market"] = {"sectionVersion": 4, "data": MarketSection.empty(F.CAREER_ID).merged({"generatesAt": tomorrow, "nextReplenishAt": null if tomorrow == null else D.at(4, 1)}, true)}
		expected["payload"]["modules"]["academy"] = {"sectionVersion": 1, "data": AcademySection.empty(D.at(1, 1)) if tomorrow == null else AcademySection.for_existing(D.at(3, 4))}
		var rivals := RivalsSection.empty(F.CAREER_ID).merged({"bornsAt": tomorrow}, true)
		expected["payload"]["modules"]["rivals"] = {"sectionVersion": 2, "data": rivals}  # DEV-025A
		if native["payload"]["creation"] != null:
			expected["payload"]["creation"]["catalogVersion"] = "2.0.0"
			t.eq([got["payload"]["state"]["reputation"], got["payload"]["creation"]["reputation"]], [100, 100], "estado e prova em décimos")
		t.is_true(ExactCompare.equals(got, expected), "o resto é idêntico, inclusive a origem na prova")
		t.is_true(ExactCompare.equals(old, copy) and lab._files() == files, "envelope e arquivos intactos")
		t.is_true(Coordinator.was_converted(old, got), "aviso de conversão")
		t.ok(lab.store.write_snapshot("slot:1", got), "salva na versão atual")
		var again: Dictionary = Composition.open(lab.store.load_slot("slot:1").value["validated"]).value.capture_snapshot().value
		t.eq([again["schemaVersion"], ExactCompare.equals(again, got), Coordinator.was_converted(got, again)], [6, true, false], "reabre igual, sem aviso")
		lab.close()


static func _economy() -> Array:
	return Production.descriptors(F.reader()).value.filter(func(d: Dictionary) -> bool: return d["moduleId"] == "economy").map(
			func(d: Dictionary) -> Dictionary: return M.descriptor("economy", {"sectionVersion": d["sectionVersion"], "allocatesIds": true,
					"sectionMigrations": d["sectionMigrations"], "validateSection": d["validateSection"], "initialSection": d["initialSection"]}))


## Conferida em pontos ANTES da conta: multiplicar esconderia ou estouraria.
func test_tampered_reputation_before_the_conversion(t) -> void:
	var created: Dictionary = F.created_session().capture_snapshot().value
	var draft: Dictionary = F.session().capture_snapshot().value
	var bad_values: Array = [-1, 101, 1000, 1844674407370955162, 10.0, "10", null, true]
	for old: Dictionary in [Legacy.as_v3(created), Legacy.as_v3(draft), Legacy.as_v2(created), Legacy.as_v2(draft), Legacy.as_v1(draft)]:
		t.ok(M.restore(old), "controle v%d" % old["schemaVersion"])
		for part: String in ["state", "creation"]:
			if old["payload"].get(part) == null:
				continue
			for value: Variant in bad_values:
				var bad := old.duplicate(true)
				bad["payload"][part]["reputation"] = value
				var r := M.restore(bad)
				# Na v2 a prova nasce da cópia do estado: o primeiro campo é sempre o do estado.
				t.eq([r.code, r.context.get("reason"), r.context.get("field")], [Result.INVALID_STATE, "reputation_out_of_range", part + ".reputation"],
						"v%d, %s = %s" % [old["schemaVersion"], part, value])
	for part: String in ["state", "creation"]:
		var v3 := Legacy.as_v3(created)
		v3["payload"][part]["reputation"] = 11
		t.is_false(M.restore(v3).is_ok, "11 dentro da faixa, só em %s: diverge da prova" % part)


func test_new_career_with_contracts_through_slots(t) -> void:
	var reg := C.registry()
	var s := M.created(reg)
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	C.go_to(s, D.at(2, 14, 9))
	C.accept(s, C.offer(s, C.SLOTS[5])["id"])
	var saved: Dictionary = s.capture_snapshot().value
	var lab := Lab.open(reg)
	t.ok(lab.store.write_snapshot("slot:1", saved), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], reg).value
	t.eq(again.capture_snapshot().value, saved, "reabre idêntico")
	for one: RefCounted in [s, again]:
		C.go_to(one, D.at(6, 3))
	t.is_true(Codec.encode(again.capture_snapshot().value).value == Codec.encode(s.capture_snapshot().value).value, "e segue igual, byte a byte")
	# O aplicativo da DEV-014 não conhece a seção.
	var older := Lab.open(D.registry(_economy().map(func(d: Dictionary) -> Dictionary: return d)))
	var got: Dictionary = older.probe(_without_commercial(saved), saved)
	t.eq([got["state"], got["reason"], got["files_same"]], ["incompatible", "snapshot_unknown_module_section", true], "app anterior recusa e preserva")
	lab.close()
	older.close()


static func _without_commercial(_saved: Dictionary) -> Dictionary:
	return M.created(D.registry(_economy())).capture_snapshot().value


## A seção adulterada é recusada pelo motivo próprio (A13).
func test_tampered_section(t) -> void:
	var reg := C.registry()
	var s := M.created(reg)
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	C.accept(s, C.offer(s, C.SLOTS[1])["id"])
	C.go_to(s, D.at(3, 10))
	var good: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(good, reg), "controle")
	var c := func(edit: Callable) -> Callable: return func(x: Dictionary) -> void: edit.call(x["contracts"][0])
	var o := func(edit: Callable) -> Callable: return func(x: Dictionary) -> void: edit.call(x["offers"][0])
	var cases := [
		["commercial_section_shape", func(x: Dictionary) -> void: x["extra"] = 1],
		["commercial_section_shape", func(x: Dictionary) -> void: x.erase("nextOffersAt")],
		["commercial_section_shape", func(x: Dictionary) -> void: x["offers"] = {}],
		["sponsor_offer_shape", o.call(func(x: Dictionary) -> void: x["durationSeasons"] = 2.0)],
		["sponsor_contract_shape", c.call(func(x: Dictionary) -> void: x.erase("signedAt"))],
		["sponsor_offer_id_invalid", func(x: Dictionary) -> void: x["offers"].reverse()],
		["sponsor_contract_id_invalid", func(x: Dictionary) -> void: x["contracts"].reverse()],
		["sponsor_offer_id_invalid", o.call(func(x: Dictionary) -> void: x["id"] = "sponsor_offer:999")],
		["sponsor_contract_id_invalid", c.call(func(x: Dictionary) -> void: x["id"] = "sponsor_offer:1")],
		["unknown_sponsor_slot", c.call(func(x: Dictionary) -> void: x["slotId"] = "sponsor_slot:roof")],
		["sponsor_id_invalid", c.call(func(x: Dictionary) -> void: x["sponsorId"] = "investor:selvarin")],
		["sponsor_duration_invalid", c.call(func(x: Dictionary) -> void: x["durationSeasons"] = 6)],
		["sponsor_duration_invalid", o.call(func(x: Dictionary) -> void: x["durationSeasons"] = 0)],
		["sponsor_amount_invalid", o.call(func(x: Dictionary) -> void: x["annualValueCents"] = 0)],
		["sponsor_slot_repeated", func(x: Dictionary) -> void: x["contracts"][1]["slotId"] = x["contracts"][0]["slotId"]],
		["sponsor_repeated", func(x: Dictionary) -> void: x["contracts"][1]["sponsorId"] = x["contracts"][0]["sponsorId"]],
		["sponsor_signature_invalid", c.call(func(x: Dictionary) -> void: x["signedAt"] = D.at(3, 11))],
		["sponsor_signature_invalid", c.call(func(x: Dictionary) -> void: x["startSeason"] = 2)],
		["sponsor_final_share_invalid", c.call(func(x: Dictionary) -> void: x["finalShareStatus"] = "active")],
		["sponsor_final_share_invalid", c.call(func(x: Dictionary) -> void: x["finalShareCents"] = -1)],
		["sponsor_schedule_not_reconciled", c.call(func(x: Dictionary) -> void: x["finalShareCents"] += 1)],
		["sponsor_schedule_not_reconciled", c.call(func(x: Dictionary) -> void: x["schedule"][0]["amountCents"] += 1)],
		["sponsor_schedule_not_reconciled", c.call(func(x: Dictionary) -> void: x["season1ValueCents"] -= 1)],
		["sponsor_schedule_not_reconciled", c.call(func(x: Dictionary) -> void: x["schedule"].remove_at(0))],
		["integer_out_of_range", c.call(func(x: Dictionary) -> void: x["schedule"][0]["amountCents"] = 9223372036854775807)],
		["sponsor_installment_invalid", c.call(func(x: Dictionary) -> void: x["schedule"].pop_back())],
		["sponsor_installment_invalid", c.call(func(x: Dictionary) -> void: x["schedule"].reverse())],
		["sponsor_installment_invalid", c.call(func(x: Dictionary) -> void: x["schedule"][0]["dueAt"] = D.at(4, 1, 5))],
		["sponsor_installment_invalid", c.call(func(x: Dictionary) -> void: x["schedule"].push_front({"installment": 2, "amountCents": 1, "dueAt": D.at(3, 1)}))],
		["sponsor_installment_invalid", c.call(func(x: Dictionary) -> void: x["schedule"][0]["amountCents"] = 0)],
		["offer_for_occupied_slot", o.call(func(x: Dictionary) -> void: x["slotId"] = C.SLOTS[0])],
		["offer_date_invalid", o.call(func(x: Dictionary) -> void: x["createdAt"] = D.at(3, 12))],
		["offer_expiry_invalid", o.call(func(x: Dictionary) -> void: x["expiresAt"] = D.at(3, 30, 23))],
		["offer_expiry_invalid", o.call(func(x: Dictionary) -> void: x["expiresAt"] = D.at(4, 30, 23))],
		["commercial_schedule_invalid", func(x: Dictionary) -> void: x["nextOffersAt"] = D.at(3, 9)],
		["commercial_schedule_invalid", func(x: Dictionary) -> void: x["nextOffersAt"] = D.at(4, 1, 1)],
		["commercial_schedule_invalid", func(x: Dictionary) -> void: x["nextBroadcastAt"] = "hoje"],
	]
	for i in cases.size():
		var bad := good.duplicate(true)
		cases[i][1].call(bad["payload"]["modules"]["commercial"]["data"])
		var r := M.restore(bad, reg)
		t.eq([r.code, r.context.get("reason")], [Result.INVALID_STATE, cases[i][0]], "%d: %s" % [i, cases[i][0]])
	for tenths: int in [-1, 1001]:
		var bad := good.duplicate(true)
		bad["payload"]["state"]["reputation"] = tenths
		t.fails(M.restore(bad, reg), Result.INVALID_STATE, "reputação %d" % tenths)


## A conferência é da temporada 1 do contrato: recebimento das seguintes não conta.
func test_income_of_later_seasons_is_not_reconciled(t) -> void:
	var s := C.career()
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	var career := F.state(s)
	var ledger: Array = career["finance"]["ledger"].duplicate()
	var last: Dictionary = C.ledger(s, "sponsor_income")[0]
	var check := func(season: int) -> Result:
		return Section.check(C.section(s), {"season": 1, "month": 1, "day": 1}, career["nextEntitySequence"],
				ledger + [last.merged({"season": season}, true)], C.SLOTS)
	t.ok(check.call(2), "temporada 2 não entra na conta")
	t.fails(check.call(1), Result.INVALID_STATE, "a mesma parcela em dobro na temporada 1")


## N1: a data de hoje vale para o agendado, qualquer que seja a hora do save.
func test_scheduled_today_is_valid(t) -> void:
	var reg := C.registry()
	var s := M.created(reg)
	var snap: Dictionary = s.capture_snapshot().value
	t.eq(snap["payload"]["modules"]["commercial"]["data"]["nextBroadcastAt"], D.at(1, 1), "transmissão de hoje")
	t.ok(M.restore(snap, reg), "carreira nova salva e reaberta")
	C.go_to(s, D.at(1, 31, 23))
	t.ok(M.restore(s.capture_snapshot().value, reg), "véspera do dia 1")


## Oferta de patrocinador que saiu do catálogo continua válida (C3).
func test_sponsor_missing_from_the_catalog(t) -> void:
	var s := C.career(40)
	var chosen := C.offer(s, C.SLOTS[0])
	var smaller: RefCounted = M.restore(s.capture_snapshot().value, C.registry(0)).value
	t.ok(C.accept(smaller, chosen["id"]), "aceita")
	t.ok(D.turn(smaller), "e o turno segue")


## Antes da equipe não há oferta nem contrato.
func test_section_before_the_team(t) -> void:
	var reg := C.registry()
	var snap: Dictionary = M.session(reg).capture_snapshot().value
	snap["payload"]["modules"]["commercial"]["data"]["nextOffersAt"] = D.at(1, 2)
	t.eq(M.restore(snap, reg).context.get("reason"), "commercial_before_team", "rascunho com agenda")
