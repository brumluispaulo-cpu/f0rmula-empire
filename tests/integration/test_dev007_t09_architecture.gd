extends RefCounted
## DEV-007 T09 — arquitetura e exportação: boot real, diagnóstico DEV-001
## preservado, novas telas só com ui/contratos/aplicação, entropia restrita à
## composição, nenhuma E/S de salvamento ou rede no runtime, núcleo só com a
## consulta nova, exceções por arquivo exato e negativos do verificador.

const Checker := preload("res://tools/dependency_checker.gd")
const T10 := preload("res://tests/integration/test_dev003_t10_scope.gd")
const H := preload("res://core/application/career/career_handlers.gd")

const NEW_UI_FILES := [
	"res://ui/navigation/app_router.gd",
	"res://ui/screens/app_text.gd",
	"res://ui/screens/credits/credits_screen.gd",
	"res://ui/screens/main_menu/main_menu_screen.gd",
	"res://ui/screens/manager_home/manager_home_screen.gd",
]
const ENTROPY_FILE := "res://ui/composition/os_entropy_source.gd"
const ROOT_FILE := "res://ui/composition/app_root.gd"
const SAVE_ROOT_FILE := "res://persistence/saves/local_slot_store.gd"
## DEV-009: raiz de produção do arquivo de preferências (separada dos saves).
const PREFS_ROOT_FILE := "res://persistence/preferences/preferences_store.gd"


func _runtime(sources: Dictionary) -> Array:
	return sources.keys().filter(func(p: String) -> bool:
		return not (p.begins_with("res://tests/") or p.begins_with("res://tools/")))


func test_layers_and_new_screens(t) -> void:
	var sources := Checker.collect_project_sources()
	t.eq(Checker.check(sources), [] as Array[String], "verificador sem violações")
	for f: String in NEW_UI_FILES:
		t.eq(Checker.layer_of(f), "ui", "%s na camada ui" % f)
		t.is_false(T10.is_composition_exempt(f), "%s sem exceção de composição" % f)
		t.eq(T10.ui_component_problems(f, sources[f]), [] as Array[String], "%s segue as regras de UI" % f)
		var code := Checker.strip_comments(sources[f])
		for forbidden in ["persistence", "simulation/", "core/domain", "ui/composition", "FileAccess", "DirAccess",
				"ResourceSaver", "user://", "HTTP", "randi", "randf", "Crypto", "Time.", "_process("]:
			t.is_false(code.contains(forbidden), "%s não usa %s" % [f, forbidden])


func test_entropy_and_io_restricted(t) -> void:
	var sources := Checker.collect_project_sources()
	for p: String in _runtime(sources):
		var code := Checker.strip_comments(sources[p])
		if p != ENTROPY_FILE:
			t.is_false(code.contains("Crypto") or code.contains("generate_random_bytes"), "%s sem fonte de entropia" % p)
		var io_list := ["ResourceSaver", "HTTPRequest", "HTTPClient", "StreamPeerTCP", "WebSocketPeer", "OS.shell_open"]
		if p != SAVE_ROOT_FILE and p != PREFS_ROOT_FILE:
			io_list.append("user://")  # DEV-008/009: só as raízes de produção dos saves e das preferências
		for io in io_list:
			t.is_false(code.contains(io), "%s sem %s (nenhum salvamento ou rede)" % [p, io])
		if p.begins_with("res://ui/"):
			t.is_false(code.contains("randi(") or code.contains("randf(") or code.contains("RandomNumberGenerator"), "%s sem aleatoriedade global" % p)
	for p: String in _runtime(sources):
		var refs: Array = Checker.references(sources[p])
		for dep in [ENTROPY_FILE, "res://ui/composition/career_identity_generator.gd", "res://ui/composition/career_composition.gd"]:
			if refs.has(dep):
				t.is_true(p == ROOT_FILE or T10.is_composition_exempt(p), "%s só usado pela composição (%s)" % [dep, p])


func test_core_only_gains_the_overview_query(t) -> void:
	var src := FileAccess.get_file_as_string("res://core/application/career/career_handlers.gd")
	var commands := []
	var rx := RegEx.create_from_string("register_command\\((\\w+)")
	for m in rx.search_all(src):
		commands.append(m.get_string(1))
	t.eq(commands, ["CMD_SET_DRAFT", "CMD_CLEAR_DRAFT", "CMD_CONFIRM_CREATION"], "nenhum comando novo")
	t.eq(H.QRY_GET_OVERVIEW, "career:get_overview", "consulta nova")
	t.is_true(src.contains("register_query(QRY_GET_OVERVIEW"), "consulta registrada")
	# DEV-027A §4.4: a consulta de nomes é a única acrescentada desde então.
	t.eq(H.QUERY_TYPES, ["career:get_state", "career:get_creation_options", "career:get_creation_quote",
			"career:get_overview", "career:get_catalog_names"] as Array[String], "consultas conhecidas")


func test_boot_scenes_and_export(t) -> void:
	t.eq(ProjectSettings.get_setting("application/run/main_scene"), "res://ui/composition/app_root.tscn", "boot real")
	t.is_true(T10.is_composition_exempt("res://ui/composition/app_root.tscn"), "cena raiz é exceção exata")
	var boot := FileAccess.get_file_as_string("res://ui/boot/boot.gd")
	t.is_true(boot.contains("DEV-001 / Fundação em desenvolvimento"), "diagnóstico DEV-001 preservado")
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	for section in ["preset.0", "preset.1"]:
		t.eq(cfg.get_value(section, "exclude_filter"), "docs/*, tests/*, tools/*, .github/*, data/catalogs/v1/*", "%s: testes fora do APK" % section)
	var project := FileAccess.get_file_as_string("res://project.godot")
	t.is_false(project.contains("autoload") or project.contains("quit_on_go_back") or project.contains("auto_accept_quit"),
			"project.godot só mudou a cena principal")


func test_checker_negatives(t) -> void:
	var R := "res://"
	var rogue_ui := "extends Control\nconst C := preload(\"%sui/composition/career_composition.gd\")\nconst D := preload(\"%score/domain/career/career_state.gd\")\n" % [R, R]
	var problems := T10.ui_component_problems(R + "ui/screens/main_menu/rogue.gd", rogue_ui)
	t.eq(problems.size(), 1, "tela importando domínio é reprovada: %s" % [problems])
	var violations := Checker.check({R + "ui/screens/main_menu/rogue.gd": rogue_ui,
			R + "ui/composition/career_composition.gd": "extends RefCounted\n",
			R + "core/domain/career/career_state.gd": "extends RefCounted\n"})
	t.is_true(violations.any(func(v: String) -> bool: return v.contains("ui/composition")), "tela importando a composição é reprovada pelo verificador: %s" % [violations])
	t.is_false(T10.is_composition_exempt(R + "ui/composition/app_root_copy.gd"), "exceção não vale para outro arquivo da pasta")
	t.is_false(T10.is_composition_exempt(R + "ui/screens/app_root.gd"), "exceção não vale por nome de arquivo")
	var bad := {R + "core/application/x.gd": "extends RefCounted\nfunc f():\n\treturn randi()\n"}
	t.is_true(Checker.check(bad).size() >= 1, "aleatoriedade global no núcleo continua proibida")
	var ui_bad := {R + "ui/screens/x.gd": "extends Control\nconst P := preload(\"%spersistence/catalogs/catalog_file_reader.gd\")\n" % R,
			R + "persistence/catalogs/catalog_file_reader.gd": "extends RefCounted\n"}
	t.is_true(Checker.check(ui_bad).size() >= 1, "UI importando persistência continua proibida")
