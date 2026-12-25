extends RefCounted
## DEV-015 T07 — saves: migração v1, v2 e v3 para a v4 (estado e prova) com o
## catálogo 2.0.0 -> 2.1.0; carreira nova na v4 pelos slots; reputação adulterada
## recusada antes da conta; seção adulterada recusada (A09, A13). O aplicativo da
## DEV-014 diante de um save v4: ver o relatório.

const Result := preload("res://core/contracts/result.gd")
const Section := preload("res://core/domain/commercial/commercial_section.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")

const HIGHEST_POINTS := 100


func test_previous_saves_migrate(t) -> void:
	for name: String in Saves.ALL.keys() + Saves.DEV014.keys():
		var old := Saves.envelope(name)
		var lab := Lab.open()
		lab.plant(1, "a", 1, old)
		var bytes := SF.read_bytes(lab.path(1))
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, "%s abre" % name)
		var s: RefCounted = loaded.value["validated"]
		var now: Dictionary = s.capture_snapshot().value
		t.eq([old["payload"]["state"]["reputation"], old["payload"]["state"]["catalogVersion"] in ["1.0.0", "2.0.0"]], [10, true], "%s: pontos, catálogo anterior" % name)
		t.eq([now["schemaVersion"], now["payload"]["state"]["reputation"], now["payload"]["state"]["catalogVersion"]], [4, 100, "2.1.0"], "%s: v4, 10,0, 2.1.0" % name)
		t.is_true(Coordinator.was_converted(old, now), "%s: com aviso" % name)
		t.eq(SF.read_bytes(lab.path(1)), bytes, "%s: o arquivo original não muda" % name)
		if now["payload"]["creation"] == null:
			t.eq(C.section(s), Section.empty(), "%s: rascunho com a seção vazia" % name)
		else:
			t.eq([now["payload"]["creation"]["reputation"], now["payload"]["creation"]["catalogVersion"]], [100, old["payload"]["state"]["catalogVersion"]], "%s: prova em décimos, origem mantida" % name)
			t.ok(D.turn(s), "%s: turno funciona" % name)
			t.eq([C.entries(s, "broadcast_income").size(), C.section(s)["offers"].size()], [1, 7], "%s: transmissão uma vez, uma oferta por espaço" % name)
		t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "%s: grava" % name)
		var again: RefCounted = lab.store.load_slot("slot:1").value["validated"]
		t.eq(again.capture_snapshot().value, s.capture_snapshot().value, "%s: reabre igual" % name)
		lab.close()


## Um valor adulterado não pode dar a volta no int64 e virar 100 décimos.
func test_tampered_reputation(t) -> void:
	var wraps := -9223372036854775798
	t.eq(wraps * 10, 100, "o ataque: a multiplicação daria a volta")
	for name: String in ["V2_TEAM", "V3_TEAM"]:
		for c: Array in [[wraps, "reputation_out_of_range"], [HIGHEST_POINTS + 1, "reputation_out_of_range"], [-1, "reputation_out_of_range"],
				["10", "wrong_type"], [10.0, "wrong_type"], [null, "wrong_type"]]:
			for part: String in ["state", "creation"]:
				if part == "creation" and name == "V2_TEAM":
					continue  # a prova da v2 é copiada do estado
				var bad := Saves.envelope(name)
				bad["payload"][part]["reputation"] = c[0]
				var r := M.restore(bad, M.production())
				t.eq([r.code, C.reason(r), r.context.get("field")], [Result.INVALID_STATE, c[1], part + ".reputation"], "%s, %s = %s" % [name, part, c[0]])
	var top := Saves.envelope("V3_TEAM")
	for part: String in ["state", "creation"]:
		top["payload"][part]["reputation"] = HIGHEST_POINTS
	t.eq(C.reason(M.restore(top, M.production())), "catalog_rebind_mismatch", "100 pontos passam pela conversão e param na prova")
	var missing := Saves.envelope("V3_TEAM")
	missing["payload"]["state"].erase("reputation")
	t.eq(C.reason(M.restore(missing, M.production())), "missing_field", "ausente")
	var v4: Dictionary = M.created(M.production()).capture_snapshot().value
	for value: Variant in [1001, -1, 100.0]:
		var bad := v4.duplicate(true)
		bad["payload"]["state"]["reputation"] = value
		t.fails(M.restore(bad, M.production()), Result.INVALID_STATE, "v4 com %s" % value)


func _busy() -> RefCounted:
	var s := C.career()
	C.accept(s, C.offers_of(s, C.MAIN)[0]["id"])
	C.accept(s, C.offers_of(s, C.FRONT)[1]["id"])
	C.run_to(s, D.at(3, 4, 5))
	return s


func test_round_trip_through_slots(t) -> void:
	var s := _busy()
	t.eq([C.section(s)["contracts"].size(), C.section(s)["offers"].size()], [2, 5], "contratos e ofertas")
	var lab := Lab.open(C.registry())
	t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "grava")
	var again: RefCounted = lab.store.load_slot("slot:1").value["validated"]
	t.eq(again.capture_snapshot().value, s.capture_snapshot().value, "idêntico")
	for one: RefCounted in [s, again]:
		C.accept(one, C.section(one)["offers"][0]["id"])
		C.run_to(one, D.at(4, 2))
	t.eq(again.capture_snapshot().value, s.capture_snapshot().value, "e segue igual")
	lab.close()


## Registro sem o módulo, como o da DEV-014: recusa e preserva as três cópias.
func test_app_without_the_module(t) -> void:
	var older := Lab.open(D.registry([]))
	var got: Dictionary = older.probe(M.created(D.registry([])).capture_snapshot().value, M.created(M.production()).capture_snapshot().value)
	t.eq([got["state"], got["files_same"]], ["incompatible", true], "recusa sem apagar")
	t.eq(got["reason"], "snapshot_unknown_module_section", "motivo")
	older.close()


func test_tampered_section(t) -> void:
	var registry := C.registry()
	var saved: Dictionary = _busy().capture_snapshot().value
	t.ok(M.restore(saved, registry), "íntegro")
	var free: String = saved["payload"]["modules"]["commercial"]["data"]["offers"][0]["slotId"]
	var cases := [
		["slot_occupied", func(d: Dictionary) -> void: d["contracts"][1]["slotId"] = d["contracts"][0]["slotId"]],
		["sponsor_already_contracted", func(d: Dictionary) -> void: d["contracts"][1]["sponsorId"] = d["contracts"][0]["sponsorId"]],
		["contract_total_mismatch", func(d: Dictionary) -> void: d["contracts"][0]["schedule"][3]["amountCents"] += 1],
		["contract_total_mismatch", func(d: Dictionary) -> void: d["contracts"][0]["finalShareCents"] -= 1],
		["contract_total_mismatch", func(d: Dictionary) -> void: d["contracts"][1]["schedule"].pop_front()],
		["contract_total_mismatch", func(d: Dictionary) -> void: d["contracts"][1]["schedule"] = []],
		["schedule_due_invalid", func(d: Dictionary) -> void: d["contracts"][0]["schedule"][0]["dueAt"] = D.at(4, 2)],
		["schedule_due_invalid", func(d: Dictionary) -> void: d["contracts"][0]["schedule"][0]["dueAt"] = D.at(4, 1, 3)],
		["schedule_invalid", func(d: Dictionary) -> void: d["contracts"][0]["schedule"].remove_at(2)],
		["schedule_invalid", func(d: Dictionary) -> void: d["contracts"][0]["schedule"][0]["amountCents"] = -5],
		["schedule_invalid", func(d: Dictionary) -> void: d["contracts"][0]["schedule"].push_front({"installment": 2, "dueAt": D.at(3, 1), "amountCents": 1}); d["contracts"][0]["schedule"].push_front({"installment": 1, "dueAt": D.at(2, 1), "amountCents": 1}); d["contracts"][0]["schedule"].push_front({"installment": 0, "dueAt": D.at(1, 1), "amountCents": 1})],
		["final_share_invalid", func(d: Dictionary) -> void: d["contracts"][0]["finalShareStatus"] = "active"],
		["final_share_invalid", func(d: Dictionary) -> void: d["contracts"][0]["finalShareCents"] = 0],
		["commercial_date_invalid", func(d: Dictionary) -> void: d["contracts"][0]["signedAt"] = D.at(5, 1)],
		["commercial_date_invalid", func(d: Dictionary) -> void: d["contracts"][0]["startSeason"] = 2],
		["duration_invalid", func(d: Dictionary) -> void: d["contracts"][0]["durationSeasons"] = 6],
		["duration_invalid", func(d: Dictionary) -> void: d["offers"][0]["durationSeasons"] = 0],
		["offer_expiry_invalid", func(d: Dictionary) -> void: d["offers"][0]["expiresAt"] = D.at(4, 30, 23)],
		["offer_expiry_invalid", func(d: Dictionary) -> void: d["offers"][0]["expiresAt"] = {}],
		["commercial_date_invalid", func(d: Dictionary) -> void: d["offers"][0]["createdAt"] = D.at(3, 5)],
		["offer_for_occupied_slot", func(d: Dictionary) -> void: d["offers"][0]["slotId"] = C.MAIN],
		["slot_unknown", func(d: Dictionary) -> void: d["offers"][0]["slotId"] = "sponsor_slot:x"],
		["sponsor_id_invalid", func(d: Dictionary) -> void: d["offers"][0]["sponsorId"] = "investor:orvantis"],
		["commercial_amount_invalid", func(d: Dictionary) -> void: d["offers"][0]["season1ValueCents"] = 0],
		["commercial_id_invalid", func(d: Dictionary) -> void: d["offers"][0]["id"] = "sponsor_offer:9999"],
		["commercial_id_invalid", func(d: Dictionary) -> void: d["offers"][0]["id"] = "sponsor_contract:21"],
		["commercial_order_invalid", func(d: Dictionary) -> void: d["offers"].reverse()],
		["commercial_item_shape", func(d: Dictionary) -> void: d["offers"][0]["extra"] = 1],
		["commercial_item_shape", func(d: Dictionary) -> void: d["contracts"][0] = null],
		["commercial_date_invalid", func(d: Dictionary) -> void: d["nextOffersAt"] = D.at(3, 3)],
		["commercial_date_invalid", func(d: Dictionary) -> void: d["nextOffersAt"] = D.at(4, 1, 1)],
		["commercial_date_invalid", func(d: Dictionary) -> void: d["nextBroadcastAt"] = "amanhã"],
		["commercial_section_shape", func(d: Dictionary) -> void: d["investor"] = null],
	]
	t.eq(free, "sponsor_slot:rear_wing", "primeiro espaço vago")
	for i in cases.size():
		var bad := saved.duplicate(true)
		(cases[i][1] as Callable).call(bad["payload"]["modules"]["commercial"]["data"])
		var r := M.restore(bad, registry)
		t.eq([r.code, r.context.get("cause", r.context.get("reason"))], [Result.INVALID_STATE, cases[i][0]], "caso %d: %s" % [i, cases[i][0]])
	var draft: Dictionary = M.session(registry).capture_snapshot().value
	draft["payload"]["modules"]["commercial"]["data"]["nextOffersAt"] = D.at(1, 2)
	t.fails(M.restore(draft, registry), Result.INVALID_STATE, "rascunho com agenda")


## N1: "hoje" é válido na agenda; o validador só conhece a data.
func test_today_is_a_valid_schedule(t) -> void:
	var s := C.career()
	t.eq([C.section(s)["nextBroadcastAt"], D.now(s)], [D.at(1, 1), D.at(1, 1)], "transmissão hoje")
	t.ok(M.restore(s.capture_snapshot().value, C.registry()), "reabre")
	t.ok(C.accept(s, C.offers_of(s, C.MAIN)[0]["id"]), "um contrato, para o instante ter duas fases")
	C.run_to(s, D.at(1, 31, 23))
	D.step(s, D.at(2, 1))
	t.eq([C.section(s)["nextOffersAt"], D.now(s)], [D.at(2, 1), D.at(2, 1)], "geração hoje, ainda por fazer")
	var again := M.restore(s.capture_snapshot().value, C.registry())
	t.ok(again, "reabre no meio do instante")
	C.run_to(again.value, D.at(2, 1))
	t.eq(C.section(again.value)["offers"].size(), 6, "e gera")
