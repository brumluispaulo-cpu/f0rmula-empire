extends RefCounted
## DEV-019 T01 — faixas salariais 1 a 5 por função (H2), classe do salário e
## regras do catálogo que vieram com elas (pontos médios, coeficientes, nomes).

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const SetValidator := preload("res://core/domain/catalogs/catalog_set_validator.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const MarketSlice := preload("res://core/domain/market/market_slice.gd")
const PersonNames := preload("res://core/domain/people/person_names.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

## Em unidades monetárias por mês: 029B.18 e o ponto médio (alvo da M1).
const BANDS := {
	P.ENGINEER: [4000, 7000, 10000, 17500, 25000],
	P.TECHNICIAN: [2500, 4250, 6000, 9000, 12000],
	P.MECHANIC: [2500, 4250, 6000, 9000, 12000],
	P.RACE_ENGINEER: [5000, 8500, 12000, 21000, 30000],
	P.ADMINISTRATIVE: [2000, 3000, 4000, 6000, 8000],
	P.COMMERCIAL: [3000, 5000, 7000, 11000, 15000],
	P.DRIVERS: [3000, 5500, 8000, 13000, 18000],
}
const CAPPED: Array[String] = [P.ENGINEER, P.TECHNICIAN, P.MECHANIC, P.RACE_ENGINEER]


func test_bands_of_every_function(t) -> void:
	var slice := P.people_slice()
	t.eq(slice["functionIds"], P.FUNCTIONS, "as sete funções, na ordem do catálogo")
	for id: String in BANDS:
		t.eq(range(1, 6).map(func(b: int) -> int: return PeopleSlice.reference_cents(slice, id, b)),
				BANDS[id].map(func(v: int) -> int: return v * 100), id)
		t.eq(slice["functions"][id]["kind"], "salary_capped" if CAPPED.has(id) else "salary_other", "%s: classe do salário (C4)" % id)
	t.eq(P.market_slice()["insideCap"], {"salary_capped": true, "salary_other": false, "salary_driver": false}, "o teto vem do catálogo")
	t.is_true(slice.is_read_only() and P.market_slice().is_read_only(), "recortes imutáveis")


## Ponto médio ímpar arredonda para longe de zero; qualquer outro valor é recusado.
func test_midpoint_is_enforced(t) -> void:
	for case: Array in [[400000, 700001, 550001, true], [400000, 700001, 550000, false], [400000, 1000000, 700000, true], [400000, 1000000, 699999, false]]:
		var payloads := _payloads()
		var row: Dictionary = payloads[S.STAFF_SALARY_REFERENCES]["items"][0]
		row.merge({"initialMonthlyCents": case[0], "intermediateMonthlyCents": case[1], "band2MonthlyCents": case[2],
				"band4MonthlyCents": case[1] + (2500000 - case[1] + 1) / 2, "specialistMonthlyCents": 2500000}, true)
		var r := SetValidator.validate(payloads)
		t.eq([r.is_ok, r.context.get("field")], [case[3], null if case[3] else "band2MonthlyCents"], str(case))
	var wrong := _payloads()
	wrong[S.STAFF_SALARY_REFERENCES]["items"][3]["band4MonthlyCents"] += 1
	t.eq(SetValidator.validate(wrong).context.get("reason"), "band_not_midpoint", "faixa 4")


## R5: divisão com resto, pesos que não somam 100% e faixas invertidas.
func test_market_rules_are_checked(t) -> void:
	for case: Array in [["score_not_exact", {"salaryWeightBp": 6001, "durationWeightBp": 1499}], ["score_not_exact", {"offerRatioLimitBp": 17000}],
			["weights_total", {"salaryWeightBp": 6300}], ["range_inverted", {"factorMinBp": 11000}], ["range_inverted", {"minAge": 60}],
			["free_per_function_mismatch", {"freePerBand": 4}]]:
		var payloads := _payloads()
		payloads[S.MARKET_RULES]["items"][0].merge(case[1], true)
		t.eq(SetValidator.validate(payloads).context.get("reason"), case[0], str(case[1]))
	t.eq(P.market_slice()["scoring"], {"ratioLimitBp": 15000, "factorMinBp": 9000, "factorSpan": 2001, "perRatioBp": 4, "perReputationTenth": 25,
			"perSeason": 3000}, "coeficientes calculados do catálogo (O-02)")


## CONT-002: uma biblioteca por país, 30 e 30 nomes sem repetição, com acentos.
func test_person_names(t) -> void:
	var items: Array = P.payload(S.PERSON_NAMES)["items"]
	t.eq(items.size(), 32, "32 países")
	for i: Dictionary in items:
		for field: String in ["givenNames", "familyNames"]:
			var unique := {}
			for name: String in i[field]:
				unique[name] = true
			t.eq(unique.size(), 30, "%s %s" % [i["id"], field])
	t.eq(_library(items, "country:br"), ["Lucas", "Silva"], "Brasil")
	var all: String = items.reduce(func(text: String, i: Dictionary) -> String: return text + "".join(i["givenNames"]) + "".join(i["familyNames"]), "")
	for letter: String in ["é", "ã", "ø", "ü", "ł"]:
		t.is_true(all.contains(letter), "acento preservado: %s" % letter)
	var missing := _payloads()
	missing[S.PERSON_NAMES]["items"].pop_back()
	t.eq(SetValidator.validate(missing).context.get("reason"), "references_incomplete", "país sem biblioteca")
	for case: Array in [["duplicate_value", func(r: Dictionary) -> void: r["givenNames"][1] = r["givenNames"][0]],
			["wrong_item_count", func(r: Dictionary) -> void: r["familyNames"].pop_back()],
			["id_country_mismatch", func(r: Dictionary) -> void: r["id"] = "person_names:zz"],
			["missing_field", func(r: Dictionary) -> void: r.erase("forbiddenCombinations")],
			["name_not_in_library", func(r: Dictionary) -> void: r["forbiddenCombinations"][0]["given"] = "Zzz"],
			["name_not_in_library", func(r: Dictionary) -> void: r["forbiddenCombinations"][0]["family"] = "Zzz"],
			["duplicate_value", func(r: Dictionary) -> void: r["forbiddenCombinations"].append(r["forbiddenCombinations"][0].duplicate())],
			["given_name_without_family", func(r: Dictionary) -> void: r["forbiddenCombinations"] = r["familyNames"].map(
					func(f: String) -> Dictionary: return {"given": r["givenNames"][3], "family": f})]]:
		var payload := P.payload(S.PERSON_NAMES).duplicate(true)
		case[1].call(payload["items"][0])
		t.eq(S.decode_payload(S.PERSON_NAMES, payload).context.get("reason"), case[0], case[0])


## CONT-002 §2 e DEV-021+022 §4.2: o sobrenome sai só entre os permitidos para o
## prenome. Percorre as 28.800 combinações: restam todas menos as 1.494 proibidas.
func test_forbidden_combinations(t) -> void:
	var items: Array = P.payload(S.PERSON_NAMES)["items"]
	var forbidden := {}
	var by_country := {}
	for i: Dictionary in items:
		by_country[i["countryId"]] = i["forbiddenCombinations"].size()
		for pair: Dictionary in i["forbiddenCombinations"]:
			forbidden["%s|%s|%s" % [i["countryId"], pair["given"], pair["family"]]] = true
	t.eq([forbidden.size(), by_country["country:gb"], by_country["country:br"], by_country["country:za"]], [1494, 133, 106, 4], "proibidas do anexo")
	var libraries := PersonNames.libraries(P.payload(S.PERSON_NAMES))
	var drawn := {}
	var bad := 0
	for c in libraries.size():
		for g: int in 30:
			var size := PersonNames.allowed_families(libraries[c], libraries[c]["given"][g]).size()
			for f in size:
				var draws := C.ScriptedDraws.new([c, g, f])
				var person: Dictionary = PersonNames.draw(libraries, draws).value
				var key := "%s|%s|%s" % [person["countryId"], person["name"]["given"], person["name"]["family"]]
				drawn[key] = true
				bad += 1 if forbidden.has(key) or draws.bounds != [32, 30, size] else 0
	t.eq([drawn.size(), bad], [28800 - 1494, 0], "todas as permitidas, nenhuma proibida, três sorteios")


func _library(items: Array, country: String) -> Array:
	for i: Dictionary in items:
		if i["countryId"] == country:
			return [i["givenNames"][0], i["familyNames"][0]]
	return []


func _payloads() -> Dictionary:
	var out := {}
	for id in S.CATALOG_IDS:
		out[id] = P.payload(id).duplicate(true)
	return out
