extends RefCounted
## Índice de catálogo da carreira (DEV-005 §3). Puro: sem IO.
##
## Entrada: versão de conteúdo e os nove envelopes {schemaVersion, payload}
## lidos pela CatalogReaderPort (payload lógico do DEV-004: dinheiro já em int).
## O índice reaproveita o contrato validado do DEV-004 sem repetir nomes nem
## preços: o payload lógico é reconvertido para a forma física só no dinheiro
## (int -> string canônica) e passa de novo por CatalogSchema.decode_payload,
## CatalogSetValidator e CatalogContentRules. Assim uma porta injetada
## defeituosa (tipos errados, referências quebradas, versão desconhecida)
## falha explicitamente, sem fallback.
##
## Saída (dado simples, imutável por convenção, guardado FORA do estado):
## {catalogVersion, defaults{season, month, day, categoryId, reputation},
##  countryIds, symbolIds, liveryIds, initialInvestorIds, investorIds,
##  creationOptions (DTO de get_creation_options)}.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CatalogSetValidator := preload("res://core/domain/catalogs/catalog_set_validator.gd")
const CatalogContentRules := preload("res://core/domain/catalogs/catalog_content_rules.gd")

const S := CatalogSchema
const MONEY_SUFFIX := "Cents"


static func build(catalog_version: Variant, envelopes: Variant) -> Result:
	if typeof(catalog_version) != TYPE_STRING or (catalog_version as String).is_empty():
		return _err(Result.INVALID_STATE, "catalog_version_missing", "", "catalogVersion")
	if typeof(envelopes) != TYPE_DICTIONARY:
		return _err(Result.INVALID_STATE, "catalog_envelopes_invalid", "", "")
	var payloads: Dictionary = {}
	for catalog_id: String in S.CATALOG_IDS:
		var decoded := _decode_envelope(catalog_id, (envelopes as Dictionary).get(catalog_id))
		if not decoded.is_ok:
			return decoded
		payloads[catalog_id] = decoded.value
	var refs := CatalogSetValidator.validate(payloads)
	if not refs.is_ok:
		return refs
	var content := CatalogContentRules.validate(catalog_version, payloads)
	if not content.is_ok:
		return content
	return _index(catalog_version, payloads)


static func _decode_envelope(catalog_id: String, envelope: Variant) -> Result:
	if typeof(envelope) != TYPE_DICTIONARY or not PlainData.validate(envelope).is_ok \
			or not CatalogSchema.has_only_string_keys(envelope):
		return _err(Result.INVALID_STATE, "catalog_envelope_invalid", catalog_id, "")
	var env: Dictionary = envelope
	if env.size() != 2 or not env.has("schemaVersion") or not env.has("payload"):
		return _err(Result.INVALID_STATE, "catalog_envelope_invalid", catalog_id, "")
	if typeof(env["schemaVersion"]) != TYPE_INT:
		return _err(Result.INVALID_STATE, "catalog_envelope_invalid", catalog_id, "schemaVersion")
	if not S.SUPPORTED_VERSIONS.has(env["schemaVersion"]):
		return _err(Result.NOT_IMPLEMENTED, "unsupported_schema_version", catalog_id, "schemaVersion")
	var physical := _to_physical(env["payload"])
	if not physical.is_ok:
		return _err(Result.INVALID_STATE, "catalog_money_not_int", catalog_id, physical.context.get("field", ""))
	return S.decode_payload(catalog_id, physical.value)


## Cópia do payload com dinheiro lógico (int) em string canônica; qualquer
## campo *Cents que não seja int é erro (payload lógico malformado).
static func _to_physical(v: Variant, path: String = "payload") -> Result:
	match typeof(v):
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for key in (v as Dictionary).keys():
				var child: Variant = v[key]
				if typeof(key) == TYPE_STRING and (key as String).ends_with(MONEY_SUFFIX):
					if typeof(child) != TYPE_INT:
						return Result.failure(Result.INVALID_STATE, {"field": "%s.%s" % [path, key]})
					out[key] = Int64.to_canonical_string(child)
					continue
				var r := _to_physical(child, "%s.%s" % [path, str(key)])
				if not r.is_ok:
					return r
				out[key] = r.value
			return Result.success(out)
		TYPE_ARRAY:
			var arr: Array = []
			for i in (v as Array).size():
				var r := _to_physical(v[i], "%s[%d]" % [path, i])
				if not r.is_ok:
					return r
				arr.append(r.value)
			return Result.success(arr)
		_:
			return Result.success(v)


static func _sorted(items: Array) -> Array:
	var out := items.duplicate(true)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["order"] < b["order"])
	return out


static func _ids(items: Array) -> Array:
	return items.map(func(i: Dictionary) -> String: return i["id"])


static func _index(catalog_version: String, payloads: Dictionary) -> Result:
	var defaults: Dictionary = payloads[S.CAREER_DEFAULTS]["items"][0]
	var entry_id: String = defaults["entryCategoryId"]
	var entry: Dictionary = {}
	for c: Dictionary in payloads[S.CATEGORIES]["items"]:
		if c["id"] == entry_id:
			entry = c
	if entry.is_empty() or not entry["entryCategory"]:
		return _err(Result.INVALID_STATE, "defaults_entry_category_mismatch", S.CAREER_DEFAULTS, "entryCategoryId")
	var offers := _initial_offers(payloads, entry_id)
	if not offers.is_ok:
		return offers
	var options := _creation_options(catalog_version, payloads, entry, offers.value)
	return Result.success({
		"catalogVersion": catalog_version,
		"defaults": {
			"season": defaults["initialSeason"], "month": defaults["startMonth"], "day": defaults["startDay"],
			"categoryId": entry_id, "reputation": defaults["initialReputation"],
		},
		"countryIds": _ids(options["countries"]),
		"symbolIds": _ids(options["symbols"]),
		"liveryIds": _ids(options["liveries"]),
		"investorIds": _ids(_sorted(payloads[S.INVESTORS]["items"])),
		"initialInvestorIds": _ids(offers.value),
		"creationOptions": options,
	})


## Ofertas iniciais (investidor com initialOfferProfileId) com capital e meta
## da categoria de entrada, na ordem autorada dos investidores.
static func _initial_offers(payloads: Dictionary, entry_id: String) -> Result:
	var profiles: Dictionary = {}
	for p: Dictionary in payloads[S.INVESTOR_PROFILES]["items"]:
		profiles[p["id"]] = p
	var offers: Array = []
	for inv: Dictionary in _sorted(payloads[S.INVESTORS]["items"]):
		if inv["initialOfferProfileId"] == null:
			continue
		var profile: Dictionary = profiles[inv["initialOfferProfileId"]]
		var reference: Dictionary = {}
		for ref: Dictionary in profile["categoryReferences"]:
			if ref["categoryId"] == entry_id:
				reference = ref
		if reference.is_empty():
			return _err(Result.INVALID_STATE, "initial_offer_without_entry_reference", S.INVESTOR_PROFILES, "categoryReferences")
		offers.append({
			"id": inv["id"], "namePtBr": inv["namePtBr"], "nameEn": inv["nameEn"],
			"profileId": profile["id"], "profileNamePtBr": profile["namePtBr"], "profileNameEn": profile["nameEn"],
			"capitalCents": reference["capitalCents"],
			"targetConstructorsPosition": reference["targetConstructorsPosition"],
		})
	return Result.success(offers)


static func _named(c: Dictionary, extra: Array) -> Dictionary:
	var out := {"id": c["id"], "namePtBr": c["namePtBr"], "nameEn": c["nameEn"]}
	for k: String in extra:
		out[k] = c[k].duplicate() if typeof(c[k]) == TYPE_ARRAY else c[k]
	return out


## DTO de get_creation_options: só referências e custos base do catálogo
## (nada de compra, receita, contrato ou oferta aleatória).
static func _creation_options(catalog_version: String, payloads: Dictionary, entry: Dictionary, offers: Array) -> Dictionary:
	return {
		"catalogVersion": catalog_version,
		"entryCategory": _named(entry, ["annualCostCapCents", "minimumCoreFacilityLevel"]),
		"countries": _sorted(payloads[S.COUNTRIES]["items"]).map(func(c: Dictionary) -> Dictionary: return _named(c, ["isoAlpha2"])),
		"symbols": _sorted(payloads[S.IDENTITY_SYMBOLS]["items"]).map(
				func(c: Dictionary) -> Dictionary: return _named(c, ["geometryKey", "colorSlots"])),
		"liveries": _sorted(payloads[S.LIVERY_TEMPLATES]["items"]).map(
				func(c: Dictionary) -> Dictionary: return _named(c, ["patternKey", "colorSlots"])),
		"initialInvestors": offers,
		"facilities": _sorted(payloads[S.FACILITIES]["items"]).map(func(c: Dictionary) -> Dictionary:
			return _named(c, ["maxLevel", "mandatoryCore", "baseBuildCents", "baseMonthlyMaintenanceCents"])),
	}


static func _err(code: String, reason: String, catalog_id: String, field: String) -> Result:
	return Result.failure(code, {"reason": reason, "catalogId": catalog_id, "field": field})
