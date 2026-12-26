extends RefCounted
## DEV-022 T01 — geração dos pilotos (J1, J2, J4), regras no catálogo e
## sobrenomes femininos da CONT-002 rev. 2.1. Alvos das M1, M3, M13 e M15.

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const SetValidator := preload("res://core/domain/catalogs/catalog_set_validator.gd")
const Drivers := preload("res://core/domain/market/driver_generation.gd")
const Staff := preload("res://core/domain/market/market_generation.gd")
const PersonNames := preload("res://core/domain/people/person_names.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const BANDS := {"rookie": 30, "prospect": 40, "experienced": 50, "elite": 60, "exceptional": 70}
const NEUTRAL := [10, 0, 5, 5]


## 20 carreiras: 600 pilotos, 9.600 atributos.
func test_every_band(t) -> void:
	var today := {"season": 1, "month": 1, "day": 1}
	var bad: Array = []
	var seen := {"gains": {}, "values": {}, "potentials": {}, "capped": 0, "different": 0, "ages": {}}
	for n in 20:
		var got: Array = Drivers.generate(P.market_slice(), D.at(1, 1), P.stream("pilotos:%d" % n)).value
		var bands: Array = []
		for key: String in BANDS:
			for _i in 6:
				bands.append("driver_salary_band:" + key)
		t.eq(got.map(func(d: Dictionary) -> String: return d["band"]), bands, "6 por faixa, em ordem")
		for d: Dictionary in got:
			var low: int = BANDS[d["band"].get_slice(":", 1)]
			var age := PeopleSection.age(d, today)
			seen["ages"][age] = true
			for i in 16:
				var value: int = d["values"][i]
				var gain: int = d["potentials"][i] - value
				if value < low or value > low + 20 or gain < 0 or gain > 15 or d["potentials"][i] > 100 or absi(d["valueOffsets"][i]) > 5 \
						or absi(d["potentialOffsets"][i]) > 5 or age < 18 or age > 36:
					bad.append([d["band"], i, value, d["potentials"][i], age])
				seen["gains"][gain] = true
				seen["values"][value] = true
				seen["potentials"][d["potentials"][i]] = true
				seen["different"] += 1 if d["valueOffsets"][i] != d["potentialOffsets"][i] else 0
	t.eq(bad, [], "valor no intervalo da faixa, potencial de 0 a 15 acima e até 100, desvios de −5 a 5, 18 a 36 anos")
	t.eq([seen["gains"].size(), seen["values"].has(30), seen["values"].has(90), seen["potentials"].has(100)], [16, true, true, true], "os extremos aparecem")
	t.is_true(seen["ages"].has(18) and seen["ages"].has(36), "idades %s" % [seen["ages"].keys()])
	t.is_true(seen["different"] > 8000, "desvio próprio do potencial (O-01): %d de 9.600 diferentes" % seen["different"])


## Quatro sorteios da pessoa e quatro por atributo, na ordem do catálogo.
func test_draw_order(t) -> void:
	var values: Array = []
	for i in 30:
		values += [0, 0, 0, [0, 19 * 365 - 1][i % 2]] + [20, 15, 0, 10]
		for _n in 15:
			values += NEUTRAL
	var draws := C.ScriptedDraws.new(values)
	var got: Array = Drivers.generate(P.market_slice(), D.at(1, 1), draws).value
	var families := PersonNames.allowed_families(P.market_slice()["countries"][0], P.market_slice()["countries"][0]["given"][0]).size()
	t.eq(draws.bounds.slice(0, 12), [32, 30, families, 19 * 365, 21, 16, 11, 11, 21, 16, 11, 11], "limites dos sorteios")
	t.eq(draws.bounds.size(), 30 * 68, "68 por piloto")
	var best: Dictionary = got[29]
	t.eq([best["values"][0], best["potentials"][0], best["valueOffsets"][0], best["potentialOffsets"][0]], [90, 100, -5, 5], "potencial limitado a 100")
	t.eq([got[0]["values"].slice(0, 2), got[0]["potentials"].slice(0, 2)], [[50, 40], [65, 40]], "primeira faixa")
	t.eq([got[0]["bornDay"], got[1]["bornDay"]], [-18 * 365, 1 - 37 * 365], "18 anos hoje e 37 amanhã")


## Mesma conta fora do Godot (relatório): depois dos 105, no mesmo fluxo.
func test_golden(t) -> void:
	var draws: RefCounted = P.Production.random_source({"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 785254918}).value
	Staff.generate(P.market_slice(), D.at(1, 1), draws)
	t.eq(draws.capture_state()["state"], 220159663, "estado depois dos funcionários: o mesmo da DEV-020")
	var got: Array = Drivers.generate(P.market_slice(), D.at(1, 1), draws).value
	t.eq([got[0]["name"], got[0]["countryId"], got[0]["bornDay"]], [{"given": "Chiara", "family": "Caruso"}, "country:it", -8464], "primeiro piloto")
	t.eq([got[0]["values"], got[0]["potentials"], got[0]["valueOffsets"], got[0]["potentialOffsets"]], [[46, 36, 41, 45, 46, 42, 33, 39, 38, 32, 34, 35, 49, 39, 34, 43],
			[46, 46, 44, 48, 50, 42, 46, 48, 44, 40, 43, 41, 58, 50, 45, 58], [1, -1, -4, -3, 4, 5, 0, -4, -1, -3, 4, 1, -1, 4, -3, 3],
			[-2, 5, 3, -3, 4, -3, -2, 1, -1, 0, 1, -5, -4, -5, 4, 1]], "atributos dele")
	t.eq([got[29]["name"], got[29]["values"].slice(0, 5), got[29]["potentials"].slice(0, 5)],
			[{"given": "Camilo", "family": "Fuentes"}, [75, 90, 76, 86, 90], [79, 100, 82, 89, 100]], "último")
	t.eq(draws.capture_state()["state"], 58791026, "estado final")


func test_failed_draw(t) -> void:
	for after: int in [0, 3, 4, 7]:
		var values: Array = [0, 0, 0, 0, 0, 0, 0, 0].slice(0, after)
		var made := Drivers.generate(P.market_slice(), D.at(1, 1), Short.new(values))
		t.eq([made.is_ok, made.context.get("reason")], [false, "sem_sorteio"], "falha no sorteio %d" % after)


class Short extends "res://core/contracts/ports/random_source_port.gd":
	var left: Array
	func _init(values: Array) -> void:
		left = values
	func next_int(_bound: Variant) -> Result:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "sem_sorteio"}) if left.is_empty() else Result.success(left.pop_front())


func test_catalog_rules(t) -> void:
	var rules: Dictionary = P.market_slice()["drivers"]
	t.eq([rules["freePerBand"], rules["minAge"], rules["maxAge"], rules["maxPotentialGain"], rules["uncertainty"], rules["attributes"]], [6, 18, 36, 15, 5, 16],
			"do catálogo; idade mínima e incerteza de driver_development (C6)")
	for case: Array in [["free_drivers_mismatch", {"freeDrivers": 29}], ["range_inverted", {"maxAge": 17}], ["references_incomplete", {"attributeRanges": []}]]:
		var payloads := _payloads()
		payloads[S.MARKET_RULES]["items"][1].merge(case[1], true)
		t.eq(SetValidator.validate(payloads).context.get("reason"), case[0], str(case[1]))
	for change: Callable in [func(r: Array) -> void: r[0]["maxValue"] = r[0]["minValue"], func(r: Array) -> void: r.reverse()]:
		var payloads := _payloads()
		change.call(payloads[S.MARKET_RULES]["items"][1]["attributeRanges"])
		t.eq(SetValidator.validate(payloads).is_ok, false, "intervalos por faixa")


## CONT-002 rev. 2.1: forma feminina na segunda metade dos prenomes, só em cz e pl.
func test_feminine_family_names(t) -> void:
	var items: Array = P.payload(S.PERSON_NAMES)["items"]
	t.eq(items.filter(func(i: Dictionary) -> bool: return i.has("familyNamesFeminine")).map(func(i: Dictionary) -> String: return i["countryId"]),
			["country:pl", "country:cz"], "os dois países")
	var libraries := PersonNames.libraries(P.payload(S.PERSON_NAMES))
	for i in libraries.size():
		var row: Dictionary = libraries[i]
		var inflected: bool = row["countryId"] in ["country:cz", "country:pl"]
		for g in 30:
			var from: Array = items.filter(func(r: Dictionary) -> bool: return r["countryId"] == row["countryId"])[0][
					"familyNamesFeminine" if inflected and g >= 15 else "familyNames"]
			var allowed := PersonNames.allowed_families(row, row["given"][g])
			if not allowed.all(func(f: String) -> bool: return from.has(f)) or allowed.size() + row["forbidden"].get(row["given"][g], []).size() != 30:
				t.eq(allowed, from, "%s, %s" % [row["countryId"], row["given"][g]])
	var czech: Dictionary = items.filter(func(r: Dictionary) -> bool: return r["countryId"] == "country:cz")[0]
	t.eq(czech["familyNamesFeminine"][czech["familyNames"].find("Beneš")], "Benešová", "mesma posição nas duas listas")
	for case: Array in [["name_not_in_library", func(r: Dictionary) -> void: r["forbiddenCombinations"].append({"given": r["givenNames"][20], "family": r["familyNames"][0]})],
			["wrong_item_count", func(r: Dictionary) -> void: r["familyNamesFeminine"].pop_back()],
			["duplicate_value", func(r: Dictionary) -> void: r["familyNamesFeminine"][1] = r["familyNamesFeminine"][0]]]:
		var payload := P.payload(S.PERSON_NAMES).duplicate(true)
		case[1].call(payload["items"][items.find(czech)])
		t.eq(S.decode_payload(S.PERSON_NAMES, payload).context.get("reason"), case[0], case[0])


func _payloads() -> Dictionary:
	var out := {}
	for id in S.CATALOG_IDS:
		out[id] = P.payload(id).duplicate(true)
	return out
