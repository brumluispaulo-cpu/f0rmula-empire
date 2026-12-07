extends RefCounted
## Esquemas dos nove catálogos do DEV-004 (schemaVersion 1) e decodificação
## estrutural de um payload já decodificado do JSON. Puro: sem IO, JSON, Node,
## relógio ou aleatoriedade.
##
## Entrada: payload {"catalogId": String, "items": Array} vindo do decodificador
## estrito (valores Dictionary/Array/String/int/bool/null).
## Saída: payload lógico normalizado (cópia nova): campos `*Cents` passam de
## string decimal canônica para int64 (centavos); os demais tipos já chegam
## no tipo lógico. Nada é auto-preenchido, truncado, arredondado nem ignorado:
## campo ausente, campo extra, tipo errado ou valor fora da faixa reprovam o
## catálogo inteiro.
## Erros: Result INVALID_STATE com {"reason", "catalogId", "recordId", "field"}.
## Os valores rejeitados não são copiados para o diagnóstico.
##
## As faixas numéricas abaixo são limites técnicos de validação (não regras de
## negócio). Os valores de conteúdo aprovados ficam nos arquivos de dados e nos
## testes golden, não aqui. Ver docs/CATALOGOS.md.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Money := preload("res://core/domain/values/money.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

const SCHEMA_VERSION := 1
const SUPPORTED_VERSIONS: Array[int] = [1]

const MAX_SAFE_INTEGER := 9007199254740991  # 2^53 - 1
const MAX_NAME_LENGTH := 160
const MAX_ITEMS := 10000
const MAX_ORDER := 10000

const CATEGORIES := "catalog:categories"
const COUNTRIES := "catalog:countries"
const INVESTOR_PROFILES := "catalog:investor_profiles"
const INVESTORS := "catalog:investors"
const FACILITIES := "catalog:facilities"
const FACILITY_LEVELS := "catalog:facility_levels"
const IDENTITY_SYMBOLS := "catalog:identity_symbols"
const LIVERY_TEMPLATES := "catalog:livery_templates"
const CAREER_DEFAULTS := "catalog:career_defaults"

## Ordem canônica dos nove catálogos (DEV-004 §2).
const CATALOG_IDS: Array[String] = [
	CATEGORIES, COUNTRIES, INVESTOR_PROFILES, INVESTORS, FACILITIES,
	FACILITY_LEVELS, IDENTITY_SYMBOLS, LIVERY_TEMPLATES, CAREER_DEFAULTS,
]

const COLOR_SLOTS: Array[String] = ["primary", "secondary"]
const GEOMETRY_KEYS: Array[String] = ["chevron", "diamond", "hexagon", "orbit", "wing", "bolt", "shield", "apex"]
const PATTERN_KEYS: Array[String] = ["solid", "stripe", "diagonal", "split"]

const _NAME := {"type": "name"}
const _ORDER := {"type": "int", "min": 1, "max": MAX_ORDER}

## Esquema por catálogo: prefixo do ID dos registros, campos exatos, campos
## únicos dentro do catálogo e contagem de registros permitida.
const SCHEMAS: Dictionary = {
	CATEGORIES: {
		"prefix": "category",
		"unique": ["order", "tier"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"tier": {"type": "int", "min": 1, "max": 100},
			"gridSize": {"type": "int", "min": 1, "max": 1000},
			"titularSlotsPerTeam": {"type": "int", "min": 1, "max": 100},
			"reserveSlotsPerTeam": {"type": "int", "min": 0, "max": 100},
			"carsPerTeam": {"type": "int", "min": 1, "max": 100},
			"racesPerSeason": {"type": "int", "min": 1, "max": 1000},
			"minimumCoreFacilityLevel": {"type": "int", "min": 1, "max": 100},
			"annualCostCapCents": {"type": "money", "positive": true},
			"entryCategory": {"type": "bool"},
		},
	},
	COUNTRIES: {
		"prefix": "country",
		"unique": ["order", "isoAlpha2"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"isoAlpha2": {"type": "iso_alpha2"},
		},
	},
	INVESTOR_PROFILES: {
		"prefix": "investor_profile",
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"categoryReferences": {
				"type": "object_array", "min_items": 1, "max_items": 100,
				"fields": {
					"categoryId": {"type": "ref", "prefix": "category", "nullable": false},
					"capitalCents": {"type": "money", "positive": true},
					"targetConstructorsPosition": {"type": "int", "min": 1, "max": 1000},
				},
			},
		},
	},
	INVESTORS: {
		"prefix": "investor",
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"initialOfferProfileId": {"type": "ref", "prefix": "investor_profile", "nullable": true},
		},
	},
	FACILITIES: {
		"prefix": "facility",
		"unique": ["order"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"maxLevel": {"type": "int", "min": 1, "max": 100},
			"mandatoryCore": {"type": "bool"},
			"baseBuildCents": {"type": "money", "positive": true},
			"baseMonthlyMaintenanceCents": {"type": "money", "positive": true},
		},
	},
	FACILITY_LEVELS: {
		"prefix": "facility_level",
		"unique": ["level"],
		"fields": {
			"id": {"type": "id"},
			"level": {"type": "int", "min": 1, "max": 100},
			"incrementalBuildPercent": {"type": "int", "min": 1, "max": 100000},
			"buildDays": {"type": "int", "min": 1, "max": 100000},
		},
	},
	IDENTITY_SYMBOLS: {
		"prefix": "symbol",
		"unique": ["order", "geometryKey"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"geometryKey": {"type": "enum", "values": GEOMETRY_KEYS},
			"colorSlots": {"type": "color_slots"},
		},
	},
	LIVERY_TEMPLATES: {
		"prefix": "livery",
		"unique": ["order", "patternKey"],
		"fields": {
			"id": {"type": "id"},
			"order": _ORDER,
			"namePtBr": _NAME,
			"nameEn": _NAME,
			"patternKey": {"type": "enum", "values": PATTERN_KEYS},
			"colorSlots": {"type": "color_slots"},
		},
	},
	CAREER_DEFAULTS: {
		"prefix": "career_defaults",
		"exact_items": 1,
		"unique": [],
		"fields": {
			"id": {"type": "id"},
			"entryCategoryId": {"type": "ref", "prefix": "category", "nullable": false},
			"initialSeason": {"type": "int", "min": 1, "max": 1000000},
			"startMonth": {"type": "int", "min": 1, "max": 12},
			"startDay": {"type": "int", "min": 1, "max": 31},
			"initialReputation": {"type": "int", "min": 0, "max": 100},
		},
	},
}

## Dias por mês sem ano civil (DEV-004 §4.7 não define ano): fevereiro com 28.
const _DAYS_IN_MONTH: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

static var _slug_pattern: RegEx = RegEx.create_from_string("\\A[a-z0-9][a-z0-9_]*\\z")
static var _iso_pattern: RegEx = RegEx.create_from_string("\\A[A-Z]{2}\\z")


static func is_known_catalog(catalog_id: String) -> bool:
	return SCHEMAS.has(catalog_id)


## Prefixo de namespace dos registros de um catálogo ("" se desconhecido).
static func record_prefix(catalog_id: String) -> String:
	return SCHEMAS[catalog_id]["prefix"] if SCHEMAS.has(catalog_id) else ""


## Valida o formato de ID de registro: StableId com exatamente um namespace,
## igual ao prefixo esperado, e slug em minúsculas ([a-z0-9_]).
static func check_record_id(id: Variant, prefix: String) -> String:
	if not StableId.is_valid(id):
		return "invalid_id"
	var s: String = id
	var parts := s.split(":")
	if parts.size() != 2 or parts[0] != prefix:
		return "wrong_id_prefix"
	if _slug_pattern.search(parts[1]) == null:
		return "invalid_id_slug"
	return ""


## true se todas as chaves de `d` são String (TYPE_STRING). StringName e int
## são rejeitados sem coerção: no Godot 4.7 `&"a" == "a"` e o Dictionary trata
## as duas formas como a mesma chave, então comparar não basta (DEV-004-C03).
static func has_only_string_keys(d: Dictionary) -> bool:
	for key in d.keys():
		if typeof(key) != TYPE_STRING:
			return false
	return true


## Decodifica e valida o payload de um catálogo. Não altera a entrada.
static func decode_payload(catalog_id: String, payload: Variant) -> Result:
	if not SCHEMAS.has(catalog_id):
		return _err("unknown_catalog", catalog_id, "", "")
	if typeof(payload) != TYPE_DICTIONARY:
		return _err("payload_not_object", catalog_id, "", "payload")
	var p: Dictionary = payload
	if not has_only_string_keys(p):
		return _err("key_not_string", catalog_id, "", "payload")
	for key in p.keys():
		if key != "catalogId" and key != "items":
			return _err("unexpected_field", catalog_id, "", "payload.%s" % _safe_key(key))
	if not p.has("catalogId") or not p.has("items"):
		return _err("missing_field", catalog_id, "", "payload")
	if typeof(p["catalogId"]) != TYPE_STRING or p["catalogId"] != catalog_id:
		return _err("catalog_id_mismatch", catalog_id, "", "payload.catalogId")
	if typeof(p["items"]) != TYPE_ARRAY:
		return _err("items_not_array", catalog_id, "", "payload.items")
	var schema: Dictionary = SCHEMAS[catalog_id]
	var items: Array = p["items"]
	if schema.has("exact_items") and items.size() != int(schema["exact_items"]):
		return _err("wrong_item_count", catalog_id, "", "payload.items")
	if items.is_empty():
		return _err("empty_catalog", catalog_id, "", "payload.items")
	if items.size() > MAX_ITEMS:
		return _err("too_many_items", catalog_id, "", "payload.items")
	var out_items: Array = []
	var seen: Dictionary = {}
	for i in items.size():
		var path := "payload.items[%d]" % i
		var decoded := _decode_object(catalog_id, "", items[i], schema["fields"], path)
		if not decoded.is_ok:
			return decoded
		var item: Dictionary = decoded.value
		var record_id: String = item["id"]
		var id_problem := check_record_id(record_id, schema["prefix"])
		if id_problem != "":
			# Um ID malformado é conteúdo arbitrário do arquivo: só entra no
			# diagnóstico se ao menos tiver a forma segura de StableId.
			return _err(id_problem, catalog_id, record_id if StableId.is_valid(record_id) else "", path + ".id")
		var semantic := _check_item(catalog_id, item, path)
		if not semantic.is_ok:
			return semantic
		for field: String in ["id"] + (schema["unique"] as Array):
			var key := "%s=%s" % [field, str(item[field])]
			if seen.has(key):
				return _err("duplicate_id" if field == "id" else "duplicate_value", catalog_id, record_id, "%s.%s" % [path, field])
			seen[key] = true
		out_items.append(item)
	return Result.success({"catalogId": catalog_id, "items": out_items})


## Regras por registro que dependem de mais de um campo do mesmo registro.
static func _check_item(catalog_id: String, item: Dictionary, path: String) -> Result:
	var record_id: String = item["id"]
	match catalog_id:
		COUNTRIES:
			if record_id != "country:" + (item["isoAlpha2"] as String).to_lower():
				return _err("id_iso_mismatch", catalog_id, record_id, path + ".id")
		FACILITY_LEVELS:
			if record_id != "facility_level:%d" % item["level"]:
				return _err("id_level_mismatch", catalog_id, record_id, path + ".id")
		CAREER_DEFAULTS:
			if item["startDay"] > _DAYS_IN_MONTH[item["startMonth"] - 1]:
				return _err("invalid_day_of_month", catalog_id, record_id, path + ".startDay")
		INVESTOR_PROFILES:
			var seen: Dictionary = {}
			var refs: Array = item["categoryReferences"]
			for i in refs.size():
				var cat: String = refs[i]["categoryId"]
				if seen.has(cat):
					return _err("duplicate_category_reference", catalog_id, record_id, "%s.categoryReferences[%d].categoryId" % [path, i])
				seen[cat] = true
	return Result.success(null)


static func _decode_object(catalog_id: String, record_id: String, value: Variant, fields: Dictionary, path: String) -> Result:
	if typeof(value) != TYPE_DICTIONARY:
		return _err("record_not_object", catalog_id, record_id, path)
	var obj: Dictionary = value
	var rid := record_id
	if rid == "" and obj.has("id") and StableId.is_valid(obj["id"]):
		rid = obj["id"]
	for key in obj.keys():
		if typeof(key) != TYPE_STRING:
			return _err("key_not_string", catalog_id, rid, path)
		if not fields.has(key):
			return _err("unexpected_field", catalog_id, rid, "%s.%s" % [path, _safe_key(key)])
	var out: Dictionary = {}
	for field: String in fields.keys():
		var field_path := "%s.%s" % [path, field]
		if not obj.has(field):
			return _err("missing_field", catalog_id, rid, field_path)
		var decoded := _decode_value(catalog_id, rid, obj[field], fields[field], field_path)
		if not decoded.is_ok:
			return decoded
		out[field] = decoded.value
	return Result.success(out)


static func _decode_value(catalog_id: String, record_id: String, v: Variant, spec: Dictionary, path: String) -> Result:
	var t: String = spec["type"]
	match t:
		"id":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			return Result.success(v)
		"name":
			var problem := check_name(v)
			if problem != "":
				return _err(problem, catalog_id, record_id, path)
			return Result.success(v)
		"int":
			if typeof(v) != TYPE_INT:
				return _err("wrong_type", catalog_id, record_id, path)
			if v < int(spec["min"]) or v > int(spec["max"]):
				return _err("out_of_range", catalog_id, record_id, path)
			return Result.success(v)
		"bool":
			if typeof(v) != TYPE_BOOL:
				return _err("wrong_type", catalog_id, record_id, path)
			return Result.success(v)
		"money":
			return _decode_money(catalog_id, record_id, v, spec, path)
		"enum":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			if not (spec["values"] as Array).has(v):
				return _err("invalid_enum", catalog_id, record_id, path)
			return Result.success(v)
		"iso_alpha2":
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			if _iso_pattern.search(v) == null:
				return _err("invalid_iso_code", catalog_id, record_id, path)
			return Result.success(v)
		"ref":
			if v == null:
				if spec["nullable"]:
					return Result.success(null)
				return _err("null_not_allowed", catalog_id, record_id, path)
			if typeof(v) != TYPE_STRING:
				return _err("wrong_type", catalog_id, record_id, path)
			var problem := check_record_id(v, spec["prefix"])
			if problem != "":
				return _err("invalid_reference", catalog_id, record_id, path)
			return Result.success(v)
		"color_slots":
			if typeof(v) != TYPE_ARRAY:
				return _err("wrong_type", catalog_id, record_id, path)
			var arr: Array = v
			if arr.size() != COLOR_SLOTS.size():
				return _err("invalid_color_slots", catalog_id, record_id, path)
			for i in arr.size():
				if typeof(arr[i]) != TYPE_STRING or arr[i] != COLOR_SLOTS[i]:
					return _err("invalid_color_slots", catalog_id, record_id, path)
			return Result.success(COLOR_SLOTS.duplicate())
		"object_array":
			if typeof(v) != TYPE_ARRAY:
				return _err("wrong_type", catalog_id, record_id, path)
			var arr: Array = v
			if arr.size() < int(spec["min_items"]) or arr.size() > int(spec["max_items"]):
				return _err("wrong_item_count", catalog_id, record_id, path)
			var out: Array = []
			for i in arr.size():
				var decoded := _decode_object(catalog_id, record_id, arr[i], spec["fields"], "%s[%d]" % [path, i])
				if not decoded.is_ok:
					return decoded
				out.append(decoded.value)
			return Result.success(out)
	return _err("unknown_field_type", catalog_id, record_id, path)


## Dinheiro físico: string decimal canônica de int64 em centavos (DEV-004 §3).
## Número JSON, sinal "+", "-0", zeros à esquerda, separadores, espaços e
## overflow são rejeitados. Retorno lógico: int (TYPE_INT).
static func _decode_money(catalog_id: String, record_id: String, v: Variant, spec: Dictionary, path: String) -> Result:
	if typeof(v) != TYPE_STRING:
		return _err("money_not_string", catalog_id, record_id, path)
	var parsed := Int64.parse_canonical_string(v)
	if not parsed.is_ok:
		return _err("money_overflow" if parsed.code == Result.OVERFLOW else "money_not_canonical", catalog_id, record_id, path)
	var cents := Money.from_cents(parsed.value, false)
	if not cents.is_ok:
		return _err("money_negative", catalog_id, record_id, path)
	if spec.get("positive", false) and cents.value == 0:
		return _err("money_not_positive", catalog_id, record_id, path)
	return Result.success(cents.value)


## Nome de exibição: String não vazia, até MAX_NAME_LENGTH caracteres, sem
## espaços nas pontas e sem caracteres de controle (C0, DEL, C1) nem
## separadores de linha/parágrafo Unicode. Acentos e demais letras são válidos.
## Devolve "" se válido, ou o motivo.
static func check_name(v: Variant) -> String:
	if typeof(v) != TYPE_STRING:
		return "wrong_type"
	var s: String = v
	if s.is_empty():
		return "empty_name"
	if s.length() > MAX_NAME_LENGTH:
		return "name_too_long"
	if s.strip_edges() != s:
		return "name_outer_whitespace"
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x20 or (c >= 0x7F and c <= 0x9F) or c == 0x2028 or c == 0x2029:
			return "name_control_character"
	return ""


static func _safe_key(key: Variant) -> String:
	# Chave desconhecida vem do arquivo: o diagnóstico mostra só uma forma segura.
	if typeof(key) == TYPE_STRING and StableId.is_valid(key) and (key as String).length() <= 64:
		return key
	return "<chave inválida>"


static func _err(reason: String, catalog_id: String, record_id: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {
		"reason": reason, "catalogId": catalog_id, "recordId": record_id, "field": field,
	})
