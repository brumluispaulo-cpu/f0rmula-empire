extends RefCounted
## DEV-004 T05 — dinheiro e int64: campos *Cents usam string decimal canônica
## no arquivo e chegam como TYPE_INT exato; formatos inválidos reprovam o
## catálogo pelo caminho real do leitor.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")

const CAP_F3000 := '"annualCostCapCents": "2500000000"'


func _category_with_cap(cap_json: Variant) -> Dictionary:
	return {"catalogId": Schema.CATEGORIES, "items": [{
		"id": "category:x", "order": 1, "namePtBr": "X", "nameEn": "X", "tier": 1, "gridSize": 16,
		"titularSlotsPerTeam": 2, "reserveSlotsPerTeam": 1, "carsPerTeam": 2, "racesPerSeason": 24,
		"minimumCoreFacilityLevel": 1, "annualCostCapCents": cap_json, "entryCategory": true}]}


func test_approved_values_are_exact_ints(t) -> void:
	var r := Cases.open(Cases.real_source())
	t.ok(r, "conjunto real abre")
	var reader = r.value
	var cap: Variant = reader.get_record(Schema.CATEGORIES, "category:f1000").value["annualCostCapCents"]
	t.eq(typeof(cap), TYPE_INT, "retorno lógico TYPE_INT")
	t.eq(cap, 20000000000, "US$ 200 mi = 20.000.000.000 centavos")
	var elite: Dictionary = reader.get_record(Schema.INVESTOR_PROFILES, "investor_profile:elite").value
	t.eq(elite["categoryReferences"][2]["capitalCents"], 24000000000, "Elite F1000 US$ 240 mi")
	var wt: Dictionary = reader.get_record(Schema.FACILITIES, "facility:wind_tunnel").value
	t.eq(wt["baseBuildCents"], 120000000, "túnel US$ 1,2 mi")
	t.eq(wt["baseMonthlyMaintenanceCents"], 2000000, "túnel US$ 20 mil/mês")


func test_int64_round_trip_via_text(t) -> void:
	for v: int in [9007199254740993, Int64.MAX, 1, 0]:
		var text := Int64.to_canonical_string(v)
		var back := Int64.parse_canonical_string(text)
		t.ok_value(back, v, "round-trip texto/int de %s" % text)
		t.eq(Int64.to_canonical_string(back.value), text, "texto canônico preservado para %s" % text)
	var big := Schema.decode_payload(Schema.CATEGORIES, _category_with_cap("9223372036854775807"))
	t.ok(big, "INT64_MAX aceito pelo esquema")
	t.eq(big.value["items"][0]["annualCostCapCents"], Int64.MAX, "INT64_MAX exato, sem truncar")
	var above53 := Schema.decode_payload(Schema.CATEGORIES, _category_with_cap("9007199254740993"))
	t.eq(above53.value["items"][0]["annualCostCapCents"], 9007199254740993, "2^53 + 1 exato")


func test_schema_rejects_invalid_money_formats(t) -> void:
	var cases := {
		"9223372036854775808": "money_overflow",
		"-0": "money_not_canonical",
		"00": "money_not_canonical",
		"0100": "money_not_canonical",
		"+100": "money_not_canonical",
		"10.00": "money_not_canonical",
		"1,000": "money_not_canonical",
		"1 000": "money_not_canonical",
		" 100": "money_not_canonical",
		"100 ": "money_not_canonical",
		"100\n": "money_not_canonical",
		"": "money_not_canonical",
		"1e9": "money_not_canonical",
		"-100": "money_negative",
		"0": "money_not_positive",
	}
	for text: String in cases:
		var r := Schema.decode_payload(Schema.CATEGORIES, _category_with_cap(text))
		t.fails(r, Result.INVALID_STATE, "dinheiro %s rejeitado" % text.c_escape())
		if not r.is_ok:
			t.eq(r.context["reason"], cases[text], "motivo para %s" % text.c_escape())
			t.eq(r.context["field"], "payload.items[0].annualCostCapCents", "caminho do campo")
	for v: Variant in [2500000000, 2500000000.0, true, null, ["1"]]:
		var r := Schema.decode_payload(Schema.CATEGORIES, _category_with_cap(v))
		t.eq(r.context.get("reason"), "money_not_string", "dinheiro como %s rejeitado" % type_string(typeof(v)))


func test_reader_rejects_money_defects(t) -> void:
	Cases.expect_reject(t, Cases.mutated(t, "categories.json", CAP_F3000, '"annualCostCapCents": 2500000000'),
			Result.INVALID_STATE, "money_not_string", "dinheiro como número JSON", "categories.json")
	Cases.expect_reject(t, Cases.mutated(t, "categories.json", CAP_F3000, '"annualCostCapCents": "25000000.00"'),
			Result.INVALID_STATE, "money_not_canonical", "dinheiro decimal", "categories.json")
	Cases.expect_reject(t, Cases.mutated(t, "categories.json", CAP_F3000, '"annualCostCapCents": "99999999999999999999"'),
			Result.INVALID_STATE, "money_overflow", "dinheiro com overflow", "categories.json")
	Cases.expect_reject(t, Cases.mutated(t, "facilities.json", '"baseBuildCents": "65000000"', '"baseBuildCents": "-65000000"'),
			Result.INVALID_STATE, "money_negative", "construção negativa", "facilities.json")
	Cases.expect_reject(t, Cases.mutated(t, "investor_profiles.json", '"capitalCents": "1000000000"', '"capitalCents": "01000000000"'),
			Result.INVALID_STATE, "money_not_canonical", "capital com zero à esquerda", "investor_profiles.json")
	Cases.expect_reject(t, Cases.mutated(t, "facilities.json", '"baseMonthlyMaintenanceCents": "300000"', '"baseMonthlyMaintenanceCents": true'),
			Result.INVALID_STATE, "money_not_string", "manutenção booleana", "facilities.json")
