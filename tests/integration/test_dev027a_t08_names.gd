extends RefCounted
## DEV-027A T08 — consulta `career:get_catalog_names` e fachada `catalog_names.gd`
## (§4.4, A07): todo item nomeado dos catálogos tem nome nos dois idiomas, em
## qualquer fase; código repetido registra erro e não derruba nada; código sem nome
## nunca aparece como nome.

const Result := preload("res://core/contracts/result.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const CareerCatalog := preload("res://core/domain/career/career_catalog.gd")
const SetValidator := preload("res://core/domain/catalogs/catalog_set_validator.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const DATA_DIR := "res://data/catalogs/v2"
const SPONSORS_FILE := "sponsors.json"


## Conta as consultas; o resto é da sessão real.
class CountingSession extends RefCounted:
	var inner: RefCounted
	var queries := 0
	var refuse := false

	func _init(session: RefCounted) -> void:
		inner = session

	func query(q) -> Result:
		queries += 1
		return Result.failure(Result.INVALID_STATE) if refuse else inner.query(q)


func _names(session: RefCounted) -> Dictionary:
	return session.query(F.qry(H.QRY_GET_CATALOG_NAMES)).value["names"]


## Itens nomeados, lidos direto dos arquivos, sem passar pelo código testado:
## {"items": quantos, contando código repetido; "names": {código: [pt-BR, en]}}. A
## quantidade sai daqui, e não de um número escrito: ela cresce com o catálogo.
func _named_in_files() -> Dictionary:
	var count := 0
	var names := {}
	for file in DirAccess.get_files_at(DATA_DIR):
		if file == "rival_teams.json":  # DEV-025A §4.11: os 41 nomes vêm por `rivals:teams`, iguais nos dois idiomas
			continue
		var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_DIR.path_join(file)))
		for item: Dictionary in parsed["payload"].get("items", []):
			if item.has("namePtBr") or item.has("nameEn"):
				names[item["id"]] = [item["namePtBr"], item["nameEn"]]
			elif item.has("name"):
				names[item["id"]] = [item["name"], item["name"]]
			else:
				continue
			count += 1
	return {"items": count, "names": names}


func test_every_named_item_is_answered(t) -> void:
	var files := _named_in_files()
	var expected: Dictionary = files["names"]
	print("[dev027a] itens nomeados no catálogo: %d" % files["items"])
	t.eq(expected.size(), files["items"], "nenhum código repetido nos arquivos")
	# A leitura dos arquivos não pode ficar vazia: um item de cada forma de nome.
	t.is_true(expected.has("category:f3000") and expected.has("sponsor:drovanta"), "nome em dois idiomas e nome único lidos")
	var names := _names(F.session())
	var got := {}
	for id: String in names:
		t.eq(names[id].keys(), ["namePtBr", "nameEn"], "%s: só os dois nomes" % id)
		got[id] = [names[id]["namePtBr"], names[id]["nameEn"]]
	t.eq(got, expected, "mesmos códigos e textos dos arquivos")


func test_available_in_every_phase_and_read_only(t) -> void:
	var fresh := F.session()
	var names := _names(fresh)
	var created := F.created_session()
	t.eq(F.state(created)["phase"], "team_created", "equipe criada")
	t.eq(_names(created), names, "depois da criação, a mesma resposta")
	# A consulta não olha o estado: nem encerrada, nem sem estado algum.
	var index: Dictionary = {"names": names}
	var handler: Callable = H.build_dispatcher(index).query_handler(H.QRY_GET_CATALOG_NAMES).value
	for state: Dictionary in [{}, {"phase": "career_ended"}]:
		var given: Dictionary = (handler.call(state, F.qry(H.QRY_GET_CATALOG_NAMES)) as Result).value
		t.eq(given, {"names": names}, "estado %s" % state)
		(given["names"] as Dictionary).clear()
	var before := [created.last_sequence(), F.state(created)]
	var answer := _names(created)
	answer["category:f3000"] = {}
	(answer["sponsor:drovanta"] as Dictionary)["namePtBr"] = "adulterado"
	t.eq(_names(created), names, "alterar a resposta não altera a consulta seguinte")
	t.eq([created.last_sequence(), F.state(created)], before, "sequência e estado iguais")
	t.fails(created.query(F.qry(H.QRY_GET_CATALOG_NAMES, {"x": 1})), Result.INVALID_ARGUMENT, "parâmetro recusado")


## Pelo caminho real, um código repetido entre catálogos é recusado antes, pela
## validação do conjunto (DEV-004): ver o relatório, PEND-027A1-01. A regra da
## §4.4 é da montagem dos nomes, e é provada nela.
func test_repeated_code_keeps_the_first_and_opens(t) -> void:
	var payloads := {
		S.SPONSORS: {"items": [{"id": "category:x", "name": "Depois"}, {"id": "sponsor:y", "name": "Só um"}]},
		S.CATEGORIES: {"items": [{"id": "category:x", "namePtBr": "Primeiro", "nameEn": "First"}]},
	}
	var scope: int = ErrorCapture.active.begin_scope()
	var names := CareerCatalog.names_from(payloads)
	var errors: Array = ErrorCapture.active.end_scope(scope)
	t.eq(names, {"category:x": {"namePtBr": "Primeiro", "nameEn": "First"},
			"sponsor:y": {"namePtBr": "Só um", "nameEn": "Só um"}}, "vale o primeiro na ordem dos catálogos, e nada mais se perde")
	t.eq(errors.size(), 1, "um erro registrado")
	t.is_true(str(errors).contains("category:x") and str(errors).contains(S.SPONSORS), "o erro diz o código e o catálogo: %s" % [errors])
	var handler: Callable = H.build_dispatcher({"names": names}).query_handler(H.QRY_GET_CATALOG_NAMES).value
	t.ok(handler.call({}, F.qry(H.QRY_GET_CATALOG_NAMES)), "a consulta responde")


func test_real_catalogs_have_no_repeated_code(t) -> void:
	var payloads := {}
	for catalog_id in S.CATALOG_IDS:
		payloads[catalog_id] = F.reader().read_catalog(catalog_id).value["payload"]
	var scope: int = ErrorCapture.active.begin_scope()
	var names := CareerCatalog.names_from(payloads)
	t.eq([names.size(), ErrorCapture.active.end_scope(scope)], [_named_in_files()["items"], []], "nenhum repetido")
	payloads[S.SPONSORS]["items"][0]["id"] = "category:f3000"
	t.eq(SetValidator.validate(payloads).context["reason"], "duplicate_id_in_set", "hoje a validação do conjunto recusa antes")


func test_facade_language_session_and_unknown(t) -> void:
	var first := CountingSession.new(F.session())
	var names := CatalogNames.new()
	t.eq(names.name_of("facility:research_aero"), "—", "sem sessão, sem nome")
	t.is_true(names.use(first), "sessão aberta")
	t.eq(names.name_of("sponsor_sector:energy"), _named_in_files()["names"]["sponsor_sector:energy"][0], "pt-BR")
	Locale.set_language("en")
	t.eq(names.name_of("sponsor_sector:energy"), _named_in_files()["names"]["sponsor_sector:energy"][1], "inglês")
	names.use(first)
	t.eq(first.queries, 1, "trocar de idioma ou repetir a sessão não consulta de novo")
	for code in ["sponsor:nao_existe", "", "sponsor:nao_existe", "person:7"]:
		t.eq(names.name_of(code), "—", "código sem nome: %s" % code)
	t.eq(names.missing(), ["", "facility:research_aero", "person:7", "sponsor:nao_existe"], "registrados uma vez, em ordem")


func test_facade_never_answers_for_another_session(t) -> void:
	var names := CatalogNames.new()
	var first := CountingSession.new(F.session())
	names.use(first)
	var second := CountingSession.new(F.session())
	second.refuse = true
	t.is_false(names.use(second), "consulta recusada")
	t.eq(names.name_of("category:f3000"), "—", "nada da sessão anterior")
	second.refuse = false
	t.is_true(names.use(second), "a próxima chamada tenta de novo")
	t.eq([second.queries, names.name_of("category:f3000")], [2, _named_in_files()["names"]["category:f3000"][0]], "nomes da sessão nova")
	names.use(first)
	t.eq(first.queries, 2, "voltar à primeira consulta de novo")
	t.is_false(names.use(null), "sessão encerrada")
	t.eq(names.name_of("category:f3000"), "—", "sem sessão, sem nome")
