extends RefCounted
## DEV-005 T04 — comandos de rascunho: patch válido, limpar, múltiplos campos,
## referências/cores/nome inválidos, dez investidores bloqueados, sequência
## explícita/automática, conflito, comando não implementado, sem RNG/IDs.

const Result := preload("res://core/contracts/result.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const H := preload("res://core/application/career/career_handlers.gd")


func test_valid_patch_and_multiple_fields(t) -> void:
	var s := F.session()
	var opts := F.options(s)
	var r := F.set_draft(s, {"name": "Equipe Aurora"})
	t.ok(r, "patch de um campo")
	t.eq(F.state(s)["draft"]["name"], "Equipe Aurora", "nome aplicado")
	var patch := F.full_patch(opts)
	t.ok(F.set_draft(s, patch), "patch com todos os campos")
	t.eq(F.state(s)["draft"], patch, "rascunho igual ao patch")
	t.ok(F.set_draft(s, {"countryId": null, "investorId": null}), "null limpa campos")
	var d: Dictionary = F.state(s)["draft"]
	t.eq([d["countryId"], d["investorId"], d["name"]], [null, null, "Equipe Fixture"], "só os campos do patch mudaram")


func test_clear_draft(t) -> void:
	var s := F.session()
	F.set_draft(s, F.full_patch(F.options(s)))
	var before := F.state(s)
	var r: Result = s.execute(F.cmd(H.CMD_CLEAR_DRAFT))
	t.ok(r, "clear_draft")
	var after := F.state(s)
	for k in after["draft"]:
		t.eq(after["draft"][k], [] if k == "researchCenterIds" else null, "rascunho %s limpo" % k)
	for k in ["careerId", "season", "month", "day", "categoryId", "reputation", "nextEntitySequence", "team", "finance", "facilities"]:
		t.eq(after[k], before[k], "clear_draft não altera %s" % k)
	var seq: int = s.last_sequence()
	t.ok(s.execute(F.cmd(H.CMD_CLEAR_DRAFT)), "no-op aceito")
	t.eq(s.last_sequence(), seq + 1, "no-op também avança a sequência")
	t.fails(s.execute(F.cmd(H.CMD_CLEAR_DRAFT, {"x": 1})), Result.INVALID_ARGUMENT, "payload não vazio rejeitado")


func _rejects(t, s, patch: Dictionary, code: String, reason: String, label: String) -> void:
	var before := F.state(s)
	var seq: int = s.last_sequence()
	var r := F.set_draft(s, patch)
	t.fails(r, code, label)
	t.eq(r.context.get("reason"), reason, "motivo: " + label)
	t.eq(F.state(s), before, "estado intacto: " + label)
	t.eq(s.last_sequence(), seq, "sequência intacta: " + label)


func test_invalid_inputs_all_or_nothing(t) -> void:
	var s := F.session()
	var opts := F.options(s)
	_rejects(t, s, {}, Result.INVALID_ARGUMENT, "empty_patch", "patch vazio")
	_rejects(t, s, {"budgetCents": 1}, Result.INVALID_ARGUMENT, "unknown_draft_field", "campo extra")
	_rejects(t, s, {"name": "Ok", "seed": 1}, Result.INVALID_ARGUMENT, "unknown_draft_field", "campo extra junto de válido")
	_rejects(t, s, {"name": "Válido", "primaryColor": "#zzzzzz"}, Result.INVALID_ARGUMENT, "invalid_color",
			"um inválido reprova o patch inteiro")
	for bad in ["", " Equipe", "Equipe ", "Equi\npe", "Equi\tpe", "x".repeat(161), "Eq\u0085"]:
		var r := F.set_draft(s, {"name": bad})
		t.fails(r, Result.INVALID_ARGUMENT, "nome inválido %s" % var_to_str(bad))
	t.ok(F.set_draft(s, {"name": "x".repeat(160)}), "nome com 160 caracteres (teto técnico provisório)")
	t.ok(F.set_draft(s, {"name": "Équipe São Paulo 1"}), "nome com acentos")
	for bad_color in ["#abcdef", "1A2B3C", "#1A2B3", "#1A2B3C4", "#GGGGGG", "red", 0xFFFFFF, " #1A2B3C"]:
		var r := F.set_draft(s, {"primaryColor": bad_color})
		t.fails(r, Result.INVALID_ARGUMENT, "cor inválida %s (sem conversão automática)" % var_to_str(bad_color))
	t.ok(F.set_draft(s, {"secondaryColor": "#00FF7F"}), "cor canônica #RRGGBB")
	_rejects(t, s, {"countryId": "country:atlantis"}, Result.NOT_FOUND, "unknown_reference", "país inexistente")
	_rejects(t, s, {"symbolId": opts["liveries"][0]["id"]}, Result.NOT_FOUND, "unknown_reference", "símbolo do tipo errado")
	_rejects(t, s, {"liveryId": opts["countries"][0]["id"]}, Result.NOT_FOUND, "unknown_reference", "pintura do tipo errado")
	_rejects(t, s, {"countryId": 76}, Result.INVALID_ARGUMENT, "invalid_reference", "referência não String")


func test_ten_non_initial_investors_blocked(t) -> void:
	var s := F.session()
	var initial: Array = F.options(s)["initialInvestors"].map(func(o: Dictionary) -> String: return o["id"])
	var reader = F.reader()
	var all: Array = reader.read_catalog("catalog:investors").value["payload"]["items"]
	var blocked := 0
	for inv: Dictionary in all:
		var r := F.set_draft(s, {"investorId": inv["id"]})
		if initial.has(inv["id"]):
			t.ok(r, "investidor inicial %s selecionável" % inv["id"])
		else:
			blocked += 1
			t.fails(r, Result.INVALID_ARGUMENT, "investidor %s sem oferta inicial bloqueado" % inv["id"])
			t.eq(r.context.get("reason"), "investor_not_initial_offer", "motivo %s" % inv["id"])
	t.eq(blocked, 10, "dez investidores não iniciais bloqueados")
	t.eq(initial.size(), 5, "cinco iniciais")


func test_sequence_explicit_automatic_and_conflict(t) -> void:
	var s := F.session()
	t.ok(F.set_draft(s, {"name": "A"}, 1), "sequência explícita 1")
	t.ok(F.set_draft(s, {"name": "B"}), "sequência automática")
	t.eq(s.last_sequence(), 2, "duas confirmadas")
	var r := F.set_draft(s, {"name": "C"}, 2)
	t.fails(r, Result.CONFLICT, "sequência repetida")
	t.fails(F.set_draft(s, {"name": "C"}, 5), Result.CONFLICT, "sequência fora de ordem")
	t.eq(F.state(s)["draft"]["name"], "B", "conflito não aplica")
	t.eq(s.last_sequence(), 2, "conflito não avança")


func test_unknown_commands_not_implemented(t) -> void:
	var s := F.session()
	for type in ["career:advance_time", "career:finalize", "career:save", "career:race", "career:set_balance",
			"career:create_team", "career:allocate_ids"]:
		var r: Result = s.execute(F.cmd(type))
		t.fails(r, Result.NOT_IMPLEMENTED, "%s não existe" % type)
	t.eq(s.last_sequence(), 0, "nenhum comando fictício confirmado")


func test_draft_does_not_consume_rng_or_ids(t) -> void:
	var rng = F.rng(777)
	var s = F.CareerSession.create(F.reader(), rng, F.CAREER_ID).value
	var before: Dictionary = rng.capture_state()
	F.set_draft(s, F.full_patch(F.options(s)))
	s.execute(F.cmd(H.CMD_CLEAR_DRAFT))
	F.set_draft(s, {"name": "Z"})
	t.eq(rng.capture_state(), before, "rascunho não consome RNG")
	t.eq(F.state(s)["nextEntitySequence"], 1, "rascunho não consome o contador de IDs")
	t.eq(s.last_sequence(), 3, "três comandos confirmados")
