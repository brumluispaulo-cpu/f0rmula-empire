extends RefCounted
## DEV-004 T03 — estrutura e versão: envelope, versão de esquema, campos
## faltantes/extras, tipos, enums, faixas, nomes e IDs. Cada defeito reprova o
## conjunto com código e motivo estáveis, sem crash.

const Result := preload("res://core/contracts/result.gd")
const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")

const LIVERY_HEAD := '{\n  "schemaVersion": 1,'


func _envelope_case(t, replacement: String, code: String, reason: String, message: String) -> void:
	Cases.expect_reject(t, Cases.mutated(t, "livery_templates.json", LIVERY_HEAD, replacement), code, reason, message, "livery_templates.json")


func test_envelope_and_schema_version(t) -> void:
	_envelope_case(t, '{', Result.INVALID_STATE, "missing_field", "versão ausente")
	_envelope_case(t, '{\n  "schemaVersion": 0,', Result.INVALID_STATE, "schema_version_not_positive", "versão 0")
	_envelope_case(t, '{\n  "schemaVersion": -1,', Result.INVALID_STATE, "schema_version_not_positive", "versão negativa")
	_envelope_case(t, '{\n  "schemaVersion": 1.5,', Result.INVALID_STATE, "non_integer_number", "versão fracionária")
	_envelope_case(t, '{\n  "schemaVersion": "1",', Result.INVALID_STATE, "schema_version_not_int", "versão como string")
	_envelope_case(t, '{\n  "schemaVersion": true,', Result.INVALID_STATE, "schema_version_not_int", "versão booleana")
	_envelope_case(t, '{\n  "schemaVersion": 2,', Result.NOT_IMPLEMENTED, "unknown_schema_version", "versão positiva desconhecida")
	_envelope_case(t, '{\n  "extra": 1, "schemaVersion": 1,', Result.INVALID_STATE, "unexpected_field", "campo extra no envelope")
	var arr := Cases.real_source()
	arr.set_text("countries.json", "[1]")
	Cases.expect_reject(t, arr, Result.INVALID_STATE, "envelope_not_dictionary", "envelope não objeto", "countries.json")
	var mismatch := Cases.mutated(t, "manifest.json", '"file": "countries.json",\n        "schemaVersion": 1', '"file": "countries.json",\n        "schemaVersion": 2')
	Cases.expect_reject(t, mismatch, Result.INVALID_STATE, "schema_version_mismatch", "versão diferente da do manifest", "countries.json")
	var manifest_v := Cases.mutated(t, "manifest.json", '{\n  "schemaVersion": 1,', '{\n  "schemaVersion": 7,')
	Cases.expect_reject(t, manifest_v, Result.NOT_IMPLEMENTED, "unknown_schema_version", "manifest com versão desconhecida", "manifest.json")


func test_payload_structure(t) -> void:
	Cases.expect_reject(t, Cases.mutated(t, "countries.json", '"catalogId": "catalog:countries"', '"catalogId": "catalog:categories"'),
			Result.INVALID_STATE, "catalog_id_mismatch", "catalogId trocado", "countries.json")
	Cases.expect_reject(t, Cases.mutated(t, "countries.json", '"catalogId": "catalog:countries",', '"catalogId": "catalog:countries", "note": "x",'),
			Result.INVALID_STATE, "unexpected_field", "campo extra no payload", "countries.json")
	Cases.expect_reject(t, Cases.with_items_json(t, "countries.json", "catalog:countries", "{}"),
			Result.INVALID_STATE, "items_not_array", "items não é array", "countries.json")
	Cases.expect_reject(t, Cases.with_items_json(t, "countries.json", "catalog:countries", "[]"),
			Result.INVALID_STATE, "empty_catalog", "catálogo vazio", "countries.json")
	Cases.expect_reject(t, Cases.with_items_json(t, "countries.json", "catalog:countries", "[1]"),
			Result.INVALID_STATE, "record_not_object", "registro não objeto", "countries.json")
	var two_defaults := '[{"id": "career_defaults:standard", "entryCategoryId": "category:f3000", "initialSeason": 1, "startMonth": 1, "startDay": 1, "initialReputation": 10}, {"id": "career_defaults:b", "entryCategoryId": "category:f3000", "initialSeason": 1, "startMonth": 1, "startDay": 1, "initialReputation": 10}]'
	Cases.expect_reject(t, Cases.with_items_json(t, "career_defaults.json", "catalog:career_defaults", two_defaults),
			Result.INVALID_STATE, "wrong_item_count", "career_defaults com 2 registros", "career_defaults.json")


func test_fields_missing_extra_types_ranges(t) -> void:
	var cases: Array = [
		["categories.json", '"gridSize": 16,', '', "missing_field", "campo obrigatório ausente"],
		["categories.json", '"gridSize": 16,', '"gridSize": 16, "bonus": 1,', "unexpected_field", "campo extra"],
		["categories.json", '"gridSize": 16,', '"gridSize": "16",', "wrong_type", "int como string"],
		["categories.json", '"gridSize": 16,', '"gridSize": true,', "wrong_type", "int como bool"],
		["categories.json", '"gridSize": 16,', '"gridSize": null,', "wrong_type", "int nulo"],
		["categories.json", '"gridSize": 16,', '"gridSize": 0,', "out_of_range", "grid zero"],
		["categories.json", '"entryCategory": true', '"entryCategory": 1', "wrong_type", "bool como int"],
		["facility_levels.json", '"level": 1,', '"level": 0,', "out_of_range", "nível 0"],
		["career_defaults.json", '"startMonth": 1', '"startMonth": 13', "out_of_range", "mês 13"],
		["career_defaults.json", '"startDay": 1', '"startDay": 32', "out_of_range", "dia 32"],
		["career_defaults.json", '"initialReputation": 10', '"initialReputation": 101', "out_of_range", "reputação 101"],
		["identity_symbols.json", '"geometryKey": "orbit"', '"geometryKey": "circle"', "invalid_enum", "geometryKey fora do enum"],
		["identity_symbols.json", '"geometryKey": "orbit"', '"geometryKey": "Orbit"', "invalid_enum", "enum sensível a maiúsculas"],
		["livery_templates.json", '"patternKey": "split"', '"patternKey": 4', "wrong_type", "patternKey numérico"],
		["countries.json", '"isoAlpha2": "BR"', '"isoAlpha2": "br"', "invalid_iso_code", "ISO minúsculo"],
		["countries.json", '"isoAlpha2": "BR"', '"isoAlpha2": "BRA"', "invalid_iso_code", "ISO de 3 letras"],
		["investors.json", '"initialOfferProfileId": "investor_profile:elite"', '"initialOfferProfileId": 5', "wrong_type", "referência numérica"],
		["career_defaults.json", '"entryCategoryId": "category:f3000"', '"entryCategoryId": null', "null_not_allowed", "referência obrigatória nula"],
	]
	for c: Array in cases:
		var label := "%s: %s" % [c[0], c[4]]
		var src := Cases.real_source()
		var original: String = src.text(c[0])
		var idx := original.find(c[1])
		t.is_true(idx >= 0, "fixture: trecho presente (%s)" % label)
		# Substitui só a primeira ocorrência, para manter o caso localizado.
		src.set_text(c[0], original.substr(0, idx) + c[2] + original.substr(idx + (c[1] as String).length()))
		Cases.expect_reject(t, src, Result.INVALID_STATE, c[3], label, c[0])


func test_color_slots(t) -> void:
	Cases.expect_reject(t, Cases.mutated(t, "livery_templates.json", '"patternKey": "solid",\n        "colorSlots": [\n          "primary",\n          "secondary"\n        ]',
			'"patternKey": "solid",\n        "colorSlots": ["secondary", "primary"]'),
			Result.INVALID_STATE, "invalid_color_slots", "ordem das cores invertida", "livery_templates.json")
	Cases.expect_reject(t, Cases.mutated(t, "identity_symbols.json", '"geometryKey": "apex",\n        "colorSlots": [\n          "primary",\n          "secondary"\n        ]',
			'"geometryKey": "apex",\n        "colorSlots": ["primary"]'),
			Result.INVALID_STATE, "invalid_color_slots", "uma só cor", "identity_symbols.json")


func test_names(t) -> void:
	var cases := {
		'"namePtBr": ""': "empty_name",
		'"namePtBr": " Brasil"': "name_outer_whitespace",
		'"namePtBr": "Brasil "': "name_outer_whitespace",
		'"namePtBr": "Bra\\nsil"': "name_control_character",
		'"namePtBr": "Bra\\u0085sil"': "name_control_character",
		'"namePtBr": "Bra\\u2028sil"': "name_control_character",
		('"namePtBr": "%s"' % "a".repeat(161)): "name_too_long",
		'"namePtBr": 1': "wrong_type",
	}
	for replacement: String in cases:
		Cases.expect_reject(t, Cases.mutated(t, "countries.json", '"namePtBr": "Brasil"', replacement),
				Result.INVALID_STATE, cases[replacement], "nome inválido: %s" % replacement.c_escape(), "countries.json")
	t.eq(Schema.check_name("Emirados Árabes Unidos"), "", "acentos válidos")
	t.eq(Schema.check_name("a".repeat(160)), "", "160 caracteres aceitos")
	t.eq(Schema.check_name("Pesquisa: chassi e suspensão"), "", "dois-pontos e espaços internos válidos")


func test_ids(t) -> void:
	var cases := {
		'"id": "Category:f3000"': "wrong_id_prefix",
		'"id": "category:F3000"': "invalid_id_slug",
		'"id": "f3000"': "wrong_id_prefix",
		'"id": "category:f3000:x"': "wrong_id_prefix",
		'"id": "category:f3000 "': "invalid_id",
		'"id": "category:"': "invalid_id",
		'"id": "country:f3000"': "wrong_id_prefix",
		('"id": "category:%s"' % "a".repeat(120)): "invalid_id",
	}
	for replacement: String in cases:
		Cases.expect_reject(t, Cases.mutated(t, "categories.json", '"id": "category:f3000"', replacement),
				Result.INVALID_STATE, cases[replacement], "ID inválido: %s" % replacement, "categories.json")
	Cases.expect_reject(t, Cases.mutated(t, "countries.json", '"id": "country:br"', '"id": "country:bra"'),
			Result.INVALID_STATE, "id_iso_mismatch", "ID de país diferente do ISO", "countries.json")
	Cases.expect_reject(t, Cases.mutated(t, "facility_levels.json", '"id": "facility_level:3"', '"id": "facility_level:three"'),
			Result.INVALID_STATE, "id_level_mismatch", "ID de nível diferente do nível", "facility_levels.json")


func test_diagnostic_is_stable_and_has_no_content(t) -> void:
	var r := Cases.open(Cases.mutated(t, "facilities.json", '"maxLevel": 5', '"maxLevel": 500'))
	t.fails(r, Result.INVALID_STATE, "maxLevel fora da faixa")
	t.eq(r.context, {"reason": "out_of_range", "catalogId": "catalog:facilities", "recordId": "facility:warehouse",
			"field": "payload.items[3].maxLevel", "file": "data/catalogs/v1/facilities.json"}, "diagnóstico completo e estável")
	var secret := Cases.open(Cases.mutated(t, "countries.json", '"catalogId": "catalog:countries",', '"catalogId": "catalog:countries", "SEGREDO_xyz!": 1,'))
	t.is_false(str(secret.context).contains("SEGREDO"), "chave desconhecida não é copiada para o diagnóstico")


func test_malformed_id_is_not_copied_to_diagnostic(t) -> void:
	# Revisão complementar (security-audit): ID malformado não vaza para o diagnóstico.
	var r := Cases.open(Cases.mutated(t, "categories.json", '"id": "category:f3000"', '"id": "category:f3000 <script>SEGREDO"'))
	t.fails(r, Result.INVALID_STATE, "ID malformado rejeitado")
	t.eq(r.context.get("reason"), "invalid_id", "motivo invalid_id")
	t.eq(r.context.get("recordId"), "", "recordId vazio quando o ID não é seguro")
	t.is_false(str(r.context).contains("SEGREDO"), "conteúdo do ID não copiado")
