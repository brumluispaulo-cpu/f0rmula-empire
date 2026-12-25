extends RefCounted
## DEV-012 T11, T13 e T16 — nenhum código de produção usa registro dormente
## nem lê a v1; lista do verificador do PCK igual à allowlist do leitor.

const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Manifest := preload("res://persistence/catalogs/catalog_manifest.gd")
const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Checker := preload("res://tools/dependency_checker.gd")
const PckCheck := preload("res://tools/pck_catalog_check.gd")

## Só quem define ou valida o formato pode citar os dados dormentes.
const DEFINITION_FILES := ["res://core/domain/catalogs/catalog_schema.gd", "res://core/domain/catalogs/catalog_set_validator.gd",
		"res://core/domain/catalogs/catalog_content_rules.gd", "res://persistence/catalogs/catalog_manifest.gd"]


static func _production() -> Dictionary:
	var all := Checker.collect_project_sources()
	var out := {}
	for path: String in all:
		if not (path.begins_with("res://tests/") or path.begins_with("res://tools/")):
			out[path] = all[path]
	return out


## Nomes que identificam dado dormente: catálogo (ID e constante), prefixo e
## campos exclusivos do registro dormente; nos aninhados, o nome do campo.
static func dormant_tokens() -> Array:
	var tokens := {}
	var active_fields := {}
	var reader = Reader.open_default().value
	var dormant: Array = []
	for id: String in S.CATALOG_IDS:
		for r: Dictionary in reader.read_catalog(id).value["payload"]["items"]:
			if r.get("status") == S.STATUS_DORMANT:
				dormant.append([id, r])
				continue
			for k: String in r:
				if typeof(r[k]) == TYPE_DICTIONARY and r[k].get("status") == S.STATUS_DORMANT:
					tokens[k] = true
				else:
					active_fields[k] = true
	for d: Array in dormant:
		var items: Array = reader.read_catalog(d[0]).value["payload"]["items"]
		if items.all(func(i: Dictionary) -> bool: return i.get("status") == S.STATUS_DORMANT):
			tokens[d[0]] = true
			tokens[(d[0] as String).trim_prefix("catalog:").to_upper()] = true
		tokens[d[1]["id"]] = true
		for k: String in d[1]:
			if not active_fields.has(k):
				tokens[k] = true
	return tokens.keys()


func test_no_production_reference_to_dormant_data(t) -> void:
	var tokens := dormant_tokens()
	for expected in ["catalog:race_economy", "RACE_ECONOMY", "racePrizeByPositionCents", "saleRecoveryBp", "cancelRecoveryBp",
			"retirementLikelyFromAge", "reputation_event:race_win", "poleBp", "requiresConstructorsTop"]:
		t.is_true(tokens.has(expected), "verificação cobre %s" % expected)
	t.is_false(tokens.has("paymentSplitBp"), "assinatura e parcelas ativas desde a DEV-015")
	var sources := _production()
	t.is_true(sources.size() > 60, "arquivos de produção: %d" % sources.size())
	var hits: Array = []
	for path: String in sources:
		if DEFINITION_FILES.has(path):
			continue
		var code := Checker.strip_comments(sources[path])
		for token: String in tokens:
			if RegEx.create_from_string("(?<![A-Za-z0-9_])" + token + "(?![A-Za-z0-9_])").search(code) != null:
				hits.append("%s: %s" % [path, token])
	t.eq(hits, [], "nenhum uso de dado dormente")


func test_production_never_reads_v1(t) -> void:
	var hits: Array = []
	var sources := _production()
	for path: String in sources:
		if Checker.strip_comments(sources[path]).contains("catalogs/v1"):
			hits.append(path)
	t.eq(hits, [], "nenhum caminho da v1 em código de produção")
	t.eq(Manifest.RELATIVE_ROOT, "data/catalogs/v2", "raiz do leitor")
	t.eq(Reader.open_default().value.catalog_version(), "2.1.0", "o leitor de produção publica a v2")


func test_pck_checker_lists(t) -> void:
	t.eq(PckCheck.CATALOG_FILES, Array(Manifest.allowed_files()), "lista do verificador igual à allowlist do leitor")
	var good: Array[String] = []
	for f: String in PckCheck.CATALOG_FILES:
		good.append("v2/" + f)
	t.eq(PckCheck.check_files(good), [] as Array[String], "conjunto aprovado")
	var missing := good.duplicate()
	missing.erase("v2/academy.json")
	t.eq(PckCheck.check_files(missing), ["catálogo ausente no PCK: v2/academy.json"] as Array[String], "ausente")
	for extra: String in ["v1/categories.json", "v2/tyres.json", "categories.json", "v3/manifest.json"]:
		var found := good.duplicate()
		found.append(extra)
		t.eq(PckCheck.check_files(found), ["catálogo não aprovado no PCK: " + extra] as Array[String], "extra %s" % extra)
	t.eq(PckCheck.check_files([] as Array[String]).size(), 31, "pacote sem catálogos")
