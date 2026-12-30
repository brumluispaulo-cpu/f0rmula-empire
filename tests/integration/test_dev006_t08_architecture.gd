extends RefCounted
## DEV-006 T08 — arquitetura e escopo: verificador sem violações, tela na
## camada ui (sem domínio, persistência, RNG, IO nem composição), nenhuma
## exceção nova, sem boot/menu/save, prévia e capturas fora do runtime, sem
## ativos de terceiros, dados oficiais intactos.

const Checker := preload("res://tools/dependency_checker.gd")

const SCREEN_DIR := "res://ui/screens/team_creation"
const SCREEN_FILES := ["res://ui/screens/team_creation/color_swatches.gd", "res://ui/screens/team_creation/identity_preview.gd",
		"res://ui/screens/team_creation/team_creation_screen.gd", "res://ui/screens/team_creation/team_creation_text.gd"]


func _files(dir_path: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f in d.get_files():
		if not f.ends_with(".uid"):
			out.append(dir_path.path_join(f))
	out.sort()
	return out


func test_checker_and_layers(t) -> void:
	var sources := Checker.collect_project_sources()
	t.eq(Checker.check(sources), [] as Array[String], "verificador sem violações")
	t.eq(_files(SCREEN_DIR), SCREEN_FILES, "tela: apenas scripts próprios (sem ativos de terceiros)")
	for f: String in SCREEN_FILES:
		t.eq(Checker.layer_of(f), "ui", "%s na camada ui" % f)
		for ref in Checker.references(sources[f]):
			t.is_true(ref.begins_with("res://ui/") or ref.begins_with("res://core/contracts/") or ref.begins_with("res://core/application/"),
					"%s depende só de ui/contratos/aplicação (%s)" % [f, ref])
		var code := Checker.strip_comments(sources[f])
		for forbidden in ["persistence", "simulation/", "Rng", "FileAccess", "DirAccess", "ResourceSaver", "random", "core/domain",
				"_process(", "ui/composition"]:
			t.is_false(code.contains(forbidden), "%s não usa %s" % [f, forbidden])


func test_no_new_exceptions_and_boot_untouched(t) -> void:
	var t10 = preload("res://tests/integration/test_dev003_t10_scope.gd").new()
	for f: String in SCREEN_FILES:
		t.is_false(t10.call("is_composition_exempt", f), "%s sem exceção de composição" % f)
		t.eq(t10.call("ui_component_problems", f, FileAccess.get_file_as_string(f)), [], "%s segue as regras de componente de UI" % f)
	var boot := FileAccess.get_file_as_string("res://ui/boot/boot.tscn") + FileAccess.get_file_as_string("res://project.godot")
	t.is_false(boot.contains("team_creation"), "tela fora do boot e do projeto (sem menu global)")
	t.eq(_files("res://ui/composition"), Array(t10.AUTHORIZED_COMPOSITION_FILES), "composição só com os arquivos autorizados (DEV-007)")
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://tests/") or path.begins_with("res://tools/") or path.begins_with(SCREEN_DIR) \
				or path in ["res://ui/composition/screen_factory.gd", "res://ui/composition/career_flow.gd"]:
			continue
		t.is_false((sources[path] as String).contains("team_creation_screen"), "%s não abre a tela (só a fábrica de telas e, para o tipo, o fluxo da carreira)" % path)


func test_preview_outside_runtime_and_data_untouched(t) -> void:
	t.is_true(FileAccess.file_exists("res://tests/fixtures/team_creation_preview/team_creation_preview.tscn"), "prévia em tests/")
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	for section in ["preset.0", "preset.1"]:
		t.eq(cfg.get_value(section, "exclude_filter"), "docs/*, tests/*, tools/*, .github/*, data/catalogs/v1/*", "%s exclui tests/ e tools/ do APK" % section)
	t.is_false(DirAccess.dir_exists_absolute("res://ui/screens/team_creation/preview"), "nenhuma prévia dentro do runtime")
	var reader = preload("res://persistence/catalogs/catalog_file_reader.gd").open_default().value
	var total := 0
	for id: String in reader.catalog_ids():
		total += reader.read_catalog(id).value["payload"]["items"].size()
	t.eq(total, 354, "registros oficiais")
