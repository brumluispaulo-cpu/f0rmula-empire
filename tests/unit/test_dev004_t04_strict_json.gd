extends RefCounted
## DEV-004 T04 — JSON estrito e R02: o decodificador rejeita o que o
## JSON.parse do Godot aceitaria em silêncio, e o leitor real reprova o
## conjunto quando o defeito está num arquivo de catálogo.

const Result := preload("res://core/contracts/result.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")


func _parse(text: String) -> Result:
	return Parser.parse(text.to_utf8_buffer())


func _rejects(t, text: String, reason: String) -> void:
	var r := _parse(text)
	t.fails(r, Result.INVALID_STATE, "rejeita %s" % text.c_escape())
	if not r.is_ok:
		t.eq(r.context["reason"], reason, "motivo de %s" % text.c_escape())


func test_valid_documents_and_types(t) -> void:
	var r := _parse(' \n{"a": [1, -2, 0, true, false, null, "x"], "b": {}}\t\r\n')
	t.ok(r, "documento válido com whitespace JSON")
	t.eq(r.value, {"a": [1, -2, 0, true, false, null, "x"], "b": {}}, "valores decodificados")
	t.eq(typeof(r.value["a"][0]), TYPE_INT, "inteiro vira TYPE_INT, não float")
	t.eq(_parse('"\\u00e9\\ud83d\\ude00\\n\\/"').value, "é😀\n/", "escapes e par de surrogates")
	t.eq(_parse('"Fórmula Vértice"').value, "Fórmula Vértice", "UTF-8 multibyte")
	t.eq((_parse('{"z":1,"a":2,"m":3}').value as Dictionary).keys(), ["z", "a", "m"], "ordem do documento preservada")
	t.eq(_parse("9007199254740991").value, 9007199254740991, "2^53 - 1 exato")
	t.eq(_parse("-9007199254740991").value, -9007199254740991, "-(2^53 - 1) exato")


func test_malformed_syntax(t) -> void:
	_rejects(t, "", "empty_document")
	_rejects(t, "   ", "empty_document")
	_rejects(t, '{"a": 1', "unexpected_end")
	_rejects(t, '{"a": [1, 2', "unexpected_end")
	_rejects(t, '"abc', "unexpected_end")
	_rejects(t, '{"a": 1,}', "trailing_comma")
	_rejects(t, '[1, 2,]', "trailing_comma")
	_rejects(t, '{"a": 1} x', "trailing_content")
	_rejects(t, '[1][2]', "trailing_content")
	_rejects(t, '// c\n{"a": 1}', "unexpected_character")
	_rejects(t, '{"a": 1 /* c */}', "expected_comma_or_end")
	_rejects(t, "{'a': 1}", "expected_key")
	_rejects(t, '{a: 1}', "expected_key")
	_rejects(t, '{"a" 1}', "expected_colon")
	_rejects(t, '[1 2]', "expected_comma_or_end")
	_rejects(t, '[tru]', "invalid_literal")
	_rejects(t, '[True]', "unexpected_character")


func test_duplicate_keys_including_escapes(t) -> void:
	_rejects(t, '{"a": 1, "a": 2}', "duplicate_key")
	_rejects(t, '{"a": 1, "\\u0061": 2}', "duplicate_key")
	_rejects(t, '{"é": 1, "\\u00e9": 2}', "duplicate_key")
	_rejects(t, '{"x": {"k": 1, "k": 1}}', "duplicate_key")
	t.ok(_parse('{"a": {"a": 1}}'), "mesma chave em níveis diferentes é válida")


func test_control_characters_and_invalid_strings(t) -> void:
	_rejects(t, '"a\u0001b"', "control_character")
	_rejects(t, '"a\nb"', "control_character")
	_rejects(t, '"a\tb"', "control_character")
	_rejects(t, '"\\u0000"', "nul_character")
	_rejects(t, '"\\x41"', "invalid_escape")
	_rejects(t, '"\\u12G4"', "invalid_escape")
	_rejects(t, '"\\ud800"', "unpaired_surrogate")
	_rejects(t, '"\\ude00"', "unpaired_surrogate")
	_rejects(t, '"\\ud800\\u0041"', "unpaired_surrogate")


func test_invalid_utf8_and_bom(t) -> void:
	var cases := {
		"continuação ausente": PackedByteArray([0x22, 0xC3, 0x28, 0x22]),
		"sobrelonga": PackedByteArray([0x22, 0xC0, 0xAF, 0x22]),
		"surrogate codificado": PackedByteArray([0x22, 0xED, 0xA0, 0x80, 0x22]),
		"acima de U+10FFFF": PackedByteArray([0x22, 0xF4, 0x90, 0x80, 0x80, 0x22]),
		"byte inválido": PackedByteArray([0x22, 0xFF, 0x22]),
		"truncada": PackedByteArray([0x22, 0xE2, 0x82]),
	}
	for name: String in cases:
		var r := Parser.parse(cases[name])
		t.fails(r, Result.INVALID_STATE, "UTF-8 %s rejeitado" % name)
	t.eq(Parser.parse(PackedByteArray([0x22, 0xC3, 0x28, 0x22])).context["reason"], "invalid_utf8", "motivo invalid_utf8")
	var bom := PackedByteArray([0xEF, 0xBB, 0xBF]) + "{}".to_utf8_buffer()
	t.eq(Parser.parse(bom).context.get("reason"), "bom_not_allowed", "BOM rejeitado")
	_rejects(t, " {}", "unexpected_character")


func test_non_finite_and_non_integer_numbers(t) -> void:
	_rejects(t, "NaN", "unexpected_character")
	_rejects(t, "[Infinity]", "unexpected_character")
	_rejects(t, "[-Infinity]", "invalid_number")
	_rejects(t, "1.0", "non_integer_number")
	_rejects(t, "1.5", "non_integer_number")
	_rejects(t, "1e2", "non_integer_number")
	_rejects(t, "1E+2", "non_integer_number")
	_rejects(t, "-0", "negative_zero")
	_rejects(t, "01", "leading_zero")
	_rejects(t, "-01", "leading_zero")
	_rejects(t, "+1", "unexpected_character")
	_rejects(t, "-", "unexpected_end")
	_rejects(t, "[- 1]", "invalid_number")
	_rejects(t, "9007199254740992", "integer_out_of_safe_range")
	_rejects(t, "9007199254740993", "integer_out_of_safe_range")
	_rejects(t, "9223372036854775808", "integer_out_of_safe_range")
	_rejects(t, "123456789012345678901234567890", "integer_out_of_safe_range")


func test_size_and_depth_limits(t) -> void:
	var deep_ok := "[".repeat(32) + "]".repeat(32)
	t.ok(_parse(deep_ok), "32 níveis aceitos")
	_rejects(t, "[".repeat(33) + "]".repeat(33), "too_deep")
	_rejects(t, '{"a":'.repeat(33) + "1" + "}".repeat(33), "too_deep")
	var big := PackedByteArray()
	big.resize(1048577)
	big.fill(0x20)
	t.eq(Parser.parse(big).context.get("reason"), "file_too_large", "arquivo acima de 1 MiB rejeitado antes de decodificar")
	var many := "[" + ",".join(PackedStringArray(Array(range(10001)).map(func(_i): return "0"))) + "]"
	_rejects(t, many, "too_many_items")
	var long_string := '"' + "a".repeat(4097) + '"'
	_rejects(t, long_string, "string_too_long")


func test_godot_json_parse_is_permissive_evidence(t) -> void:
	# Evidência da necessidade do decodificador estrito (Godot 4.7.2).
	var j := JSON.new()
	t.eq(j.parse('{"a": 1, "a": 2}'), OK, "JSON.parse aceita chave duplicada")
	t.eq(j.parse('{"a": 9007199254740993}'), OK, "JSON.parse aceita inteiro grande")
	t.eq(typeof(j.data["a"]), TYPE_FLOAT, "JSON.parse converte inteiro em float")
	t.eq(int(j.data["a"]), 9007199254740992, "JSON.parse perde precisão acima de 2^53 (2^53 + 1 vira 2^53)")


func test_reader_rejects_set_on_json_defects(t) -> void:
	# O defeito precisa reprovar o conjunto pelo caminho real do leitor.
	Cases.expect_reject(t, Cases.mutated(t, "categories.json", '"tier": 1,', '"tier": 1, "tier": 1,'),
			Result.INVALID_STATE, "duplicate_key", "chave duplicada no catálogo", "categories.json")
	Cases.expect_reject(t, Cases.mutated(t, "countries.json", '"isoAlpha2": "BR"', '"isoAlpha2": "BR",'),
			Result.INVALID_STATE, "trailing_comma", "vírgula final no catálogo", "countries.json")
	var truncated := Cases.real_source()
	truncated.set_text("facilities.json", truncated.text("facilities.json").substr(0, 200))
	Cases.expect_reject(t, truncated, Result.INVALID_STATE, "unexpected_end", "catálogo truncado", "facilities.json")
	var garbage := Cases.real_source()
	garbage.set_text("investors.json", garbage.text("investors.json") + "x")
	Cases.expect_reject(t, garbage, Result.INVALID_STATE, "trailing_content", "lixo após o documento", "investors.json")
	Cases.expect_reject(t, Cases.mutated(t, "facility_levels.json", '"buildDays": 15', '"buildDays": 15.0'),
			Result.INVALID_STATE, "non_integer_number", "inteiro com parte decimal", "facility_levels.json")
	Cases.expect_reject(t, Cases.mutated(t, "career_defaults.json", '"initialReputation": 10', '"initialReputation": 1e1'),
			Result.INVALID_STATE, "non_integer_number", "inteiro com expoente", "career_defaults.json")
	Cases.expect_reject(t, Cases.mutated(t, "manifest.json", '"catalogVersion": "2.4.0"', '"catalogVersion": "2.4.0" // c'),
			Result.INVALID_STATE, "expected_comma_or_end", "comentário no manifest", "manifest.json")
	var ctl := Cases.real_source()
	ctl.set_bytes("livery_templates.json", ctl.text("livery_templates.json").replace('"Sólida"', '"Sól\u0001ida"').to_utf8_buffer())
	Cases.expect_reject(t, ctl, Result.INVALID_STATE, "control_character", "caractere de controle cru", "livery_templates.json")


func test_keys_are_strings_without_coercion(t) -> void:
	# R02 (catálogos): JSON só produz chaves String; o esquema lógico rejeita
	# chaves não String se um payload chegar por outra fronteira, sem coagir.
	const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")
	var item := {"id": "livery:solid", "order": 1, "namePtBr": "Sólida", "nameEn": "Solid",
			"patternKey": "solid", "colorSlots": ["primary", "secondary"]}
	t.ok(Schema.decode_payload(Schema.LIVERY_TEMPLATES, {"catalogId": Schema.LIVERY_TEMPLATES, "items": [item]}), "registro com chaves String")
	var int_key := item.duplicate()
	int_key[7] = "x"
	var r := Schema.decode_payload(Schema.LIVERY_TEMPLATES, {"catalogId": Schema.LIVERY_TEMPLATES, "items": [int_key]})
	t.fails(r, Result.INVALID_STATE, "chave int rejeitada")
	t.eq(r.context.get("reason"), "key_not_string", "motivo key_not_string")
	var sn_key := item.duplicate()
	sn_key.erase("nameEn")
	sn_key[&"nameEn"] = "Solid"
	r = Schema.decode_payload(Schema.LIVERY_TEMPLATES, {"catalogId": Schema.LIVERY_TEMPLATES, "items": [sn_key]})
	t.fails(r, Result.INVALID_STATE, "chave StringName rejeitada (sem coerção)")
	t.eq(r.context.get("reason"), "key_not_string", "motivo key_not_string para StringName")
