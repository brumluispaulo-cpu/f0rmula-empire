extends RefCounted
## DEV-004 T09 — IO e segurança: só arquivos da allowlist são lidos; caminhos
## do manifest com traversal, absolutos, URL, barra invertida ou nomes não
## autorizados são rejeitados; arquivo ausente, grande demais ou com erro de
## leitura reprova o conjunto; nenhuma escrita nem acesso externo.

const Result := preload("res://core/contracts/result.gd")
const Manifest := preload("res://persistence/catalogs/catalog_manifest.gd")
const ResSource := preload("res://persistence/catalogs/res_catalog_source.gd")
const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")

const COUNTRIES_FILE := '"file": "countries.json"'


func test_manifest_paths_rejected(t) -> void:
	var cases := {
		"../countries.json": "parent_traversal",
		"..\\\\countries.json": "backslash_not_allowed",
		"/etc/passwd": "absolute_path",
		"C:/x/countries.json": "absolute_path",
		"res://data/catalogs/v1/countries.json": "url_scheme_not_allowed",
		"user://countries.json": "url_scheme_not_allowed",
		"https://example.invalid/countries.json": "url_scheme_not_allowed",
		"v1/countries.json": "subdirectory_not_allowed",
		"countries.txt": "wrong_extension",
		"countries.json.bak": "wrong_extension",
		"manifest.json": "manifest_self_reference",
		"teams.json": "file_not_allowlisted",
		"categories.json": "file_mismatch",
		"": "empty_file_name",
	}
	for name: String in cases:
		var src := Cases.mutated(t, "manifest.json", COUNTRIES_FILE, '"file": "%s"' % name)
		Cases.expect_reject(t, src, Result.INVALID_STATE, cases[name], "caminho %s" % name, "manifest.json")
		t.eq(src.requested, ["manifest.json"] as Array[String], "%s: rejeitado no manifest, nenhum catálogo lido" % name)
	Cases.expect_reject(t, Cases.mutated(t, "manifest.json", COUNTRIES_FILE, '"file": 3'), Result.INVALID_STATE, "file_not_string", "arquivo numérico", "manifest.json")


func test_manifest_entries(t) -> void:
	var dup := Cases.mutated(t, "manifest.json", '"catalogId": "catalog:countries"', '"catalogId": "catalog:categories"')
	Cases.expect_reject(t, dup, Result.INVALID_STATE, "duplicate_entry", "entrada duplicada", "manifest.json")
	var unknown := Cases.mutated(t, "manifest.json", '"catalogId": "catalog:countries"', '"catalogId": "catalog:teams"')
	Cases.expect_reject(t, unknown, Result.INVALID_STATE, "unknown_catalog", "catálogo não autorizado no manifest", "manifest.json")
	var missing := Cases.mutated(t, "manifest.json",
			',\n      {\n        "catalogId": "catalog:career_defaults",\n        "file": "career_defaults.json",\n        "schemaVersion": 1\n      }', "")
	Cases.expect_reject(t, missing, Result.INVALID_STATE, "missing_entry", "manifest sem um catálogo", "manifest.json")
	var extra := Cases.mutated(t, "manifest.json", '"file": "countries.json",', '"file": "countries.json", "sha": "x",')
	Cases.expect_reject(t, extra, Result.INVALID_STATE, "entry_fields", "campo extra na entrada", "manifest.json")
	Cases.expect_reject(t, Cases.mutated(t, "manifest.json", '"catalogVersion": "1.0.0"', '"catalogVersion": "1.0"'),
			Result.INVALID_STATE, "invalid_catalog_version", "versão não SemVer", "manifest.json")
	Cases.expect_reject(t, Cases.mutated(t, "manifest.json", '"catalogVersion": "1.0.0"', '"catalogVersion": "01.0.0"'),
			Result.INVALID_STATE, "invalid_catalog_version", "SemVer com zero à esquerda", "manifest.json")


func test_missing_large_and_failing_files(t) -> void:
	var no_manifest := Cases.real_source()
	no_manifest.remove("manifest.json")
	Cases.expect_reject(t, no_manifest, Result.INVALID_STATE, "file_missing", "manifest ausente", "manifest.json")
	var no_file := Cases.real_source()
	no_file.remove("facilities.json")
	Cases.expect_reject(t, no_file, Result.INVALID_STATE, "file_missing", "catálogo ausente", "facilities.json")
	var failing := Cases.real_source()
	failing.failing["investors.json"] = true
	Cases.expect_reject(t, failing, Result.INVALID_STATE, "read_error", "erro de leitura", "investors.json")
	var big := Cases.real_source()
	var bytes := PackedByteArray()
	bytes.resize(1048577)
	bytes.fill(0x20)
	big.set_bytes("countries.json", bytes)
	Cases.expect_reject(t, big, Result.INVALID_STATE, "file_too_large", "arquivo acima de 1 MiB", "countries.json")


func test_total_set_limit(t) -> void:
	# Nove catálogos de ~1 MiB válidos sintaticamente estouram 8 MiB no conjunto.
	var src := Cases.real_source()
	var pad := " ".repeat(1000000)
	for f in Manifest.CATALOG_FILES.values():
		src.set_text(f, src.text(f) + pad)
	Cases.expect_reject(t, src, Result.INVALID_STATE, "catalog_set_too_large", "conjunto acima de 8 MiB")


func test_only_allowlisted_files_requested(t) -> void:
	var src := Cases.real_source()
	t.ok(Cases.open(src), "conjunto real")
	var expected: Array[String] = Manifest.allowed_files()
	t.eq(src.requested, expected, "manifest e nove catálogos, nesta ordem, nada além")


func test_production_source_guards(t) -> void:
	var s := ResSource.new()
	for name in ["../project.godot", "/etc/hosts", "user://x.json", "res://project.godot", "teams.json", "manifest.json/../x"]:
		t.fails(s.read_bytes(name, 1048576), Result.INVALID_ARGUMENT, "fonte de produção recusa %s" % name)
	var ok: Result = s.read_bytes("manifest.json", 1048576)
	t.ok(ok, "fonte de produção lê o manifest")
	t.fails(s.read_bytes("categories.json", 10), Result.INVALID_STATE, "tamanho verificado antes de ler")
	t.eq(ResSource.ROOT, "res://data/catalogs/v1", "raiz constante")


func test_no_write_or_external_access_in_adapter(t) -> void:
	var forbidden := RegEx.create_from_string("(FileAccess\\.WRITE|READ_WRITE|WRITE_READ|store_|DirAccess|user://|HTTP|OS\\.|JSON\\.|\\bload\\(|ResourceLoader|Expression|ClassDB)")
	for path in ["res://persistence/catalogs/catalog_file_reader.gd", "res://persistence/catalogs/catalog_manifest.gd",
			"res://persistence/catalogs/res_catalog_source.gd", "res://persistence/catalogs/strict_json_parser.gd"]:
		var code := FileAccess.get_file_as_string(path)
		var hits := []
		for line in code.split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for m in forbidden.search_all(line):
				hits.append(m.get_string())
		t.eq(hits, [], "%s: sem escrita, user://, rede, JSON do motor, eval ou carga dinâmica" % path)
	var opens := RegEx.create_from_string("FileAccess\\.(open|get_file)")
	t.eq(opens.search_all(FileAccess.get_file_as_string("res://persistence/catalogs/catalog_file_reader.gd")).size(), 0, "o leitor não abre arquivos diretamente (só pela fonte)")
