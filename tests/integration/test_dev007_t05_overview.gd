extends RefCounted
## DEV-007 T05 — consulta `career:get_overview` (R-DEV006-01): valores reais
## para os 5 investidores com seleção mínima e máxima, nomes do catálogo na
## criação e após restauração, sem depender de opções de criação, cópia
## defensiva, fase inválida, parâmetros indevidos, sem campos futuros e sem
## efeito em estado, sequência e RNG. E o painel exibindo esses valores.

const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Overview := preload("res://core/domain/career/career_overview.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
## Ordem canônica do catálogo (a seleção é validada como canônica).
const ALL_RESEARCH := ["facility:research_aero", "facility:research_body", "facility:research_power",
		"facility:research_hybrid", "facility:research_transmission", "facility:research_chassis",
		"facility:research_auxiliary"]
const KEYS := ["catalogVersion", "category", "date", "facilities", "finance", "investor", "reputation", "reputationBand", "team"]


func _overview(s) -> Result:
	return s.query(F.qry(H.QRY_GET_OVERVIEW))


func _named(list: Array, id: String) -> Dictionary:
	for it: Dictionary in list:
		if it["id"] == id:
			return it
	return {}


func _check(t, s, opts: Dictionary, label: String) -> void:
	var st := F.state(s)
	var r := _overview(s)
	t.ok(r, "%s: visão geral" % label)
	var o: Dictionary = r.value
	var keys := o.keys()
	keys.sort()
	t.eq(keys, KEYS, "%s: só campos reais (sem campeonato, eventos ou notificações)" % label)
	var team: Dictionary = st["team"]
	t.eq([o["team"]["name"], o["team"]["country"]["namePtBr"], o["team"]["symbol"]["namePtBr"], o["team"]["livery"]["namePtBr"]],
			[team["name"], _named(opts["countries"], team["countryId"])["namePtBr"],
			_named(opts["symbols"], team["symbolId"])["namePtBr"], _named(opts["liveries"], team["liveryId"])["namePtBr"]],
			"%s: nomes de identidade do catálogo" % label)
	var offer := _named(opts["initialInvestors"], team["initialInvestor"]["investorId"])
	t.eq([o["investor"]["namePtBr"], o["investor"]["nameEn"], o["investor"]["profileNamePtBr"], o["investor"]["capitalCents"],
			o["investor"]["targetConstructorsPosition"]],
			[offer["namePtBr"], offer["nameEn"], offer["profileNamePtBr"], team["initialInvestor"]["capitalCents"],
			team["initialInvestor"]["targetConstructorsPosition"]], "%s: investidor e meta reais" % label)
	t.eq([o["category"]["namePtBr"], o["date"], o["reputation"]],
			[opts["entryCategory"]["namePtBr"], {"season": st["season"], "month": st["month"], "day": st["day"]}, st["reputation"]],
			"%s: categoria, data e reputação" % label)
	var fin: Dictionary = st["finance"]
	t.eq([o["finance"]["capitalReceivedCents"], o["finance"]["infrastructureCostCents"], o["finance"]["cashCents"], o["finance"]["currency"]],
			[fin["capitalReceivedCents"], fin["infrastructureCostCents"], fin["cashCents"], "USD"], "%s: finanças reais" % label)
	t.eq(o["facilities"].size(), st["facilities"].size(), "%s: todas as instalações" % label)
	for i in st["facilities"].size():
		var f: Dictionary = o["facilities"][i]
		var cat := _named(opts["facilities"], st["facilities"][i]["facilityId"])
		t.eq([f["id"], f["namePtBr"], f["level"], f["maxLevel"], f["costCents"]],
				[st["facilities"][i]["id"], cat["namePtBr"], 1, cat["maxLevel"], st["facilities"][i]["costCents"]],
				"%s: instalação %d" % [label, i])
	t.eq(o["finance"]["ledger"].size(), fin["ledger"].size(), "%s: livro-caixa completo" % label)
	t.eq(o["finance"]["ledger"][0]["referenceNamePtBr"], offer["namePtBr"], "%s: livro-caixa com nomes" % label)


func test_all_investors_min_and_max_selection(t) -> void:
	var opts := F.options(F.session())
	for inv in 5:
		for research in [[], ALL_RESEARCH]:
			var s := F.created_session(inv, research, F.SEED, 50)  # UX-INV-01: 50 libera as cinco
			_check(t, s, opts, "investidor %d, %d centros" % [inv, research.size()])


func test_restore_defensive_copy_and_no_side_effects(t) -> void:
	var opts := F.options(F.session())
	var s := F.created_session(2, ["facility:research_power"])
	var before: Dictionary = s.capture_snapshot().value
	t.fails(s.query(F.qry(H.QRY_GET_CREATION_OPTIONS)), Result.INVALID_STATE, "opções recusadas após criar")
	var a: Dictionary = _overview(s).value
	a["team"]["name"] = "ALTERADO"
	(a["facilities"] as Array).clear()
	var b: Dictionary = _overview(s).value
	t.is_false(b["team"]["name"] == "ALTERADO" or (b["facilities"] as Array).is_empty(), "cópia defensiva")
	t.is_true(ExactCompare.equals(s.capture_snapshot().value, before), "estado, sequência e RNG intactos")
	var restored := Composition.restore(before)
	t.ok(restored, "restauração em memória")
	_check(t, restored.value, opts, "restaurada (sem opções em cache)")
	t.is_true(ExactCompare.equals(_overview(restored.value).value, b), "mesma visão após restaurar")


func test_invalid_phase_params_and_unknown_reference(t) -> void:
	var s := F.session()
	var r: Result = _overview(s)
	t.fails(r, Result.INVALID_STATE, "rascunho: sem visão geral")
	t.eq(r.context.get("reason"), "career_not_created", "motivo")
	var c := F.created_session()
	var p: Result = c.query(F.qry(H.QRY_GET_OVERVIEW, {"x": 1}))
	t.fails(p, Result.INVALID_ARGUMENT, "parâmetros indevidos")
	var st := F.state(c)
	var index := {"creationOptions": F.options(F.session()), "offers": {}, "facilities": {}}
	var u := Overview.build(st, index)
	t.eq([u.code, u.context.get("reason")], [Result.INVALID_STATE, "unknown_reference"], "referência sem catálogo: falha tratável")


func test_dashboard_shows_real_values_and_unavailable_sections(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	await fx.create_team(h, 2, ALL_RESEARCH)  # UX-INV-01: Elite exige reputação 50
	var home = fx.app.screen
	t.eq(fx.app.current_route_id(), "manager_home", "Início")
	var ov: Dictionary = _overview(fx.app.session).value
	var text_all := ""
	for l in Fx.Harness.find_all(home, "Label"):
		text_all += (l as Label).text + "\n"
	for expected in [ov["team"]["name"], ov["team"]["country"]["namePtBr"], ov["category"]["namePtBr"], ov["investor"]["namePtBr"],
			"1 jan · temporada 1", "Reputação: 10,0 · Desconhecida",
			"Caixa: " + home.Text.currency(ov["finance"]["cashCents"]),
			"%dº lugar" % ov["investor"]["targetConstructorsPosition"], "Instalações (%d)" % ov["facilities"].size()]:
		t.is_true(text_all.contains(expected), "painel mostra '%s'" % expected)
	# DEV-030A: só os cinco últimos lançamentos; a lista inteira vai para Finanças (0.2.0).
	var ledger: Array = ov["finance"]["ledger"]
	var shown := Fx.Harness.find_all(home.panel.find_child("LedgerCard", true, false), "Label").map(func(l): return (l as Label).text)
	shown.reverse()  # find_all vem do último ao primeiro
	t.eq(shown.slice(1), range(5).map(func(i: int) -> String:
		var e: Dictionary = ledger[ledger.size() - 1 - i]
		return "%s: %s, em 1 jan" % [e["referenceNamePtBr"], home.Text.currency(e["amountCents"])]), "cinco lançamentos, do mais novo ao mais antigo")
	t.is_false(text_all.contains("facility:") or text_all.contains("investor:") or text_all.contains("country:"), "nenhum ID técnico como nome")
	t.is_true(text_all.contains("Campeonato, próximo evento e pontos de acesso chegam na versão 0.4.0."), "o que ainda falta, numa linha")
	for fake in ["0 pts", "1º", "Etapa", "/20"]:
		t.is_false(text_all.contains(fake), "sem valor inventado (%s)" % fake)
	h.dispose()
