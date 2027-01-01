extends RefCounted
## DEV-004-C03 (auditoria, rodada 1) — invariantes do conjunto inicial por
## versão de conteúdo e chaves String nas fronteiras lógicas.
## As mutações são coerentes (passam no esquema genérico e nas referências) e
## entram pelo caminho real do leitor: o conjunto inteiro precisa ser reprovado.

const Result := preload("res://core/contracts/result.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CatalogManifest := preload("res://persistence/catalogs/catalog_manifest.gd")
const SetValidator := preload("res://core/domain/catalogs/catalog_set_validator.gd")


## Fonte real com o documento `file_name` editado como dado (via parser estrito,
## para preservar inteiros exatos) e reserializado.
func _edit(source: RefCounted, file_name: String, edit: Callable) -> void:
	var doc: Dictionary = Parser.parse(source.files[file_name]).value
	edit.call(doc["payload"])
	source.set_text(file_name, JSON.stringify(doc, "  ", false))


func _item(payload: Dictionary, id: String) -> Dictionary:
	for it: Dictionary in payload["items"]:
		if it["id"] == id:
			return it
	return {}


func _remove(payload: Dictionary, id: String) -> void:
	var items: Array = payload["items"]
	items.erase(_item(payload, id))


func _reject(t, s: RefCounted, reason: String, label: String, file: String = "") -> void:
	Cases.expect_reject(t, s, Result.INVALID_STATE, reason, label, file)


func test_c03_unmodified_set_still_opens(t) -> void:
	var s = Cases.real_source()
	_edit(s, "categories.json", func(_p: Dictionary) -> void: pass)
	t.ok(Cases.open(s), "reserializar sem alterar mantém o conjunto válido (controle das fixtures)")


func test_c03_mandatory_core_set(t) -> void:
	var s = Cases.real_source()
	_edit(s, "facilities.json", func(p: Dictionary) -> void: _item(p, "facility:headquarters")["mandatoryCore"] = false)
	_reject(t, s, "mandatory_core_set_mismatch", "sede não obrigatória", "facilities.json")
	var s2 = Cases.real_source()
	_edit(s2, "facilities.json", func(p: Dictionary) -> void: _item(p, "facility:wind_tunnel")["mandatoryCore"] = true)
	_reject(t, s2, "mandatory_core_set_mismatch", "instalação obrigatória extra", "facilities.json")


func test_c03_facility_max_levels(t) -> void:
	var s = Cases.real_source()
	_edit(s, "facilities.json", func(p: Dictionary) -> void: _item(p, "facility:warehouse")["maxLevel"] = 6)
	_reject(t, s, "facility_max_level_mismatch", "almoxarifado com maxLevel 6", "facilities.json")
	var s2 = Cases.real_source()
	_edit(s2, "facilities.json", func(p: Dictionary) -> void: _item(p, "facility:factory")["maxLevel"] = 9)
	_reject(t, s2, "facility_max_level_mismatch", "fábrica com maxLevel 9", "facilities.json")


func test_c03_profile_and_offer_removed_together(t) -> void:
	var s = Cases.real_source()
	_edit(s, "investor_profiles.json", func(p: Dictionary) -> void: _remove(p, "investor_profile:elite"))
	_edit(s, "investors.json", func(p: Dictionary) -> void:
		for it: Dictionary in p["items"]:
			if it["initialOfferProfileId"] == "investor_profile:elite":
				it["initialOfferProfileId"] = null)
	_edit(s, "investor_profile_eligibility.json", func(p: Dictionary) -> void: _remove(p, "investor_profile_eligibility:elite"))
	_edit_rivals(s, "investorProfileId", "investor_profile:elite", "investor_profile:ambitious")
	_reject(t, s, "content_count_mismatch", "perfil e oferta removidos juntos", "investor_profiles.json")


## As rivais também usam símbolos, pinturas e perfis (DEV-025A): sem a troca, a
## recusa seria a da referência.
func _edit_rivals(source: RefCounted, field: String, from: String, to: String) -> void:
	_edit(source, "rival_teams.json", func(p: Dictionary) -> void:
		for it: Dictionary in p["items"]:
			if it[field] == from:
				it[field] = to)


func test_c03_counts_per_catalog(t) -> void:
	var cases := [
		["identity_symbols.json", "symbol:apex", "símbolo removido", "symbolId", "symbol:chevron"],
		["livery_templates.json", "livery:split", "pintura removida", "liveryId", "livery:solid"],
	]
	for c in cases:
		var s = Cases.real_source()
		_edit(s, c[0], func(p: Dictionary) -> void: _remove(p, c[1]))
		_reject(t, s, "reference_not_found", c[2] + ", ainda de uma rival", "rival_teams.json")
		_edit_rivals(s, c[3], c[1], c[4])
		_reject(t, s, "content_count_mismatch", c[2], c[0])
	# Todo país é sede de patrocinador (CONT-001): sem a troca da sede, a recusa seria a da referência.
	var s2 = Cases.real_source()
	_edit(s2, "countries.json", func(p: Dictionary) -> void: _remove(p, "country:br"))
	_reject(t, s2, "reference_not_found", "país removido, ainda sede", "sponsors.json")
	_edit(s2, "sponsors.json", func(p: Dictionary) -> void:
		for it: Dictionary in p["items"]:
			if it["countryId"] == "country:br":
				it["countryId"] = "country:ar")
	# E todo país tem nomes (CONT-002).
	_reject(t, s2, "reference_not_found", "país removido, ainda com nomes", "person_names.json")
	_edit(s2, "person_names.json", func(p: Dictionary) -> void: _remove(p, "person_names:br"))
	_reject(t, s2, "reference_not_found", "país removido, ainda de uma rival", "rival_teams.json")
	_edit_rivals(s2, "countryId", "country:br", "country:ar")
	_reject(t, s2, "content_count_mismatch", "país removido", "countries.json")


func test_c03_entry_category_moved_coherently(t) -> void:
	var s = Cases.real_source()
	_edit(s, "categories.json", func(p: Dictionary) -> void:
		_item(p, "category:f3000")["entryCategory"] = false
		_item(p, "category:f2000")["entryCategory"] = true)
	_edit(s, "career_defaults.json", func(p: Dictionary) -> void: p["items"][0]["entryCategoryId"] = "category:f2000")
	_edit(s, "promotion_rules.json", func(p: Dictionary) -> void: p["items"][0]["reserves"][0]["categoryId"] = "category:f3000")
	_reject(t, s, "entry_category_mismatch", "entrada trocada para categoria superior", "categories.json")


func test_c03_unvalidated_content_version_rejected(t) -> void:
	for version in ["2.8.1", "2.0.0", "1.0.0", "0.9.0"]:
		var s = Cases.mutated(t, "manifest.json", '"catalogVersion": "2.8.0"', '"catalogVersion": "%s"' % version)
		var r := Cases.open(s)
		t.fails(r, Result.NOT_IMPLEMENTED, "versão de conteúdo %s sem invariantes registradas" % version)
		if not r.is_ok:
			t.eq(r.context["reason"], "unsupported_catalog_version", "motivo (%s)" % version)
			t.eq(r.context["file"], "data/catalogs/v2/manifest.json", "arquivo (%s)" % version)
	# Trocar o texto da versão não contorna as invariantes: a versão de uma
	# mutação incoerente continua a única aceita, e a mutação é reprovada.
	var s2 = Cases.real_source()
	_edit(s2, "facilities.json", func(p: Dictionary) -> void: _item(p, "facility:warehouse")["maxLevel"] = 6)
	t.is_true(s2.replace_once("manifest.json", '"catalogVersion": "2.8.0"', '"catalogVersion": "2.8.1"'), "fixture versão")
	t.fails(Cases.open(s2), Result.NOT_IMPLEMENTED, "trocar a versão não publica conjunto incoerente")


# --- chaves String nas fronteiras lógicas -------------------------------------

func _defaults_payload(keys_as_string_name: bool) -> Dictionary:
	var item := {"id": "career_defaults:standard", "entryCategoryId": "category:f3000", "initialSeason": 1,
			"startMonth": 1, "startDay": 1, "initialReputation": 10}
	if keys_as_string_name:
		return {&"catalogId": "catalog:career_defaults", &"items": [item]}
	return {"catalogId": "catalog:career_defaults", "items": [item]}


func test_c03_payload_keys_must_be_string(t) -> void:
	t.ok(CatalogSchema.decode_payload("catalog:career_defaults", _defaults_payload(false)), "controle: chaves String")
	var r := CatalogSchema.decode_payload("catalog:career_defaults", _defaults_payload(true))
	t.fails(r, Result.INVALID_STATE, "payload com chaves StringName rejeitado sem coerção")
	if not r.is_ok:
		t.eq(r.context["reason"], "key_not_string", "motivo (payload)")
	var p := _defaults_payload(false)
	p[1] = "x"
	t.fails(CatalogSchema.decode_payload("catalog:career_defaults", p), Result.INVALID_STATE, "chave int rejeitada")
	var item_sn := _defaults_payload(false)
	item_sn["items"] = [{&"id": "career_defaults:standard", "entryCategoryId": "category:f3000", "initialSeason": 1,
			"startMonth": 1, "startDay": 1, "initialReputation": 10}]
	t.fails(CatalogSchema.decode_payload("catalog:career_defaults", item_sn), Result.INVALID_STATE, "registro com chave StringName rejeitado")


func _manifest_payload() -> Dictionary:
	var doc: Dictionary = Parser.parse(FileAccess.get_file_as_bytes("res://data/catalogs/v2/manifest.json")).value
	return doc["payload"]


func test_c03_manifest_keys_must_be_string(t) -> void:
	t.ok(CatalogManifest.decode(_manifest_payload()), "controle: manifest real")
	var p := _manifest_payload()
	var sn := {&"catalogVersion": p["catalogVersion"], &"entries": p["entries"]}
	var r := CatalogManifest.decode(sn)
	t.fails(r, Result.INVALID_STATE, "manifest com chaves StringName rejeitado")
	if not r.is_ok:
		t.eq(r.context["reason"], "key_not_string", "motivo (manifest)")
	var p2 := _manifest_payload()
	var e: Dictionary = p2["entries"][0]
	p2["entries"][0] = {&"catalogId": e["catalogId"], &"file": e["file"], &"schemaVersion": e["schemaVersion"]}
	var r2 := CatalogManifest.decode(p2)
	t.fails(r2, Result.INVALID_STATE, "entrada do manifest com chaves StringName rejeitada")
	if not r2.is_ok:
		t.eq(r2.context["reason"], "key_not_string", "motivo (entrada)")


func test_c03_set_validator_keys_must_be_string(t) -> void:
	var reader = Cases.open(Cases.real_source()).value
	var payloads: Dictionary = {}
	for id: String in reader.catalog_ids():
		payloads[id] = reader.read_catalog(id).value["payload"]
	t.ok(SetValidator.validate(payloads), "controle: payloads reais")
	var sn: Dictionary = {}
	for id: String in payloads.keys():
		sn[StringName(id)] = payloads[id]
	var r := SetValidator.validate(sn)
	t.fails(r, Result.INVALID_STATE, "conjunto com IDs de catálogo StringName rejeitado")
	if not r.is_ok:
		t.eq(r.context["reason"], "key_not_string", "motivo (conjunto)")
