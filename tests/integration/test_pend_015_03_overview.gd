extends RefCounted
## PEND-015-03 (TD-04, livro-caixa) — a visão geral, a tela Início e o cartão do
## slot depois dos primeiros recebimentos, com os módulos de produção: a
## transmissão cita a equipe, o patrocínio cita o contrato e a parcela paga cita a
## obrigação. Nada disso tem nome no catálogo da carreira; a tela usa o do tipo.

const Result := preload("res://core/contracts/result.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const Overview := preload("res://core/domain/career/career_overview.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const CatalogLoader := preload("res://core/application/career/career_catalog_loader.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Text := preload("res://ui/screens/app_text.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")

## Manutenção de janeiro das quatro obrigatórias, no mesmo turno (DEV-018).
const UPKEEP := [["facility_maintenance", "", ""], ["facility_maintenance", "", ""], ["facility_maintenance", "", ""], ["facility_maintenance", "", ""]]


## Equipe criada com os módulos de produção.
static func _created() -> RefCounted:
	var s: RefCounted = Composition.create_new("career:pend-015-03", F.SEED).value
	F.set_draft(s, F.ready_patch(F.options(s)))
	F.confirm(s)
	return s


static func _overview(s: RefCounted) -> Result:
	return s.query(F.qry(H.QRY_GET_OVERVIEW))


## Aceita um patrocínio e joga o primeiro turno: entram os dois tipos de receita.
static func _receive(s: RefCounted) -> void:
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	D.turn(s)


## Linhas do cartão das últimas movimentações, do mais novo ao mais antigo, sem o título.
static func _card_lines(home: Control) -> Array:
	var lines := Fx.Harness.find_all(home.panel.find_child("LedgerCard", true, false), "Label").map(func(l: Label) -> String: return l.text)
	lines.reverse()  # find_all vem do último ao primeiro
	return lines.slice(1)


func test_overview_after_the_first_receipts(t) -> void:
	var s := _created()
	var opening: Array = _overview(s).value["finance"]["ledger"]
	_receive(s)
	var before: Dictionary = s.capture_snapshot().value
	var r := _overview(s)
	t.ok(r, "visão geral depois dos recebimentos")
	if not r.is_ok:
		return
	var ledger: Array = F.state(s)["finance"]["ledger"]
	var shown: Array = r.value["finance"]["ledger"]
	t.eq(shown.slice(0, opening.size()), opening, "abertura com os mesmos nomes")
	var added := shown.slice(opening.size())
	t.eq(added.map(func(e: Dictionary) -> Array: return [e["kind"], e["referenceNamePtBr"], e["referenceNameEn"]]),
			[["sponsor_income", "", ""], ["broadcast_income", "", ""]] + UPKEEP, "lançamentos novos sem nome de catálogo")
	for i in ledger.size():
		t.eq((shown[i] as Dictionary).size(), (ledger[i] as Dictionary).size() + 2, "mesma forma em todo lançamento")
		t.is_true((shown[i] as Dictionary).merged(ledger[i], true) == shown[i], "lançamento %d igual ao do estado" % (i + 1))
	t.eq(r.value["finance"]["cashCents"], F.state(s)["finance"]["cashCents"], "caixa do estado")
	t.is_true(var_to_bytes(s.capture_snapshot().value) == var_to_bytes(before), "consulta não altera nada")
	var restored := Composition.restore(before)
	t.ok(restored, "reabre")
	t.eq(_overview(restored.value).value, r.value, "mesma visão depois de reabrir")


## A folha paga cita a obrigação, que já saiu da seção.
func test_paid_obligation(t) -> void:
	var s := E.career()
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(100, D.at(1, 2))])]])
	D.turn(s)
	t.eq(E.open(s), [], "parcela paga")
	var r := _overview(s)
	t.ok(r, "visão geral com a parcela paga")
	if r.is_ok:
		var last: Dictionary = r.value["finance"]["ledger"][-1]
		t.eq([last["kind"], last["amountCents"], last["referenceNamePtBr"]], ["salary_other", -100, ""], "lançamento da folha")


## Referência que o estado também recusaria continua sendo falha.
func test_unknown_reference_still_fails(t) -> void:
	var s := F.created_session()
	var index: Dictionary = CatalogLoader.load_index(F.reader()).value
	for reference: Variant in ["person:1", "team:999", "investor:none", "facility_instance:999", "sponsor_offer:1", ""]:
		var state := F.state(s)
		state["finance"]["ledger"][-1]["referenceId"] = reference
		var r := Overview.build(state, index)
		t.eq([r.code, r.context], [Result.INVALID_STATE, {"reason": "unknown_reference", "field": "state.finance.ledger"}],
				"referência '%s'" % reference)


func test_home_screen_and_slot_summary(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	await fx.create_team(h)
	var home = fx.app.screen
	t.eq(_card_lines(home).size(), 5, "cinco lançamentos da abertura")
	_receive(fx.app.session)
	t.is_true(home.reload(), "Início relê")
	await h.settle(2)
	t.eq([home.refresh_failed, home.error_badge.visible, home.retry_button.visible], [false, false, false], "sem erro na tela")
	var ledger: Array = F.state(fx.app.session)["finance"]["ledger"]
	for language: Array in [["pt_BR", "Manutenção de instalações: %s, em 1 jan", "Receita de transmissão: %s, em 1 jan"],
			["en", "Facility maintenance: %s, on 1 Jan", "Broadcast income: %s, on 1 Jan"]]:
		Locale.set_language(language[0])
		home.reload()
		await h.settle(2)
		var expected: Array = range(5).map(func(i: int) -> String:
			var e: Dictionary = ledger[ledger.size() - 1 - i]
			return language[1 if e["kind"] == "facility_maintenance" else 2] % Text.currency(e["amountCents"]))
		t.eq(_card_lines(home), expected, "%s: os cinco últimos, com o tipo no lugar do nome" % language[0])
	Locale.set_language("pt_BR")
	var summary: Dictionary = fx.app.session.capture_validated().value.summary()
	t.eq(summary.get("name"), F.state(fx.app.session)["team"]["name"], "cartão do slot continua com o resumo")
	h.dispose()


func test_every_kind_has_a_label(t) -> void:
	for language in Locale.languages():
		Locale.set_language(language)
		for kind: String in LedgerKinds.KINDS:
			t.is_true(not Text.t("economy.ledger." + kind).is_empty(), "%s: %s" % [language, kind])
	Locale.set_language("pt_BR")
