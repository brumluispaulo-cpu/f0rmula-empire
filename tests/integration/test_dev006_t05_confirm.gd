extends RefCounted
## DEV-006 T05 — confirmação: cada oferta, instalações e IDs, saldo, categoria,
## sede, data, reputação, ausência de recursos futuros; duplicada, payload
## adulterado, rascunho incompleto, orçamento insuficiente, falha de alocação
## e de validação pós-comando com rollback sem alterações.

const CareerCatalog := preload("res://core/domain/career/career_catalog.gd")
const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Creation := preload("res://core/domain/career/career_creation.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const CAPITALS := [1000000000, 1500000000, 2000000000, 2500000000, 3000000000]
const TARGETS := [12, 9, 6, 3, 1]


func test_each_offer_creates_exact_team(t) -> void:
	for i in 5:
		var rng = F.rng(77)
		# UX-INV-01: reputação 50 libera as cinco ofertas (Ambicioso 30, Elite 50).
		var s = F.CareerSession.create(F.reader_with_reputation(50), rng, F.CAREER_ID).value
		var opts := F.options(s)
		var p := F.ready_patch(opts, i, ["facility:research_aero", "facility:research_chassis"])
		F.set_draft(s, p)
		var r := F.confirm(s)
		t.ok(r, "oferta %d confirma" % i)
		var st := F.state(s)
		var team: Dictionary = st["team"]
		t.eq(st["phase"], "team_created", "fase")
		t.eq(st["draft"], null, "rascunho limpo após a constituição")
		t.eq([team["id"], team["name"], team["countryId"], team["categoryId"]], ["team:1", p["name"], p["countryId"], "category:f3000"],
				"equipe, nome, sede fixa e categoria inicial")
		var inv: Dictionary = team["initialInvestor"]
		t.eq([inv["capitalCents"], inv["targetConstructorsPosition"], inv["acceptedSeason"], inv["acceptedMonth"], inv["acceptedDay"]],
				[CAPITALS[i], TARGETS[i], 1, 1, 1], "investidor, meta e aceitação em 1/1 da temporada 1")
		t.eq(st["facilities"].map(func(f): return [f["id"], f["facilityId"], f["level"]]), [
				["facility_instance:2", "facility:headquarters", 1], ["facility_instance:3", "facility:factory", 1],
				["facility_instance:4", "facility:garage", 1], ["facility_instance:5", "facility:warehouse", 1],
				["facility_instance:6", "facility:research_aero", 1], ["facility_instance:7", "facility:research_chassis", 1]],
				"IDs: equipe primeiro, instalações na ordem autorada")
		t.eq(st["nextEntitySequence"], 8, "contador após 7 alocações")
		var fin: Dictionary = st["finance"]
		t.eq([fin["capitalReceivedCents"], fin["infrastructureCostCents"], fin["cashCents"]], [CAPITALS[i], 210000000, CAPITALS[i] - 210000000],
				"caixa = capital integral − compras")
		var ledger_sum := 0
		for e: Dictionary in fin["ledger"]:
			ledger_sum += e["amountCents"]
		t.eq(ledger_sum, fin["cashCents"], "livro-caixa fecha com o caixa")
		t.eq(fin["ledger"][0]["kind"], "investor_capital", "primeira entrada: capital do investidor")
		t.eq([st["season"], st["month"], st["day"], st["reputation"]], [1, 1, 1, 500], "data e reputação inalteradas (50,0 da fixture, UX-INV-01)")
		t.eq(rng.capture_state()["state"], 77, "confirmação não consome RNG")
		for absent in ["cars", "drivers", "staff", "calendar", "contracts", "sponsors", "loans"]:
			t.is_false(st.has(absent) or team.has(absent) or fin.has(absent), "%d: sem %s" % [i, absent])


func test_duplicate_and_tampered(t) -> void:
	var s := F.created_session()
	var before := F.state(s)
	var seq: int = s.last_sequence()
	var r := F.confirm(s)
	t.fails(r, Result.INVALID_STATE, "segunda confirmação")
	t.eq(r.context.get("reason"), "career_already_created", "motivo")
	t.fails(F.confirm(s, seq), Result.CONFLICT, "sequência duplicada")
	t.fails(F.set_draft(s, {"name": "Outra"}), Result.INVALID_STATE, "rascunho após criar")
	t.fails(s.execute(F.cmd(H.CMD_CLEAR_DRAFT)), Result.INVALID_STATE, "limpar após criar")
	t.fails(s.query(F.qry(H.QRY_GET_CREATION_OPTIONS)), Result.INVALID_STATE, "opções após criar")
	t.fails(s.query(F.qry(H.QRY_GET_CREATION_QUOTE)), Result.INVALID_STATE, "cotação após criar")
	t.eq([F.state(s), s.last_sequence()], [before, seq], "nada mudou")
	var s2 := F.session()
	F.set_draft(s2, F.ready_patch(F.options(s2), 0))
	for payload in [{"cashCents": 999}, {"investorId": "investor:orvantis"}, {"facilities": []}]:
		var rp: Result = s2.execute(F.cmd(H.CMD_CONFIRM_CREATION, payload))
		t.fails(rp, Result.INVALID_ARGUMENT, "payload adulterado %s" % [payload.keys()])
	t.eq(F.state(s2)["phase"], "setup_pending", "nada criado com payload adulterado")
	for type in ["career:buy_facility", "career:set_cash", "career:create_team"]:
		t.fails(s.execute(F.cmd(type)), Result.NOT_IMPLEMENTED, "%s não existe" % type)


func test_incomplete_draft_rolls_back(t) -> void:
	var s := F.session()
	var p := F.ready_patch(F.options(s), 0)
	p["liveryId"] = null
	F.set_draft(s, p)
	var before := F.state(s)
	var seq: int = s.last_sequence()
	var r := F.confirm(s)
	t.fails(r, Result.INVALID_STATE, "rascunho incompleto")
	t.eq([r.context.get("reason"), r.context.get("field")], ["creation_incomplete", "draft.liveryId"], "motivo e campo")
	t.eq([F.state(s), s.last_sequence()], [before, seq], "rascunho, contador, caixa e sequência intactos")


func test_insufficient_budget_via_injected_catalog(t) -> void:
	var w := F.wrapped()
	# US$ 2,6 mi cobrem a abertura das rivais (DEV-025A), não a do jogador com os sete
	# centros, de US$ 3,9 mi (fixture; catálogo oficial intacto).
	w.edits["catalog:investor_profiles"] = func(p: Dictionary) -> void:
		for prof: Dictionary in p["items"]:
			for ref: Dictionary in prof["categoryReferences"]:
				if ref["categoryId"] == "category:f3000":
					ref["capitalCents"] = 260000000
	var s = F.CareerSession.create(w, F.rng(), F.CAREER_ID).value
	F.set_draft(s, F.ready_patch(F.options(s), 0, CareerCatalog.INITIAL_SELECTABLE_FACILITY_IDS))
	t.is_false(F.quote(s)["canConfirm"], "cotação bloqueia")
	var r := F.confirm(s)
	t.fails(r, Result.INVALID_STATE, "orçamento insuficiente")
	t.eq(r.context.get("reason"), "insufficient_funds", "motivo")
	t.eq(F.state(s)["phase"], "setup_pending", "nada criado")
	t.eq(F.reader().read_catalog("catalog:investor_profiles").value["payload"]["items"][0]["categoryReferences"][0]["capitalCents"],
			1000000000, "catálogo oficial intacto")


func test_allocation_failure_and_post_command_validation(t) -> void:
	var index: Dictionary = Loader.load_index(F.reader()).value
	var state := CareerState.initial_state("career:t05", index)
	state["draft"] = F.ready_patch(index["creationOptions"], 0)
	state["nextEntitySequence"] = Int64.MAX - 2
	var r := Creation.build_team_state(state, index)
	t.fails(r, Result.OVERFLOW, "contador sem espaço para equipe + 4 instalações")
	t.eq(r.value, null, "nenhum ID emitido")
	# Manipulador que devolve estado criado falsificado: o validador barra.
	var d := CommandDispatcher.new()
	d.register_command("career:forged", func(ctx: Dictionary, _c) -> Result:
		var built := Creation.build_team_state(ctx["state"], index)
		var forged: Dictionary = built.value
		forged["finance"]["cashCents"] += 100
		return Result.success(forged))
	var start := CareerState.initial_state("career:t05", index)
	start["draft"] = F.ready_patch(index["creationOptions"], 0)
	var rng = F.rng(5)
	var app: ApplicationSession = ApplicationSession.create(start, d, rng, 0,
			func(s: Dictionary) -> Result: return CareerState.validate(s, index)).value
	var rv := app.execute(F.cmd("career:forged"))
	t.fails(rv, Result.INVALID_STATE, "validação pós-comando reprova saldo forjado")
	t.eq(rv.context.get("reason"), "team_state_mismatch", "motivo")
	t.eq([app.snapshot()["phase"], app.last_sequence(), rng.capture_state()["state"]], ["setup_pending", 0, 5], "rollback completo")
