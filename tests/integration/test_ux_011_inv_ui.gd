extends RefCounted
## 0.1.1 — UX-INV-01, UX-UI-01 e UX-UI-02 (teste físico do APK 0.1.0, #117).
## UX-INV-01: investidores por reputação (GDD 1.4.0 §12.1, PR nº 118;
## DESIGN-001 #44; DECISOES-VIGENTES #78): Ambicioso exige 30 e Elite 50; a
## reputação inicial é 10 (100 décimos, DEV-015). Regra no domínio (decisão do criador de 21/12/2026,
## sem alterar o catálogo): cotação bloqueia, confirmação recusa; a tela mostra
## o requisito e desabilita o card. Carreiras criadas na 0.1.0 com Ambicioso ou
## Elite continuam válidas (a exigência vale no momento da criação).
## UX-UI-01: "Sem alterações." sob Aplicar quebrava em três linhas com o
## ponto solto. UX-UI-02: "✓ Remover" usava marca de seleção numa ação.

const Result := preload("res://core/contracts/result.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const Creation := preload("res://core/domain/career/career_creation.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const Access := preload("res://core/domain/career/investor_access.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const Text := preload("res://ui/screens/team_creation/team_creation_text.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")

const AMBITIOUS := "investor:naverix"
const ELITE := "investor:orvantis"
const ALL := ["investor:arvenor", "investor:velmora", "investor:torvian", AMBITIOUS, ELITE]


func _index() -> Dictionary:
	return Loader.load_index(F.reader()).value


func _draft(investor: Variant) -> Dictionary:
	return {"name": "Q", "countryId": "country:br", "primaryColor": "#000000", "secondaryColor": "#FFFFFF",
			"symbolId": "symbol:apex", "liveryId": "livery:solid", "investorId": investor, "researchCenterIds": []}


func _patch(s, investor_id: String) -> Dictionary:
	var p := F.full_patch(F.options(s))
	p["investorId"] = investor_id
	return p


# --- UX-INV-01: domínio ------------------------------------------------------

func test_quote_thresholds_and_boundaries(t) -> void:
	var index := _index()
	var q := Creation.quote(_draft(null), index, 100)
	t.eq(q["investorRequirements"], {AMBITIOUS: 30, ELITE: 50}, "requisitos: Ambicioso 30, Elite 50; demais sem requisito")
	t.eq(q["lockedInvestorIds"], [AMBITIOUS, ELITE], "reputação inicial 10: Ambicioso e Elite bloqueados")
	t.eq(q["reputation"], 100, "reputação informada na cotação")
	for case in [[299, [AMBITIOUS, ELITE]], [300, [ELITE]], [499, [ELITE]], [500, []], [Access.MAX_REPUTATION, []], [0, [AMBITIOUS, ELITE]]]:
		t.eq(Creation.quote(_draft(null), index, case[0])["lockedInvestorIds"], case[1], "limites com reputação %d" % case[0])
	for id in ALL:
		var qi := Creation.quote(_draft(id), index, 100)
		var locked: bool = id == AMBITIOUS or id == ELITE
		t.eq(qi["canConfirm"], not locked, "%s com reputação 10: confirmar %s" % [id, "bloqueado" if locked else "liberado"])
		if locked:
			t.eq([qi["problems"][0]["reason"], qi["problems"][0]["field"], qi["problems"][0]["requiredReputation"]],
					["investor_reputation_required", "draft.investorId", 30 if id == AMBITIOUS else 50], "%s: problema explícito" % id)
	t.is_true(Creation.quote(_draft(ELITE), index, 500)["canConfirm"], "Elite com reputação 50 confirma")
	t.is_true(Creation.quote(_draft(AMBITIOUS), index, 300)["canConfirm"], "Ambicioso com reputação 30 confirma")


func test_session_confirm_refused_and_rolled_back(t) -> void:
	var s := F.session()
	t.ok(F.set_draft(s, _patch(s, ELITE)), "rascunho aceita Elite (rascunhos da 0.1.0 continuam abrindo)")
	var before: Dictionary = s.capture_snapshot().value
	var q := F.quote(s)
	t.eq([q["canConfirm"], q["lockedInvestorIds"]], [false, [AMBITIOUS, ELITE]], "cotação da sessão bloqueia")
	var r := F.confirm(s)
	t.fails(r, Result.INVALID_STATE, "confirmação recusada no domínio")
	t.eq(r.context.get("reason"), "investor_reputation_required", "motivo")
	t.is_true(ExactCompare.equals(s.capture_snapshot().value, before), "estado, sequência e RNG intactos (rollback)")
	t.ok(F.set_draft(s, _patch(s, "investor:torvian")), "troca para Competitivo")
	t.ok(F.confirm(s), "Competitivo confirma com reputação 10")


func test_pending_draft_from_010_restores_and_stays_blocked(t) -> void:
	var s := F.session()
	F.set_draft(s, _patch(s, AMBITIOUS))
	var restored := Composition.restore(s.capture_snapshot().value)
	t.ok(restored, "save em rascunho com Ambicioso abre")
	t.fails(F.confirm(restored.value), Result.INVALID_STATE, "e continua sem confirmar")


func test_team_created_in_010_with_elite_still_valid(t) -> void:
	var index := _index()
	var s := F.session()
	F.set_draft(s, _patch(s, ELITE))
	var built := Creation.build_team_state(F.state(s), index, false)  # como a 0.1.0 criava
	t.ok(built, "estado criado com Elite e reputação 10 (sem a exigência)")
	t.ok(CareerState.validate(built.value, index), "revalidação por reconstrução aceita a carreira já criada")
	t.fails(Creation.build_team_state(F.state(s), index), Result.INVALID_STATE, "criação nova recusa")


# --- UX-INV-01: tela ----------------------------------------------------------

func _open_creation(h, s) -> Variant:
	var screen := Screen.new()
	h.host.add_child(screen)
	screen.setup(s)
	await h.settle(6)
	return screen


func test_investor_cards_show_requirement_and_lock(t) -> void:
	for lang in ["pt_BR", "en"]:
		Locale.set_language(lang)
		var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
		var s := F.session()
		var screen = await _open_creation(h, s)
		screen.go_to_step(screen.Step.INVESTOR)
		await h.settle(4)
		for id in ALL:
			var card = screen.step_box.find_child("Investor_" + id.get_slice(":", 1), true, false)
			t.is_true(card != null, "%s/%s: card presente" % [lang, id])
			var button = card.content.get_children().filter(func(c): return c is UiButton)[0]
			var badge = card.content.get_node_or_null("Requirement")
			var need: int = {AMBITIOUS: 30, ELITE: 50}.get(id, 0)
			if need > 0:
				t.is_true(button.disabled and button.is_reason_visible(), "%s/%s: bloqueado com motivo visível" % [lang, id])
				t.eq(button.reason_text(), Text.t("team_creation.investor_locked") % ["%d,0" % need if lang == "pt_BR" else "%d.0" % need, "10,0" if lang == "pt_BR" else "10.0"], "%s/%s: requisito e reputação atual" % [lang, id])
				t.eq(badge.text if badge != null else "", Text.t("team_creation.investor_requirement") % ("%d,0" if lang == "pt_BR" else "%d.0") % need, "%s/%s: selo de requisito" % [lang, id])
				button.button.pressed.emit()  # toque real: o UiButton ignora quando desabilitado
				await h.settle(2)
				t.eq(F.state(s)["draft"]["investorId"], null, "%s/%s: toque no card bloqueado não escolhe" % [lang, id])
			else:
				t.is_false(button.disabled, "%s/%s: acessível" % [lang, id])
				t.is_true(badge == null, "%s/%s: sem selo de requisito" % [lang, id])
		h.dispose()
	Locale.set_language("pt_BR")


func test_summary_blocks_elite_draft_with_reason(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var s := F.session()
	F.set_draft(s, _patch(s, ELITE))
	var screen = await _open_creation(h, s)
	screen.go_to_step(screen.Step.SUMMARY)
	await h.settle(4)
	t.is_true(screen.confirm_button.disabled, "Criar equipe desabilitado")
	t.eq(screen.confirm_button.reason_text(), Text.reason("investor_reputation_required"), "motivo traduzido, sem código interno")
	h.dispose()


# --- UX-UI-02 -----------------------------------------------------------------

func test_remove_center_button_has_no_selection_mark(t) -> void:
	var h = Harness.create(Vector2i(1280, 720), Tokens.Profile.NORMAL)
	var s := F.session()
	var p := _patch(s, "investor:arvenor")
	p["researchCenterIds"] = ["facility:research_aero"]
	F.set_draft(s, p)
	var screen = await _open_creation(h, s)
	screen.go_to_step(screen.Step.INFRASTRUCTURE)
	await h.settle(4)
	var texts: Array = []
	var remove_button = null
	for b in screen.step_box.find_children("*", "VBoxContainer", true, false):
		if b is UiButton:
			texts.append(b.text)
			if b.text == Text.t("team_creation.remove"):
				remove_button = b
	t.is_false(texts.any(func(x): return String(x).contains("✓")), "nenhuma ação de centro com marca de seleção: %s" % [texts])
	t.is_true(remove_button != null, "botão Remover presente")
	t.eq(remove_button.variant, UiButton.Variant.SECONDARY, "Remover no estilo secundário")
	var badges: Array = screen.step_box.find_children("*", "", true, false).filter(
			func(c): return c is UiBadge and c.text == Text.t("team_creation.chosen"))
	t.eq(badges.size(), 1, "o estado escolhido continua no selo da linha")
	remove_button.activated.emit()
	await h.settle(3)
	t.eq(F.state(s)["draft"]["researchCenterIds"], [], "Remover tira o centro")
	h.dispose()


# --- UX-UI-01 -----------------------------------------------------------------

func test_settings_apply_reason_on_one_line(t) -> void:
	for lang in ["pt_BR", "en"]:
		for spec in [[Vector2i(960, 540), Tokens.Profile.LARGE], [Vector2i(960, 540), Tokens.Profile.NORMAL],
				[Vector2i(1280, 720), Tokens.Profile.SMALL], [Vector2i(1600, 720), Tokens.Profile.NORMAL],
				[Vector2i(1920, 1080), Tokens.Profile.LARGE]]:
			Locale.set_language(lang)
			var o: Array = await Fx.open(spec[0], spec[1])
			var h = o[0]
			var fx = o[1]
			await fx.menu_press(h, "settings")
			await h.settle(6)
			var b = fx.app.screen.apply_button
			var label: Label = b._reason_label
			t.is_true(b.disabled and b.is_reason_visible(), "%s %s: motivo visível" % [lang, spec[0]])
			t.eq(label.get_line_count(), 1, "%s %s p%d: \"%s\" em uma linha" % [lang, spec[0], spec[1], label.text])
			t.is_true(label.get_global_rect().end.x <= fx.app.get_viewport_rect().end.x + 0.5, "%s %s: dentro da tela" % [lang, spec[0]])
			h.dispose()
	Locale.set_language("pt_BR")
