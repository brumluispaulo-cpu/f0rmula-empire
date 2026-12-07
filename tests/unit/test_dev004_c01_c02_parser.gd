extends RefCounted
## DEV-004-C01 e C02 (auditoria, rodada 1) — limites do decodificador JSON
## estrito: faixa segura de inteiros nos dois sinais (sem absi de INT64_MIN) e
## limite de 4096 bytes BRUTOS por string, contando os bytes realmente
## consumidos por escapes. As aspas delimitadoras não contam.

const Result := preload("res://core/contracts/result.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")

const LIMIT := 4096


func _parse(text: String) -> Result:
	return Parser.parse(text.to_utf8_buffer())


func _rejects(t, text: String, reason: String, label: String) -> void:
	var r := _parse(text)
	t.fails(r, Result.INVALID_STATE, "rejeita " + label)
	if not r.is_ok:
		t.eq(r.context["reason"], reason, "motivo de " + label)


func _accepts(t, text: String, expected: Variant, label: String) -> void:
	var r := _parse(text)
	t.ok(r, "aceita " + label)
	if r.is_ok:
		t.eq(r.value, expected, "valor de " + label)
		t.eq(typeof(r.value), typeof(expected), "tipo de " + label)


# --- C01 -------------------------------------------------------------------

func test_c01_negative_extremes_rejected(t) -> void:
	for token in ["-9223372036854775808", "-9223372036854775807", "-9007199254740993", "-9007199254740992",
			"9007199254740992", "9007199254740993", "9223372036854775807", "9223372036854775808",
			"-9223372036854775809", "-99999999999999999999", "99999999999999999999"]:
		_rejects(t, token, "integer_out_of_safe_range", token)
		_rejects(t, "[%s]" % token, "integer_out_of_safe_range", "[%s]" % token)
		_rejects(t, '{"n": %s}' % token, "integer_out_of_safe_range", '{"n": %s}' % token)


func test_c01_values_inside_range_accepted(t) -> void:
	for v: int in [9007199254740991, -9007199254740991, 9007199254740990, -9007199254740990, 0, 1, -1]:
		_accepts(t, str(v), v, str(v))
	_accepts(t, "[-9007199254740991, 9007199254740991]", [-9007199254740991, 9007199254740991], "limites em array")


func test_c01_plus_sign_rejected(t) -> void:
	_rejects(t, "+1", "unexpected_character", "+1")
	_rejects(t, "+9007199254740991", "unexpected_character", "+limite")
	_rejects(t, "[+1]", "unexpected_character", "[+1]")


func test_c01_reader_rejects_int64_min_in_real_path(t) -> void:
	for token in ["-9223372036854775808", "-9007199254740992", "9007199254740992"]:
		var s = Cases.mutated(t, "career_defaults.json", '"initialReputation": 10', '"initialReputation": %s' % token)
		Cases.expect_reject(t, s, Result.INVALID_STATE, "integer_out_of_safe_range",
				"leitor real rejeita %s" % token, "career_defaults.json")


# --- C02 -------------------------------------------------------------------

func _q(body: String) -> String:
	return '"' + body + '"'


## Caso de borda: `body` tem exatamente `raw` bytes entre as aspas.
func _edge(t, body: String, raw: int, label: String) -> void:
	t.eq(body.to_utf8_buffer().size(), raw, "fixture %s tem %d bytes brutos" % [label, raw])
	var r := _parse(_q(body))
	if raw <= LIMIT:
		t.ok(r, "%s com %d bytes brutos é aceita" % [label, raw])
	else:
		t.fails(r, Result.INVALID_STATE, "%s com %d bytes brutos é rejeitada" % [label, raw])
		if not r.is_ok:
			t.eq(r.context["reason"], "string_too_long", "motivo de %s" % label)


func test_c02_ascii_and_multibyte_edges(t) -> void:
	_edge(t, "a".repeat(LIMIT), LIMIT, "ASCII")
	_edge(t, "a".repeat(LIMIT + 1), LIMIT + 1, "ASCII")
	_edge(t, "é".repeat(LIMIT / 2), LIMIT, "UTF-8 de 2 bytes")
	_edge(t, "é".repeat(LIMIT / 2) + "a", LIMIT + 1, "UTF-8 de 2 bytes")
	_edge(t, "😀".repeat(LIMIT / 4), LIMIT, "UTF-8 de 4 bytes")
	_edge(t, "😀".repeat(LIMIT / 4 - 1) + "aaaaa", LIMIT + 1, "UTF-8 de 4 bytes")


func test_c02_escape_edges(t) -> void:
	_edge(t, "\\n".repeat(LIMIT / 2), LIMIT, "escape simples")
	_edge(t, "\\n".repeat(LIMIT / 2) + "a", LIMIT + 1, "escape simples")
	# é consome 6 bytes: 682 x 6 = 4092
	_edge(t, "\\u00e9".repeat(682) + "aaaa", LIMIT, "escape Unicode")
	_edge(t, "\\u00e9".repeat(682) + "aaaaa", LIMIT + 1, "escape Unicode")
	_edge(t, "\\u00e9".repeat(683), LIMIT + 2, "escape Unicode")
	# par surrogate consome 12 bytes: 341 x 12 = 4092
	_edge(t, "\\ud83d\\ude00".repeat(341) + "aaaa", LIMIT, "par surrogate")
	_edge(t, "\\ud83d\\ude00".repeat(341) + "aaaaa", LIMIT + 1, "par surrogate")
	_edge(t, "\\ud83d\\ude00".repeat(342), LIMIT + 8, "par surrogate")


func test_c02_mixed_edges_and_decoded_value(t) -> void:
	var unit := "\\ud83d\\ude00é\\n\\u00e9a"  # 12 + 2 + 2 + 6 + 1 = 23 bytes
	var n := LIMIT / 23  # 178 -> 4094
	var body := unit.repeat(n) + "zz"
	_edge(t, body, LIMIT, "mistura")
	_edge(t, body + "z", LIMIT + 1, "mistura")
	var r := _parse(_q(unit))
	t.ok_value(r, "😀é\né" + "a", "escapes válidos dentro do limite são decodificados")


func test_c02_keys_limited_too(t) -> void:
	var key := "\\u0041".repeat(682) + "aaaa"  # 4096
	var r := _parse('{"%s": 1}' % key)
	t.ok(r, "chave com 4096 bytes brutos é aceita")
	var long_key := "\\u0041".repeat(683)  # 4098
	var r2 := _parse('{"%s": 1}' % long_key)
	t.fails(r2, Result.INVALID_STATE, "chave com 4098 bytes brutos (escapes) é rejeitada")
	if not r2.is_ok:
		t.eq(r2.context["reason"], "string_too_long", "motivo da chave")


func test_c02_reader_rejects_escaped_long_string_in_real_file(t) -> void:
	var name := "\\u0041".repeat(683)  # 4098 bytes brutos, 683 caracteres
	var s = Cases.mutated(t, "countries.json", '"namePtBr": "Brasil"', '"namePtBr": "%s"' % name)
	Cases.expect_reject(t, s, Result.INVALID_STATE, "string_too_long",
			"leitor real rejeita string escapada acima do limite bruto", "countries.json")
