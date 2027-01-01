extends SceneTree
## Verificação de empacotamento dos catálogos (DEV-004 §2, T10; DEV-004-C04).
## Roda num projeto vazio temporário (criado por tools/verify_catalog_pck.sh),
## monta o PCK exportado e abre o leitor de produção a partir dele.
## Confere: em data/catalogs/, exatamente os arquivos do conjunto v2 aprovado
## (nenhum ausente, nenhum extra, nada da v1 — DEV-012 T16); leitor abre;
## versão de conteúdo 2.8.0; 355 registros; category:f3000.annualCostCapCents chega como TYPE_INT com
## valor exato 2500000000; cinco ofertas iniciais; testes, fixtures, tools e
## docs representativos ausentes do pacote (com controle positivo de que a
## mesma checagem enxerga scripts que devem estar presentes).
## Saída 0 = ok; 1 = falha. A última linha é sempre "[pck] RESULTADO: ...".
## Ferramenta de desenvolvimento: não faz parte do runtime nem do APK.

const CATALOG_ROOT := "res://data/catalogs"
const CATALOG_FILES := ["manifest.json",
		"categories.json", "countries.json", "investor_profiles.json", "investors.json", "facilities.json",
		"facility_levels.json", "identity_symbols.json", "livery_templates.json", "career_defaults.json",
		"sponsor_slots.json", "commercial_references.json", "race_economy.json", "investor_settlement.json",
		"reputation.json", "investor_profile_eligibility.json", "inflation.json", "credit.json",
		"cost_cap_scope.json", "facility_policy.json", "facility_capacities.json", "staff_functions.json",
		"staff_salary_references.json", "driver_attributes.json", "driver_salary_bands.json",
		"driver_development.json", "contract_rules.json", "academy.json", "promotion_rules.json",
		"sponsor_sectors.json", "sponsors.json", "market_rules.json", "person_names.json",
		"management_profiles.json", "rival_teams.json", "rival_world_rules.json", "rival_decision_rules.json"]
const MUST_BE_ABSENT := ["res://tests/run_tests.gd", "res://tests/fixtures/catalogs/memory_catalog_source.gd",
		"res://tests/fixtures/catalogs/catalog_cases.gd", "res://tests/unit/test_dev004_t04_strict_json.gd",
		"res://tools/pck_catalog_check.gd", "res://tools/validate_catalogs.gd", "res://tools/verify_catalog_pck.sh",
		"res://docs/CATALOGOS.md"]
const MUST_BE_PRESENT := ["res://persistence/catalogs/catalog_file_reader.gd", "res://core/domain/catalogs/catalog_schema.gd",
		# DEV-009: tabelas de texto e configurações exportadas com o aplicativo.
		"res://localization/pt_br.gd", "res://localization/en.gd", "res://ui/screens/settings/settings_screen.gd",
		"res://persistence/preferences/preferences_store.gd", "res://ui/composition/platform_effects.gd"]
const EXPECTED_VERSION := "2.8.0"
const EXPECTED_RECORDS := 355
const EXPECTED_CAP_CENTS := 2500000000
const EXPECTED_OFFERS := 5

## Só vira true na última linha de _check(). Um erro de execução no GDScript
## aborta a função corrente mas não o _initialize(): sem este marcador a
## checagem imprimiria SUCESSO com verificações puladas.
var _completed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		print("[pck] uso: -- <arquivo.pck>")
		print("[pck] RESULTADO: FALHA")
		quit(1)
		return
	var failures: Array[String] = []
	if not ProjectSettings.load_resource_pack(args[0], true):
		failures.append("PCK não montado")
	else:
		_check(failures)
		if not _completed:
			failures.append("checagem interrompida por erro de execução (verificações incompletas)")
	for f in failures:
		print("[pck] FALHA: ", f)
	print("[pck] RESULTADO: %s" % ("SUCESSO" if failures.is_empty() else "FALHA"))
	quit(0 if failures.is_empty() else 1)


## Um script exportado pode estar como texto (.gd) ou em tokens (.gdc).
func _packed(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + "c") \
			or FileAccess.file_exists(path.get_basename() + ".gdc") or ResourceLoader.exists(path)


## Confronta os arquivos empacotados em data/catalogs/ (caminhos relativos a
## ela) com a lista aprovada. Não confia no manifesto do pacote.
static func check_files(found: Array[String]) -> Array[String]:
	var out: Array[String] = []
	var expected := CATALOG_FILES.map(func(f: String) -> String: return "v2/" + f)
	for f: String in expected:
		if not found.has(f):
			out.append("catálogo ausente no PCK: " + f)
	for f in found:
		if not expected.has(f):
			out.append("catálogo não aprovado no PCK: " + f)
	return out


static func _list(dir_path: String, prefix: String = "") -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir_path):
		out.append(prefix + f)
	for d in DirAccess.get_directories_at(dir_path):
		out.append_array(_list(dir_path.path_join(d), prefix + d + "/"))
	return out


func _check(failures: Array[String]) -> void:
	failures.append_array(check_files(_list(CATALOG_ROOT)))
	for path: String in MUST_BE_PRESENT:
		if not _packed(path):
			failures.append("controle positivo: runtime ausente no PCK: " + path)
	for path: String in MUST_BE_ABSENT:
		if _packed(path):
			failures.append("arquivo de desenvolvimento incluído no PCK: " + path)
	var reader_script = load("res://persistence/catalogs/catalog_file_reader.gd")
	var r = reader_script.open_default() if reader_script != null else null
	if r == null or not r.is_ok:
		failures.append("leitor não abre a partir do PCK: %s" % (r.context if r != null else "script ausente"))
		_completed = true
		return
	var reader = r.value
	var total := 0
	for id: String in reader.catalog_ids():
		total += (reader.read_catalog(id).value["payload"]["items"] as Array).size()
	if reader.catalog_version() != EXPECTED_VERSION:
		failures.append("catalogVersion %s (esperado %s)" % [reader.catalog_version(), EXPECTED_VERSION])
	if total != EXPECTED_RECORDS:
		failures.append("contagem inesperada no PCK: %d" % total)
	var cat = reader.get_record("catalog:categories", "category:f3000")
	if not cat.is_ok:
		failures.append("category:f3000 ausente")
	else:
		var cap: Variant = cat.value["annualCostCapCents"]
		if typeof(cap) != TYPE_INT:
			failures.append("annualCostCapCents de category:f3000 com tipo %s (esperado TYPE_INT)" % type_string(typeof(cap)))
		elif cap != EXPECTED_CAP_CENTS:
			failures.append("annualCostCapCents de category:f3000 = %d (esperado %d)" % [cap, EXPECTED_CAP_CENTS])
		else:
			print("[pck] category:f3000.annualCostCapCents = %d (TYPE_INT)" % cap)
	var offers := 0
	for inv: Dictionary in reader.read_catalog("catalog:investors").value["payload"]["items"]:
		if inv["initialOfferProfileId"] != null:
			offers += 1
	if offers != EXPECTED_OFFERS:
		failures.append("ofertas iniciais = %d (esperado %d)" % [offers, EXPECTED_OFFERS])
	print("[pck] leitor a partir do PCK: catalogVersion %s, %d registros, %d ofertas iniciais" % [reader.catalog_version(), total, offers])
	_completed = true
