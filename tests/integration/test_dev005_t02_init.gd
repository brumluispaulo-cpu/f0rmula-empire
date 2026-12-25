extends RefCounted
## DEV-005 T02 — inicialização: composição real, defaults do catálogo com tipo
## exato, fase pendente sem recursos, seed/careerId inválidos, falha de
## catálogo/versão/porta e nenhuma sessão parcial.

const Result := preload("res://core/contracts/result.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")
const FaultyRandomSource := preload("res://tests/fixtures/faulty_random_source.gd")


func test_real_composition_defaults_with_exact_types(t) -> void:
	var r := Composition.create_new("career:alpha", 123456)
	t.ok(r, "composição real cria a sessão")
	var s = r.value
	var st := F.state(s)
	var expected := {"careerId": "career:alpha", "catalogVersion": "2.3.0", "phase": "setup_pending", "season": 1,
			"month": 1, "day": 1, "categoryId": "category:f3000", "reputation": 100, "nextEntitySequence": 1}
	for k: String in expected:
		t.eq(st[k], expected[k], "default %s" % k)
		t.eq(typeof(st[k]), typeof(expected[k]), "tipo exato de %s" % k)
	t.eq(s.last_sequence(), 0, "sequência inicial 0")
	t.eq(s.catalog_version(), "2.3.0", "versão de conteúdo vinda do leitor")


func test_setup_has_no_resources(t) -> void:
	var st := F.state(F.session())
	t.eq(st["team"], null, "sem equipe")
	t.eq(st["finance"], null, "sem finanças/capital/saldo")
	t.eq(st["facilities"], [], "sem instalações")
	t.eq(st["endedAt"], null, "carreira em curso (DEV-017)")
	for k in st["draft"]:
		# DEV-006: researchCenterIds é array canônico; [] = nenhuma escolha.
		t.eq(st["draft"][k], [] if k == "researchCenterIds" else null, "rascunho %s não escolhido (sem dado fictício)" % k)
	t.eq(st.keys().size(), 14, "nenhum campo de calendário, resultado esportivo ou ativo")
	for absent in ["calendar", "results", "cash", "balance", "contracts", "drivers", "cars"]:
		t.is_false(st.has(absent), "sem %s" % absent)


func test_invalid_seed_and_career_id(t) -> void:
	for bad_seed in [0, -1, 2147483647, 1.5, "1", null]:
		var r := Composition.create_new("career:x", bad_seed)
		t.fails(r, Result.INVALID_ARGUMENT, "seed inválida %s" % [bad_seed])
		t.eq(r.value, null, "nenhuma sessão (seed %s)" % [bad_seed])
	for bad_id in ["", "x", "team:1", "career:", "career: a", "Career:a", 7, null, &"career:a", "career:a\n"]:
		var r := Composition.create_new(bad_id, 1)
		t.fails(r, Result.INVALID_ARGUMENT, "careerId inválido %s" % [var_to_str(bad_id)])
		t.eq(r.value, null, "nenhuma sessão (careerId)")
	t.ok(Composition.create_new("career:slot-1.a", 1), "careerId válido com namespace career:")


func test_null_and_base_ports_rejected(t) -> void:
	t.fails(CareerSession.create(null, F.rng(), F.CAREER_ID), Result.INVALID_ARGUMENT, "leitor nulo")
	t.fails(CareerSession.create(F.reader(), null, F.CAREER_ID), Result.INVALID_ARGUMENT, "RNG nulo")
	var base_reader := CareerSession.create(CatalogReaderPort.new(), F.rng(), F.CAREER_ID)
	t.fails(base_reader, Result.INVALID_STATE, "porta base de catálogo: versão vazia não é válida")
	t.eq(base_reader.context.get("reason"), "catalog_version_missing", "motivo da porta base")
	t.fails(CareerSession.create(F.reader(), RandomSourcePort.new(), F.CAREER_ID), Result.INVALID_ARGUMENT, "porta base de RNG")
	t.fails(CareerSession.create(F.reader(), FaultyRandomSource.new(), F.CAREER_ID), Result.INVALID_ARGUMENT,
			"fonte com snapshot de RNG fora do contrato")


func test_catalog_version_and_content_failures(t) -> void:
	var cases := [
		["", Result.INVALID_STATE, "catalog_version_missing"],
		["1.0.1", Result.NOT_IMPLEMENTED, "unsupported_catalog_version"],
	]
	for c in cases:
		var w := F.wrapped()
		w.version_override = c[0]
		var r := CareerSession.create(w, F.rng(), F.CAREER_ID)
		t.fails(r, c[1], "versão '%s'" % c[0])
		t.eq(r.context.get("reason"), c[2], "motivo versão '%s'" % c[0])
		t.eq(r.value, null, "nenhuma sessão parcial")


func test_defective_injected_catalog_fails_explicitly(t) -> void:
	var edits := {
		"catalog:career_defaults": [func(p: Dictionary) -> void: p["items"][0]["entryCategoryId"] = "category:f1", Result.INVALID_STATE],
		"catalog:countries": [func(p: Dictionary) -> void: p["items"][0]["isoAlpha2"] = 55, Result.INVALID_STATE],
		"catalog:categories": [func(p: Dictionary) -> void: p["items"][0]["annualCostCapCents"] = "2500000000", Result.INVALID_STATE],
		"catalog:investors": [func(p: Dictionary) -> void: p["items"][0]["initialOfferProfileId"] = "investor_profile:none", Result.INVALID_STATE],
		"catalog:facilities": [func(p: Dictionary) -> void: (p["items"] as Array).pop_back(), Result.INVALID_STATE],
	}
	for id: String in edits:
		var w := F.wrapped()
		w.edits[id] = edits[id][0]
		var r := CareerSession.create(w, F.rng(), F.CAREER_ID)
		t.fails(r, edits[id][1], "catálogo injetado defeituoso: %s" % id)
		t.eq(r.value, null, "nenhuma sessão (%s)" % id)


func test_port_errors_and_malformed_results(t) -> void:
	var w := F.wrapped()
	w.read_errors["catalog:countries"] = Result.failure(Result.NOT_FOUND, {"reason": "x"})
	var r := CareerSession.create(w, F.rng(), F.CAREER_ID)
	t.fails(r, Result.NOT_FOUND, "erro de leitura propagado com o código da porta")
	t.eq(r.context.get("reason"), "catalog_read_failed", "motivo")
	var w2 := F.wrapped()
	var bogus := Result.new()
	bogus.is_ok = true
	bogus.code = Result.INVALID_STATE
	w2.malformed["catalog:identity_symbols"] = bogus
	var r2 := CareerSession.create(w2, F.rng(), F.CAREER_ID)
	t.fails(r2, Result.INTERNAL_ERROR, "Result malformado da porta")
	t.eq(r2.context.get("reason"), "catalog_port_malformed_result", "motivo")
	var w3 := F.wrapped()
	w3.read_errors["catalog:investors"] = Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unsupported_schema_version"})
	t.fails(CareerSession.create(w3, F.rng(), F.CAREER_ID), Result.NOT_IMPLEMENTED, "versão de esquema não suportada")


func test_failed_creation_does_not_consume_rng(t) -> void:
	var rng = F.rng(99)
	var before: Dictionary = rng.capture_state()
	var w := F.wrapped()
	w.version_override = "9.9.9"
	t.is_false(CareerSession.create(w, rng, F.CAREER_ID).is_ok, "criação falha")
	t.eq(rng.capture_state(), before, "RNG intacto após criação falha")
	t.ok(CareerSession.create(F.reader(), rng, F.CAREER_ID), "mesma fonte ainda utilizável")
	t.eq(rng.capture_state(), before, "criar a sessão não consome RNG")
