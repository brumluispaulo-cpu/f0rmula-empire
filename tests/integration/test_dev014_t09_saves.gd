extends RefCounted
## DEV-014 T09 e T12 A5 — saves: os anteriores abrem com a seção inicial e o razão
## da abertura intacto; ida e volta com obrigações pelos slots; aplicativo anterior
## recusa e preserva; save adulterado é recusado (A13).

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const AcademySection := preload("res://core/domain/academy/academy_section.gd")
const RivalsSection := preload("res://core/domain/rivals/rivals_section.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const FacilitiesSection := preload("res://core/domain/facilities/facilities_section.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")


func test_previous_saves(t) -> void:
	for name: String in Saves.ALL:
		var lab := Lab.open()
		lab.plant(1, "a", 1, Saves.envelope(name))
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, "%s abre em produção" % name)
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		t.eq(E.section(s), Obligations.empty_section(), "%s: seção inicial" % name)
		var finance: Variant = Saves.envelope(name)["payload"]["state"].get("finance")
		t.eq(F.state(s)["finance"], finance, "%s: razão da abertura igual" % name)
		if finance != null:
			t.eq(E.balance(s)["freeCashCents"], finance["cashCents"], "%s: caixa todo livre" % name)
			t.ok(D.turn(s), "%s: turno segue" % name)
		lab.close()


## Save da DEV-013: tem `calendar` e não tem `economy`. O caminho inverso é incompatível.
func test_save_of_the_previous_version(t) -> void:
	var previous := M.registry([CalendarModule.descriptor([] as Array[String])])
	var before := M.created(previous)
	D.turn(before)
	var old: Dictionary = before.capture_snapshot().value
	var now := M.restore(old, M.production())
	t.ok(now, "abre")
	var converted: Dictionary = now.value.capture_snapshot().value
	t.is_true(Coordinator.was_converted(old, converted), "com aviso de conversão")
	var expected := old.duplicate(true)
	expected["payload"]["modules"]["economy"] = {"sectionVersion": 2, "data": Obligations.empty_section()}
	expected["payload"]["modules"]["commercial"] = {"sectionVersion": 1, "data": TeamCommercial.initial_section(F.state(before))}
	expected["payload"]["modules"]["facilities"] = {"sectionVersion": 1, "data": FacilitiesSection.for_existing(F.state(before)["facilities"], F.state(before))}
	expected["payload"]["modules"]["people"] = {"sectionVersion": 4, "data": PeopleSection.empty()}
	expected["payload"]["modules"]["market"] = {"sectionVersion": 3, "data": MarketSection.for_existing(F.CAREER_ID, F.state(before))}
	expected["payload"]["modules"]["academy"] = {"sectionVersion": 1, "data": AcademySection.for_existing(F.state(before))}
	expected["payload"]["modules"]["rivals"] = {"sectionVersion": 1, "data": RivalsSection.for_existing(F.state(before))}
	t.eq(converted, expected, "o resto do save é idêntico")
	var older_app := Lab.open(previous)
	var got: Dictionary = older_app.probe(old, converted)
	t.eq([got["state"], got["reason"], got["files_same"]], ["incompatible", "snapshot_unknown_module_section", true], "app anterior recusa e preserva")
	older_app.close()


func _busy() -> RefCounted:
	var s := E.career([E.client("staff")], 100)
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(80, D.at(1, 2)), E.due(80, D.at(1, 3)), E.due(80, D.at(2, 1))])]])
	D.turn(s)
	return s


func test_round_trip_through_slots(t) -> void:
	var s := _busy()
	t.eq([E.open(s, "overdue"), E.open(s, "pending")], [["folha#1"], ["folha#2"]], "paga, vencida e pendente")
	var saved: Dictionary = s.capture_snapshot().value
	var lab := Lab.open(E.registry([E.client("staff")]))
	t.ok(lab.store.write_snapshot("slot:1", saved), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], E.registry([E.client("staff")])).value
	t.eq(again.capture_snapshot().value, saved, "idêntico")
	for one: RefCounted in [s, again]:
		E.emit(one, [["income_requested", E.charge("sponsor_income", 500, "cota")]])
		D.turn(one)
	t.is_true(_file_bytes(again) == _file_bytes(s), "e segue igual, byte a byte")
	lab.close()


## Os bytes do arquivo de save: o formato ordena as chaves.
func _file_bytes(s: RefCounted) -> PackedByteArray:
	return Format.encode(1, 1, 1, s.capture_snapshot().value).value


func test_tampered_saves(t) -> void:
	var registry := E.registry([E.client("staff")])
	var saved: Dictionary = _busy().capture_snapshot().value
	t.ok(M.restore(saved, registry), "íntegro")
	var section := func(change: Callable) -> Callable:
		return func(x: Dictionary) -> void: change.call(x["payload"]["modules"]["economy"]["data"])
	var ledger := func(change: Callable) -> Callable:
		return func(x: Dictionary) -> void: change.call(x["payload"]["state"]["finance"])
	var cases := [
		["obligation_kind_invalid", section.call(func(d: Dictionary) -> void: d["obligations"][1]["kind"] = "race_prize")],
		["obligation_phase_invalid", section.call(func(d: Dictionary) -> void: d["obligations"][1]["phase"] = "income")],
		["obligation_id_invalid", section.call(func(d: Dictionary) -> void: d["obligations"][1]["id"] = "obligation:999")],
		["obligation_duplicated", section.call(func(d: Dictionary) -> void: d["obligations"][1]["installment"] = 1)],
		["obligation_status_invalid", section.call(func(d: Dictionary) -> void: d["obligations"][1]["dueAt"] = D.at(1, 2))],
		["overdue_since_incoherent", section.call(func(d: Dictionary) -> void: d["overdueSince"] = null)],
		["overdue_since_incoherent", section.call(func(d: Dictionary) -> void: d["overdueSince"] = D.at(1, 4))],
		["notice_at_invalid", section.call(func(d: Dictionary) -> void: d["noticeAt"] = D.at(1, 2, 23))],
		["notice_at_invalid", section.call(func(d: Dictionary) -> void: d["noticeAt"] = 7)],
		["economy_section_shape", section.call(func(d: Dictionary) -> void: d["reservedCents"] = 0)],
		["ledger_kind_or_sign_invalid", ledger.call(func(f: Dictionary) -> void: f["ledger"][-1]["kind"] = "synthetic")],
		["ledger_kind_or_sign_invalid", ledger.call(func(f: Dictionary) -> void: f["ledger"][-1]["kind"] = "investor_settlement")],
		["ledger_kind_or_sign_invalid", ledger.call(func(f: Dictionary) -> void:
			f["ledger"][-1]["amountCents"] = 80
			f["cashCents"] += 160)],
		["cash_negative", ledger.call(func(f: Dictionary) -> void:
			f["ledger"][-1]["amountCents"] -= 21
			f["cashCents"] -= 21)],
	]
	for i in cases.size():
		var bad := saved.duplicate(true)
		(cases[i][1] as Callable).call(bad)
		var r := M.restore(bad, registry)
		t.eq([r.code, r.context.get("cause", r.context.get("reason"))], [Result.INVALID_STATE, cases[i][0]], "caso %d: %s" % [i, cases[i][0]])
	var draft: Dictionary = M.session(M.production()).capture_snapshot().value
	draft["payload"]["modules"]["economy"]["data"]["noticeAt"] = D.at(1, 2)
	t.fails(M.restore(draft, M.production()), Result.INVALID_STATE, "rascunho com aviso")
