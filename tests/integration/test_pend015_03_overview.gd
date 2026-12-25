extends RefCounted
## PEND-015-03 — a visão geral, a tela Início e o cartão do slot depois do
## primeiro recebimento, com os módulos de produção. Todo lançamento que a
## carreira aceita precisa aparecer; referência inválida continua recusada.

const Result := preload("res://core/contracts/result.gd")
const Overview := preload("res://core/domain/career/career_overview.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")


static func _career() -> RefCounted:
	return M.created(M.production())


static func _overview(s: RefCounted) -> Result:
	return s.query(F.qry("career:get_overview"))


## Primeiro turno (transmissão) e um patrocínio aceito (assinatura).
static func _receive(t, s: RefCounted) -> void:
	t.ok(D.turn(s, 1), "primeiro turno")
	t.ok(C.accept(s, C.offer(s, C.SLOTS[0])["id"]), "patrocínio aceito")


static func _ledger_lines(home: Control) -> Array:
	var lines: Array = Fx.Harness.find_all(home.body.find_child("LedgerCard", false, false), "Label").map(
			func(l: Label) -> String: return l.text)
	lines.reverse()  # find_all devolve do último para o primeiro
	return lines


func test_overview_after_the_first_income(t) -> void:
	var s := _career()
	var opening: Array = _overview(s).value["finance"]["ledger"]
	t.ok(D.turn(s, 1), "primeiro turno")
	t.eq(C.ledger(s, "broadcast_income").size(), 1, "a transmissão entrou")
	t.ok(_overview(s), "depois da transmissão")
	t.ok(C.accept(s, C.offer(s, C.SLOTS[0])["id"]), "patrocínio aceito")
	var before: Dictionary = s.capture_snapshot().value
	var r := _overview(s)
	t.ok(r, "depois do patrocínio")
	if not r.is_ok:
		return
	var finance: Dictionary = F.state(s)["finance"]
	var shown: Dictionary = r.value["finance"]
	t.eq([shown["cashCents"], shown["ledger"].size()], [finance["cashCents"], finance["ledger"].size()], "caixa e razão completos")
	t.eq(shown["ledger"].slice(0, opening.size()), opening, "lançamentos da criação iguais")
	for i in range(opening.size(), finance["ledger"].size()):
		t.eq(shown["ledger"][i], finance["ledger"][i].merged({"referenceNamePtBr": "", "referenceNameEn": ""}),
				"lançamento %d: sem nome no catálogo, valores do estado" % (i + 1))
	t.is_true(ExactCompare.equals(s.capture_snapshot().value, before), "consulta sem efeito")
	var restored := Composition.restore(before)
	t.ok(restored, "salva e reabre")
	t.eq(_overview(restored.value).value, r.value, "mesma visão")


func test_home_screen(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	await fx.create_team(h)
	var home = fx.app.screen
	var opening := _ledger_lines(home)
	var created: Array = _overview(fx.app.session).value["finance"]["ledger"]
	t.eq(opening.slice(1), created.map(func(e: Dictionary) -> String:
		return "%d. %s — %s" % [e["entry"], e["referenceNamePtBr"], Locale.currency(e["amountCents"])]), "criação: nome do investidor e das instalações")
	_receive(t, fx.app.session)
	var loaded: bool = home.reload()
	await h.settle(2)
	t.is_true(loaded, "a tela carrega")
	if not loaded:
		h.dispose()
		return
	t.is_false(home.refresh_failed or home.error_badge.visible, "sem erro")
	var entries: Array = F.state(fx.app.session)["finance"]["ledger"]
	for case: Array in [["pt_BR", "Transmissão", "Patrocínio"], ["en", "Broadcasting", "Sponsorship"]]:
		Locale.set_language(case[0])
		t.is_true(home.reload(), case[0])
		await h.settle(2)
		var lines := _ledger_lines(home)
		t.eq(lines.slice(-2), [entries[-2], entries[-1]].map(func(e: Dictionary) -> String:
			return "%d. %s — %s" % [e["entry"], case[1] if e["kind"] == "broadcast_income" else case[2], Locale.currency(e["amountCents"])]),
				"%s: diz de onde veio" % case[0])
		if case[0] == "pt_BR":
			t.eq(lines.slice(0, opening.size()), opening, "linhas da criação iguais")
	h.dispose()


func test_slot_card(t) -> void:
	var s := _career()
	_receive(t, s)
	var root := SF.new_root()
	var store := SF.store(root)
	t.ok(store.write_snapshot("slot:1", s.capture_snapshot().value), "grava")
	var info: Dictionary = store.inspect("slot:1").value
	t.eq([info["state"], info["summary"].get("name")], ["ok", F.state(s)["team"]["name"]], "cartão com o resumo da equipe")
	SF.wipe(root)


## O que a carreira aceita no razão aparece; o que ela recusa, a consulta recusa.
func test_every_accepted_reference(t) -> void:
	var s := F.created_session()
	var state := F.state(s)
	var index: Dictionary = Loader.load_index(F.reader()).value
	var with := func(reference: Variant) -> Result:
		var data := state.duplicate(true)
		data["finance"]["ledger"].append({"entry": 99, "kind": "facility_maintenance", "referenceId": reference,
				"amountCents": -1, "season": 1, "month": 1, "day": 1})
		return Overview.build(data, index)
	var next: int = state["nextEntitySequence"]
	for reference: String in [state["team"]["id"], "obligation:%d" % (next - 1), "sponsor_contract:%d" % (next - 1),
			"facility_instance:%d" % (next - 1), index["investorIds"][-1]]:
		t.ok(with.call(reference), reference)
	for reference: Variant in ["team:999", "obligation:%d" % next, "sponsor_offer:1", "obligation:01", "person:1", "", 7]:
		var r: Result = with.call(reference)
		t.eq([r.code, r.context.get("reason"), r.context.get("field")],
				[Result.INVALID_STATE, "unknown_reference", "state.finance.ledger"], "recusada: %s" % [reference])


func test_every_kind_has_a_label(t) -> void:
	for language: String in Locale.languages():
		Locale.set_language(language)
		for kind: String in LedgerKinds.KINDS:
			t.is_false(Locale.lookup("APP", "ledger." + kind).is_empty(), "%s: %s" % [language, kind])
