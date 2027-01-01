extends RefCounted
## T11 — regressão de escopo e segurança: cena DEV-001 intacta, sem autoloads,
## addons, rede ou segredos; presets Android preservados; camadas futuras sem
## código de negócio.

const BOOT_SCENE := "res://ui/boot/boot.tscn"
const EXPECTED_STATUS := "Motorsport Empire — DEV-001 / Fundação em desenvolvimento"


func test_boot_scene_unchanged(t) -> void:
	var packed: PackedScene = load(BOOT_SCENE)
	var root: Node = packed.instantiate()
	var names: Array[String] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		names.append(n.name)
		for c in n.get_children():
			stack.append(c)
	names.sort()
	t.eq(names, ["Background", "Boot", "Center", "StatusLabel"] as Array[String], "nós da cena DEV-001")
	t.eq((root.get_node("Center/StatusLabel") as Label).text, EXPECTED_STATUS, "texto de estado")
	root.free()


func test_no_autoloads_or_addons(t) -> void:
	var autoloads := 0
	for p in ProjectSettings.get_property_list():
		if (p["name"] as String).begins_with("autoload/"):
			autoloads += 1
	t.eq(autoloads, 0, "nenhum autoload global")
	t.is_false(DirAccess.dir_exists_absolute("res://addons"), "nenhum addon")


func test_android_presets_preserved(t) -> void:
	var cfg := ConfigFile.new()
	t.eq(cfg.load("res://export_presets.cfg"), OK, "presets carregam")
	t.eq(cfg.get_value("preset.0", "name"), "Android Debug (Gradle, API 29)", "preset de referência")
	t.eq(cfg.get_value("preset.0.options", "gradle_build/use_gradle_build"), true, "Gradle ativo")
	t.eq(cfg.get_value("preset.0.options", "gradle_build/min_sdk"), "33", "min SDK 33 (D04-R, decisão de 20/12/2026)")
	t.eq(cfg.get_value("preset.1", "name"), "Android Debug (template, teste rapido)", "preset interno")
	for section in ["preset.0.options", "preset.1.options"]:
		t.eq(cfg.get_value(section, "architectures/arm64-v8a"), true, "%s arm64" % section)
		for key in cfg.get_section_keys(section):
			if key.begins_with("permissions/"):
				t.eq(cfg.get_value(section, key), false, "%s %s desativada" % [section, key])
			if key.contains("password") or key.contains("keystore"):
				t.eq(str(cfg.get_value(section, key)), "", "%s %s sem segredo" % [section, key])


func test_no_network_or_secrets_in_sources(t) -> void:
	var net := RegEx.create_from_string("\\b(HTTPRequest|HTTPClient|WebSocketPeer|StreamPeerTCP|PacketPeerUDP|ENetMultiplayerPeer|Firebase)\\b")
	var secret := RegEx.create_from_string("(BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16})")
	var files := _runtime_files("res://")
	t.is_true(files.size() > 0, "arquivos de runtime analisados: %d" % files.size())
	var hits: Array[String] = []
	for f in files:
		var src := FileAccess.get_file_as_string(f)
		if net.search(src) != null or secret.search(src) != null:
			hits.append(f)
	t.eq(hits, [] as Array[String], "sem rede/segredos no runtime")


## Módulos de produção entregues, em lista exata (DEV-013 a DEV-025A).
const MODULES_ALLOWED: Array[String] = [
	"res://modules/README.md",
	"res://modules/academy/academy_module.gd",
	"res://modules/academy/academy_queries.gd",
	"res://modules/calendar/calendar_module.gd",
	"res://modules/commercial/commercial_module.gd",
	"res://modules/economy/cashflow/cashflow_queries.gd",
	"res://modules/economy/credit/credit_handlers.gd",
	"res://modules/economy/economy_module.gd",
	"res://modules/facilities/facilities_module.gd",
	"res://modules/facilities/facilities_queries.gd",
	"res://modules/market/market_module.gd",
	"res://modules/market/market_queries.gd",
	"res://modules/people/people_module.gd",
	"res://modules/people/people_queries.gd",
	"res://modules/rivals/rivals_module.gd",
	"res://modules/rivals/rivals_queries.gd",
]

## Exceções autorizadas pelo DEV-004 §1–2, em allowlist exata: catálogos JSON
## em data/catalogs/ (v1 histórica e v2 vigente, DEV-012) e o adaptador de leitura em persistence/catalogs/
## (sem saves). Qualquer outro arquivo nessas pastas reprova.
const DEV004_ALLOWED: Dictionary = {
	"res://data": [
		"res://data/README.md",
		"res://data/catalogs/v1/career_defaults.json",
		"res://data/catalogs/v1/categories.json",
		"res://data/catalogs/v1/countries.json",
		"res://data/catalogs/v1/facilities.json",
		"res://data/catalogs/v1/facility_levels.json",
		"res://data/catalogs/v1/identity_symbols.json",
		"res://data/catalogs/v1/investor_profiles.json",
		"res://data/catalogs/v1/investors.json",
		"res://data/catalogs/v1/livery_templates.json",
		"res://data/catalogs/v1/manifest.json",
		"res://data/catalogs/v2/academy.json",
		"res://data/catalogs/v2/career_defaults.json",
		"res://data/catalogs/v2/categories.json",
		"res://data/catalogs/v2/commercial_references.json",
		"res://data/catalogs/v2/contract_rules.json",
		"res://data/catalogs/v2/cost_cap_scope.json",
		"res://data/catalogs/v2/countries.json",
		"res://data/catalogs/v2/credit.json",
		"res://data/catalogs/v2/driver_attributes.json",
		"res://data/catalogs/v2/driver_development.json",
		"res://data/catalogs/v2/driver_salary_bands.json",
		"res://data/catalogs/v2/facilities.json",
		"res://data/catalogs/v2/facility_capacities.json",
		"res://data/catalogs/v2/facility_levels.json",
		"res://data/catalogs/v2/facility_policy.json",
		"res://data/catalogs/v2/identity_symbols.json",
		"res://data/catalogs/v2/inflation.json",
		"res://data/catalogs/v2/investor_profile_eligibility.json",
		"res://data/catalogs/v2/investor_profiles.json",
		"res://data/catalogs/v2/investor_settlement.json",
		"res://data/catalogs/v2/investors.json",
		"res://data/catalogs/v2/livery_templates.json",
		"res://data/catalogs/v2/management_profiles.json",
		"res://data/catalogs/v2/manifest.json",
		"res://data/catalogs/v2/market_rules.json",
		"res://data/catalogs/v2/person_names.json",
		"res://data/catalogs/v2/promotion_rules.json",
		"res://data/catalogs/v2/race_economy.json",
		"res://data/catalogs/v2/reputation.json",
		"res://data/catalogs/v2/rival_teams.json",
		"res://data/catalogs/v2/rival_world_rules.json",
		"res://data/catalogs/v2/rival_decision_rules.json",
		"res://data/catalogs/v2/sponsor_sectors.json",
		"res://data/catalogs/v2/sponsor_slots.json",
		"res://data/catalogs/v2/sponsors.json",
		"res://data/catalogs/v2/staff_functions.json",
		"res://data/catalogs/v2/staff_salary_references.json",
	],
	"res://persistence": [
		"res://persistence/README.md",
		"res://persistence/catalogs/catalog_file_reader.gd",
		"res://persistence/catalogs/catalog_manifest.gd",
		"res://persistence/catalogs/res_catalog_source.gd",
		"res://persistence/catalogs/strict_json_parser.gd",
		# DEV-008: saves locais (codec, formato físico, FS e serviço de slots).
		"res://persistence/saves/local_save_fs.gd",
		"res://persistence/saves/local_slot_store.gd",
		"res://persistence/saves/plain_codec.gd",
		"res://persistence/saves/save_file_format.gd",
		# DEV-026A §3: codificador do formato 2.
		"res://persistence/saves/native_codec.gd",
		# DEV-009: arquivo de preferências do aplicativo.
		"res://persistence/preferences/preferences_store.gd",
	],
	# DEV-009 §3: tabelas de texto PT-BR/EN (só dados, sem lógica); DEV-027A §4.3:
	# fragmentos por módulo, também só dados.
	"res://localization": [
		"res://localization/README.md",
		"res://localization/en.gd",
		"res://localization/modules/README.md",
		"res://localization/modules/academy/en.gd",
		"res://localization/modules/academy/pt_br.gd",
		"res://localization/modules/calendar/en.gd",
		"res://localization/modules/calendar/pt_br.gd",
		"res://localization/modules/commercial/en.gd",
		"res://localization/modules/commercial/pt_br.gd",
		"res://localization/modules/company/en.gd",
		"res://localization/modules/company/pt_br.gd",
		"res://localization/modules/economy/en.gd",
		"res://localization/modules/economy/pt_br.gd",
		"res://localization/modules/facilities/en.gd",
		"res://localization/modules/facilities/pt_br.gd",
		"res://localization/modules/home/en.gd",
		"res://localization/modules/home/pt_br.gd",
		"res://localization/modules/market/en.gd",
		"res://localization/modules/market/pt_br.gd",
		"res://localization/modules/people/en.gd",
		"res://localization/modules/people/pt_br.gd",
		"res://localization/pt_br.gd",
	],
}


func test_future_layers_have_no_business_code(t) -> void:
	t.eq(_all_files("res://assets"), ["res://assets/README.md"] as Array[String], "assets contém apenas README")
	t.eq(_all_files("res://modules"), MODULES_ALLOWED, "modules contém apenas a allowlist das entregas")
	for d: String in DEV004_ALLOWED:
		var expected: Array[String] = []
		expected.assign(DEV004_ALLOWED[d])
		expected.sort()
		t.eq(_all_files(d), expected, "%s contém apenas a allowlist do DEV-004" % d)


func _runtime_files(root: String) -> Array[String]:
	var out: Array[String] = []
	for d in ["core", "simulation", "modules", "persistence", "ui", "data", "localization", "assets"]:
		for f in _all_files(root.path_join(d)):
			if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".json") or f.ends_with(".cfg"):
				out.append(f)
	out.append("res://project.godot")
	return out


func _all_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if not f.ends_with(".uid") and not f.ends_with(".import"):
			out.append(dir_path.path_join(f))
	for sub in dir.get_directories():
		out.append_array(_all_files(dir_path.path_join(sub)))
	out.sort()
	return out
