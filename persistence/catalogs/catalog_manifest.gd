extends RefCounted
## Manifest dos catálogos (data/catalogs/v2/manifest.json) e allowlist de
## arquivos (DEV-004 §2). Os arquivos lidos são exclusivamente os desta tabela:
## nenhum caminho é derivado de ID recebido de fora, e o manifest precisa
## coincidir exatamente com ela.
##
## Formato lógico do payload do manifest (envelope schemaVersion 1):
##   {"catalogVersion": "2.1.0", "entries": [{"catalogId", "file", "schemaVersion"}]}
## O manifest não se registra a si mesmo.

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")

const MANIFEST_FILE := "manifest.json"
const RELATIVE_ROOT := "data/catalogs/v2"

## Allowlist fixa: catalogId -> nome do arquivo em data/catalogs/v2/.
const CATALOG_FILES: Dictionary = {
	"catalog:categories": "categories.json",
	"catalog:countries": "countries.json",
	"catalog:investor_profiles": "investor_profiles.json",
	"catalog:investors": "investors.json",
	"catalog:facilities": "facilities.json",
	"catalog:facility_levels": "facility_levels.json",
	"catalog:identity_symbols": "identity_symbols.json",
	"catalog:livery_templates": "livery_templates.json",
	"catalog:career_defaults": "career_defaults.json",
	"catalog:sponsor_slots": "sponsor_slots.json",
	"catalog:commercial_references": "commercial_references.json",
	"catalog:race_economy": "race_economy.json",
	"catalog:investor_settlement": "investor_settlement.json",
	"catalog:reputation": "reputation.json",
	"catalog:investor_profile_eligibility": "investor_profile_eligibility.json",
	"catalog:inflation": "inflation.json",
	"catalog:credit": "credit.json",
	"catalog:cost_cap_scope": "cost_cap_scope.json",
	"catalog:facility_policy": "facility_policy.json",
	"catalog:facility_capacities": "facility_capacities.json",
	"catalog:staff_functions": "staff_functions.json",
	"catalog:staff_salary_references": "staff_salary_references.json",
	"catalog:driver_attributes": "driver_attributes.json",
	"catalog:driver_salary_bands": "driver_salary_bands.json",
	"catalog:driver_development": "driver_development.json",
	"catalog:contract_rules": "contract_rules.json",
	"catalog:academy": "academy.json",
	"catalog:promotion_rules": "promotion_rules.json",
	"catalog:sponsor_sectors": "sponsor_sectors.json",
	"catalog:sponsors": "sponsors.json",
	"catalog:market_rules": "market_rules.json",
	"catalog:person_names": "person_names.json",
	"catalog:management_profiles": "management_profiles.json",
	"catalog:rival_teams": "rival_teams.json",
	"catalog:rival_world_rules": "rival_world_rules.json",
	"catalog:rival_decision_rules": "rival_decision_rules.json",
}

const MAX_SCHEMA_VERSION := 1000000

static var _semver: RegEx = RegEx.create_from_string("\\A(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})\\z")


## Caminho relativo à raiz do projeto, usado nos diagnósticos.
static func relative_path(file_name: String) -> String:
	return RELATIVE_ROOT.path_join(file_name)


## Todos os nomes de arquivo que podem ser lidos (manifest + catálogos).
static func allowed_files() -> Array[String]:
	var out: Array[String] = [MANIFEST_FILE]
	for id in CatalogSchema.CATALOG_IDS:
		out.append(CATALOG_FILES[id])
	return out


## Motivo de rejeição de um nome de arquivo vindo do manifest ("" se aceito).
static func check_file_name(name: Variant) -> String:
	if typeof(name) != TYPE_STRING:
		return "file_not_string"
	var s: String = name
	if s.is_empty():
		return "empty_file_name"
	if s.contains("://") or s.begins_with("res:") or s.begins_with("user:"):
		return "url_scheme_not_allowed"
	if s.begins_with("/") or (s.length() >= 2 and s[1] == ":"):
		return "absolute_path"
	if s.contains("\\"):
		return "backslash_not_allowed"
	if s.contains(".."):
		return "parent_traversal"
	if s.contains("/"):
		return "subdirectory_not_allowed"
	if not s.ends_with(".json"):
		return "wrong_extension"
	if s == MANIFEST_FILE:
		return "manifest_self_reference"
	if not CATALOG_FILES.values().has(s):
		return "file_not_allowlisted"
	return ""


## Valida o payload do manifest. Sucesso: {"catalogVersion": String,
## "entries": {catalogId: {"file": String, "schemaVersion": int}}}.
static func decode(payload: Variant) -> Result:
	if typeof(payload) != TYPE_DICTIONARY:
		return _err("payload_not_object", "", "payload")
	var p: Dictionary = payload
	if not CatalogSchema.has_only_string_keys(p):
		return _err("key_not_string", "", "payload")
	for key in p.keys():
		if key != "catalogVersion" and key != "entries":
			return _err("unexpected_field", "", "payload")
	if not p.has("catalogVersion") or not p.has("entries"):
		return _err("missing_field", "", "payload")
	if typeof(p["catalogVersion"]) != TYPE_STRING or _semver.search(p["catalogVersion"]) == null:
		return _err("invalid_catalog_version", "", "payload.catalogVersion")
	if typeof(p["entries"]) != TYPE_ARRAY:
		return _err("entries_not_array", "", "payload.entries")
	var entries: Array = p["entries"]
	var out: Dictionary = {}
	var files_seen: Dictionary = {}
	for i in entries.size():
		var path := "payload.entries[%d]" % i
		if typeof(entries[i]) != TYPE_DICTIONARY:
			return _err("entry_not_object", "", path)
		var e: Dictionary = entries[i]
		if not CatalogSchema.has_only_string_keys(e):
			return _err("key_not_string", "", path)
		if e.size() != 3 or not e.has("catalogId") or not e.has("file") or not e.has("schemaVersion"):
			return _err("entry_fields", "", path)
		var id: Variant = e["catalogId"]
		if typeof(id) != TYPE_STRING or not CatalogSchema.is_known_catalog(id):
			return _err("unknown_catalog", "", path + ".catalogId")
		if out.has(id):
			return _err("duplicate_entry", id, path + ".catalogId")
		var file_problem := check_file_name(e["file"])
		if file_problem != "":
			return _err(file_problem, id, path + ".file")
		if e["file"] != CATALOG_FILES[id]:
			return _err("file_mismatch", id, path + ".file")
		if files_seen.has(e["file"]):
			return _err("duplicate_file", id, path + ".file")
		files_seen[e["file"]] = true
		var version: Variant = e["schemaVersion"]
		if typeof(version) != TYPE_INT or version < 1 or version > MAX_SCHEMA_VERSION:
			return _err("invalid_schema_version", id, path + ".schemaVersion")
		out[id] = {"file": e["file"], "schemaVersion": version}
	for id in CatalogSchema.CATALOG_IDS:
		if not out.has(id):
			return _err("missing_entry", id, "payload.entries")
	return Result.success({"catalogVersion": p["catalogVersion"], "entries": out})


static func _err(reason: String, catalog_id: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {
		"reason": reason, "catalogId": catalog_id, "recordId": "", "field": field,
		"file": relative_path(MANIFEST_FILE),
	})
