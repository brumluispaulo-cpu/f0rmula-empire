extends RefCounted
## DEV-004 T10 — arquitetura, escopo e exportação. As dependências DEV-002
## continuam valendo para os arquivos novos; a validação de esquema é pura; o
## adaptador fica em persistence/catalogs; a configuração de exportação inclui
## os JSON sem alterar os presets. A leitura real a partir do PCK exportado é
## verificada por tools/verify_catalog_pck.sh (etapa 5 do runner/CI).

const Checker := preload("res://tools/dependency_checker.gd")

const DOMAIN_FILES: Array[String] = [
	"res://core/domain/catalogs/catalog_schema.gd",
	"res://core/domain/catalogs/catalog_set_validator.gd",
	"res://core/domain/catalogs/catalog_content_rules.gd",
	"res://core/domain/catalogs/catalog_rebind.gd",
]
const ADAPTER_FILES: Array[String] = [
	"res://persistence/catalogs/catalog_file_reader.gd",
	"res://persistence/catalogs/catalog_manifest.gd",
	"res://persistence/catalogs/res_catalog_source.gd",
	"res://persistence/catalogs/strict_json_parser.gd",
]


func test_layers_and_dependencies(t) -> void:
	var sources := Checker.collect_project_sources()
	t.eq(Checker.check(sources), [] as Array[String], "verificador DEV-002 sem violações com os arquivos do DEV-004")
	for f in DOMAIN_FILES:
		t.eq(Checker.layer_of(f), "core.domain", "%s na camada pura core.domain" % f)
		var deps := Checker.references(sources[f]).filter(func(r): return r.ends_with(".gd"))
		for d: String in deps:
			t.is_true(d.begins_with("res://core/"), "%s depende só do núcleo (%s)" % [f, d])
	for f in ADAPTER_FILES:
		t.eq(Checker.layer_of(f), "persistence", "%s na camada persistence" % f)
		for d: String in Checker.references(sources[f]):
			t.is_false(d.begins_with("res://ui/") or d.begins_with("res://simulation/") or d.begins_with("res://tests/") or d.begins_with("res://modules/"),
					"%s não depende de ui/simulação/testes/módulos (%s)" % [f, d])


## Ajuste autorizado pelo DEV-005 §7 (T10): a composição de catálogo passa a
## existir SOMENTE no script autorizado de ui/composition/, que não é usado no
## boot nem por telas. O restante da UI continua sem composição de catálogo.
const AUTHORIZED_COMPOSITION := "res://ui/composition/career_composition.gd"
const T10 := preload("res://tests/integration/test_dev003_t10_scope.gd")


func test_runtime_does_not_use_tests_or_ui_composition(t) -> void:
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://tests/") or path.begins_with("res://tools/"):
			continue
		for d in Checker.references(sources[path]):
			t.is_false(d.begins_with("res://tests/"), "%s não referencia testes" % path)
			if not T10.AUTHORIZED_COMPOSITION_FILES.has(path):
				t.is_false(d == AUTHORIZED_COMPOSITION, "%s não usa a composição (só a composição autorizada)" % path)
		if path.begins_with("res://ui/") and not T10.AUTHORIZED_COMPOSITION_FILES.has(path):
			t.is_false((sources[path] as String).contains("persistence/catalogs"), "%s: nenhuma composição de catálogo na UI nesta etapa" % path)
	var composition_files: Array = []
	for path: String in sources:
		if path.begins_with("res://ui/composition/"):
			composition_files.append(path)
	composition_files.sort()
	t.eq(composition_files, T10.AUTHORIZED_COMPOSITION_FILES, "ui/composition contém apenas os arquivos autorizados (DEV-007)")


func test_export_configuration_includes_catalogs(t) -> void:
	t.is_false(FileAccess.file_exists("res://data/.gdignore"), "data/ sem .gdignore")
	t.is_false(FileAccess.file_exists("res://data/catalogs/.gdignore") or FileAccess.file_exists("res://data/catalogs/v2/.gdignore"), "catálogos sem .gdignore")
	t.is_true(ResourceLoader.get_recognized_extensions_for_type("JSON").has("json"), "json é recurso reconhecido (entra em all_resources)")
	var cfg := ConfigFile.new()
	t.eq(cfg.load("res://export_presets.cfg"), OK, "presets carregam")
	for section in ["preset.0", "preset.1"]:
		t.eq(cfg.get_value(section, "export_filter"), "all_resources", "%s exporta todos os recursos" % section)
		t.eq(cfg.get_value(section, "include_filter"), "", "%s sem filtro de inclusão adicional (não foi necessário)" % section)
		t.eq(cfg.get_value(section, "exclude_filter"), "docs/*, tests/*, tools/*, .github/*, data/catalogs/v1/*", "%s: filtros preservados, mais a v1 histórica (DEV-012 A7)" % section)
		var excludes := (cfg.get_value(section, "exclude_filter") as String).split(",")
		for e in excludes:
			t.is_false(e.strip_edges().begins_with("data") and e.strip_edges() != "data/catalogs/v1/*", "%s não exclui o conjunto v2" % section)
	t.eq(cfg.get_value("preset.0.options", "gradle_build/min_sdk"), "33", "API 33 (D04-R, decisão de 20/12/2026)")


func test_scope_boundaries(t) -> void:
	t.eq(Array(DirAccess.get_directories_at("res://data/catalogs")), ["v1", "v2"], "só a v1 histórica e a v2 vigente")
	var tool_runner := FileAccess.get_file_as_string("res://tools/run_tests.sh")
	t.is_true(tool_runner.contains("validate_catalogs.gd") and tool_runner.contains("verify_catalog_pck.sh"), "runner executa validação real e verificação do PCK")
	var reader := FileAccess.get_file_as_string("res://persistence/catalogs/catalog_file_reader.gd")
	t.is_false(reader.contains("print("), "leitor não registra conteúdo em log")
	t.is_false(reader.contains("assert("), "leitor não usa assert como guarda")
