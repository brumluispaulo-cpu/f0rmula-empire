extends RefCounted
## DEV-012 T01 e T02 — esquema dos dezenove catálogos novos: tipos novos
## (pontos-base, décimos, listas, `status`/`blockedBy`, `sources`) e controle
## negativo por campo, gerado a partir dos registros reais: ausente, extra,
## nulo, tipo errado, float, fora da faixa, dinheiro não canônico.

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const Manifest := preload("res://persistence/catalogs/catalog_manifest.gd")

const NEW_IDS := [S.SPONSOR_SLOTS, S.COMMERCIAL_REFERENCES, S.RACE_ECONOMY, S.INVESTOR_SETTLEMENT, S.REPUTATION,
		S.INVESTOR_PROFILE_ELIGIBILITY, S.INFLATION, S.CREDIT, S.COST_CAP_SCOPE, S.FACILITY_POLICY, S.FACILITY_CAPACITIES,
		S.STAFF_FUNCTIONS, S.STAFF_SALARY_REFERENCES, S.DRIVER_ATTRIBUTES, S.DRIVER_SALARY_BANDS, S.DRIVER_DEVELOPMENT,
		S.CONTRACT_RULES, S.ACADEMY, S.PROMOTION_RULES]
## CONT-001 (DEV-015).
const SPONSOR_IDS := [S.SPONSOR_SECTORS, S.SPONSORS]
const PEOPLE_IDS := [S.MARKET_RULES, S.PERSON_NAMES]  # DEV-019+020


## Payload físico (dinheiro ainda em string), como sai do arquivo.
static func physical(catalog_id: String) -> Dictionary:
	var path := "res://data/catalogs/v2/" + str(Manifest.CATALOG_FILES[catalog_id])
	return Parser.parse(FileAccess.get_file_as_bytes(path)).value["payload"]


func _refused(t, catalog_id: String, i: int, edit: Callable, label: String, reasons: Array = []) -> void:
	var p := physical(catalog_id)
	edit.call(p["items"][i])
	var r := S.decode_payload(catalog_id, p)
	t.fails(r, Result.INVALID_STATE, label)
	if not r.is_ok and not reasons.is_empty():
		t.is_true(reasons.has(r.context.get("reason")), "%s: motivo %s em %s" % [label, r.context.get("reason"), reasons])


func test_nineteen_new_catalogs_decode(t) -> void:
	t.eq(NEW_IDS.size(), 19, "dezenove catálogos novos")
	t.eq(S.CATALOG_IDS.slice(9), NEW_IDS + SPONSOR_IDS + PEOPLE_IDS + [S.MANAGEMENT_PROFILES, S.RIVAL_TEAMS, S.RIVAL_WORLD_RULES, S.RIVAL_DECISION_RULES], "na ordem canônica, depois dos nove; os da CONT-001, da DEV-019+020, da DEV-025A e da DEV-025B no fim")
	for id: String in NEW_IDS + SPONSOR_IDS + PEOPLE_IDS:
		t.ok(S.decode_payload(id, physical(id)), id)
		var version := 3 if id == S.MARKET_RULES else 2 if id in [S.COMMERCIAL_REFERENCES, S.CREDIT, S.FACILITY_POLICY, S.STAFF_SALARY_REFERENCES, S.PERSON_NAMES, S.ACADEMY, S.DRIVER_DEVELOPMENT] else 1
		t.eq(S.supported_versions(id), [version] as Array[int], "%s: schemaVersion 1, salvo commercial_references (DEV-015), credit (DEV-017), facility_policy (DEV-018), staff_salary_references (DEV-019+020), person_names (DEV-021+022), academy, driver_development e market_rules, na 3 (DEV-023+024)" % id)
	t.eq(S.supported_versions(S.FACILITY_LEVELS), [2] as Array[int], "facility_levels: só a 2")


## Um registro de cada tipo de cada catálogo; todo campo, um a um.
func test_every_field_has_negative_control(t) -> void:
	var fields := 0
	for id: String in NEW_IDS + SPONSOR_IDS + PEOPLE_IDS:
		var seen := {}
		var items: Array = physical(id)["items"]
		for i in items.size():
			var kind := S.prefix_of(items[i]["id"])
			if seen.has(kind):
				continue
			seen[kind] = true
			_refused(t, id, i, func(r: Dictionary) -> void: r["extra"] = 1, "%s/%s: campo extra" % [id, kind], ["unexpected_field"])
			fields += _walk(t, id, i, items[i], [], kind)
		t.eq(seen.keys().size(), S.record_kinds(id).size(), "%s: todos os tipos de registro" % id)
	t.is_true(fields >= 180, "campos exercitados: %d" % fields)


func _walk(t, id: String, i: int, node: Dictionary, path: Array, kind: String) -> int:
	var n := 0
	for field: String in node:
		var here: Array = path + [field]
		var label := "%s/%s.%s" % [id, kind, ".".join(PackedStringArray(here))]
		n += 1
		if not (kind == "driver_growth_limit" and field == "maxAge"):  # único campo opcional: a faixa aberta
			_refused(t, id, i, func(r: Dictionary) -> void: _at(r, path).erase(field), label + " ausente")
		var bad: Array = [null, 1.5, {"x": 1}]
		match typeof(node[field]):
			TYPE_INT:
				bad += [-1001, 1000001, "1", true, float(node[field])]
			TYPE_STRING:
				bad += [5, "", " x", "0123", "-1", "9223372036854775808"] if field.ends_with("Cents") else [5, "", " x"]
			TYPE_BOOL:
				bad += [1, "true"]
			TYPE_ARRAY:
				bad += ["x", [null], [[]], node[field] + ["zzz"]]
				if not (node[field] as Array).is_empty():
					bad.append([])
					# Objeto repetido em lista é regra de conjunto (duplicate_reference, T03).
					if typeof(node[field][0]) != TYPE_DICTIONARY:
						bad.append(node[field] + [node[field][0]])
			TYPE_DICTIONARY:
				bad.append([])
				n += _walk(t, id, i, node[field], here, kind)
		for v: Variant in bad:
			_refused(t, id, i, func(r: Dictionary) -> void: _at(r, path)[field] = v, "%s = %s" % [label, str(v)])
	return n


static func _at(record: Dictionary, path: Array) -> Dictionary:
	var d := record
	for k: String in path:
		d = d[k]
	return d


func test_unit_ranges(t) -> void:
	for c: Array in [["annualRateBp", 0, true], ["annualRateBp", 1000000, true], ["annualRateBp", -1, false], ["annualRateBp", 1000001, false]]:
		var p := physical(S.INFLATION)
		p["items"][0][c[0]] = c[1]
		t.eq(S.decode_payload(S.INFLATION, p).is_ok, c[2], "Bp %d" % c[1])
	for c: Array in [[-1000, true], [1000, true], [-1001, false], [1001, false]]:
		var p := physical(S.REPUTATION)
		p["items"][-1]["deltaTenths"] = c[0]
		t.eq(S.decode_payload(S.REPUTATION, p).is_ok, c[1], "Tenths %d" % c[0])


func test_status_and_blockers(t) -> void:
	var last: int = (physical(S.REPUTATION)["items"] as Array).size() - 1
	_refused(t, S.REPUTATION, last, func(r: Dictionary) -> void: r["status"] = "dormant", "dormant sem motivo", ["status_blockers_mismatch"])
	_refused(t, S.REPUTATION, last, func(r: Dictionary) -> void: r["blockedBy"] = ["Q02"], "active com motivo", ["status_blockers_mismatch"])
	_refused(t, S.RACE_ECONOMY, 0, func(r: Dictionary) -> void: r["status"] = "active", "dormant virando active", ["status_blockers_mismatch"])
	_refused(t, S.FACILITY_POLICY, 0, func(r: Dictionary) -> void: r["saleInflationCorrection"]["status"] = "active", "situação aninhada", ["status_blockers_mismatch"])
	_refused(t, S.RACE_ECONOMY, 0, func(r: Dictionary) -> void: r["status"] = "paused", "situação fora do enum", ["invalid_enum"])
	var many := range(1, 10).map(func(n: int) -> String: return "Q%02d" % n)
	_refused(t, S.RACE_ECONOMY, 0, func(r: Dictionary) -> void: r["blockedBy"] = many, "nove bloqueios", ["wrong_item_count"])


func test_decision_id_format(t) -> void:
	var good := ["029A.09", "018F.01", "029E.2.17", "GP-03", "DP-07", "Q02", "DESIGN-001", "NOME-001", "ORG-D02a", "CONS-C01",
			"UX-INV-01", "ECO-003-D22"]
	var p := physical(S.INFLATION)
	p["items"][0]["sources"] = good
	t.ok(S.decode_payload(S.INFLATION, p), "formatos do registro")
	for bad: String in ["029a.09", "029A.9", "29A.09", "GP-3", "Q2", "design-001", "029A.09 ", "029A.09\n", "0.4.0", "V2-B12", "LAB-003", "GDD §2", "x029A.09"]:
		_refused(t, S.INFLATION, 0, func(r: Dictionary) -> void: r["sources"] = [bad], "fonte %s" % bad.c_escape(), ["invalid_decision_id"])
	for ok: String in ["GP-06", "0.4.0", "V2-N03", "V2-B12"]:
		var b := physical(S.RACE_ECONOMY)
		b["items"][0]["blockedBy"] = [ok]
		t.ok(S.decode_payload(S.RACE_ECONOMY, b), "bloqueio %s" % ok)
	_refused(t, S.RACE_ECONOMY, 0, func(r: Dictionary) -> void: r["blockedBy"] = ["em breve"], "bloqueio em texto livre", ["invalid_decision_id"])
	_refused(t, S.INFLATION, 0, func(r: Dictionary) -> void: r["sources"] = ["029A.19", "029A.19"], "fonte repetida", ["duplicate_value"])


func test_record_kinds_and_counts(t) -> void:
	var cases := {
		S.REPUTATION: "reputation_band:outra", S.COST_CAP_SCOPE: "cost_cap_policy:outra",
		S.STAFF_FUNCTIONS: "department:outro", S.DRIVER_SALARY_BANDS: "driver_salary_policy:outra",
	}
	for id: String in cases:
		var p := physical(id)
		for r: Dictionary in p["items"].duplicate():
			if S.prefix_of(r["id"]) == S.prefix_of(cases[id]):
				var copy := r.duplicate(true)
				copy["id"] = cases[id].to_lower()
				if copy.has("order"):
					copy["order"] = 99
				p["items"].append(copy)
				break
		t.eq(S.decode_payload(id, p).context.get("reason"), "wrong_item_count", "%s: registro a mais de contagem fixa" % id)
	_refused(t, S.REPUTATION, 0, func(r: Dictionary) -> void: r["id"] = "category:f3000", "tipo de registro estranho", ["unknown_record_kind"])
	for size: Array in [[S.SPONSOR_SLOTS, 7], [S.DRIVER_ATTRIBUTES, 16]]:
		var p := physical(size[0])
		t.eq(p["items"].size(), size[1], "%s: tamanho" % size[0])
		p["items"].pop_back()
		t.eq(S.decode_payload(size[0], p).context.get("reason"), "wrong_item_count", "%s: registro a menos" % size[0])
	_refused(t, S.RACE_ECONOMY, 0, func(r: Dictionary) -> void: r["racePrizeByPositionCents"].pop_back(), "nove prêmios", ["wrong_item_count"])
	_refused(t, S.CREDIT, 0, func(r: Dictionary) -> void: r["termsMonths"] = [12, 24], "dois prazos", ["wrong_item_count"])
	_refused(t, S.FACILITY_CAPACITIES, 1, func(r: Dictionary) -> void: r["level"] = 2, "nível diferente do ID", ["id_level_mismatch"])
	_refused(t, S.INFLATION, 0, func(r: Dictionary) -> void: r["appliesTo"] = ["prices"], "lista fechada incompleta", ["invalid_fixed_list"])
	_refused(t, S.INFLATION, 0, func(r: Dictionary) -> void: r["appliesTo"][0] = &"new_offers", "StringName sem coerção", ["invalid_fixed_list"])


## T06 — int64 inteiro em todos os campos de dinheiro, inclusive em lista.
func test_money_limits(t) -> void:
	var p := physical(S.RACE_ECONOMY)
	p["items"][0]["racePrizeByPositionCents"][0] = "9223372036854775807"
	p["items"][0]["constructorsPrizeMaxCents"] = "9223372036854775807"
	var r := S.decode_payload(S.RACE_ECONOMY, p)
	t.ok(r, "máximo de int64")
	t.eq([r.value["items"][0]["racePrizeByPositionCents"][0], r.value["items"][0]["constructorsPrizeMaxCents"]],
			[9223372036854775807, 9223372036854775807], "exato")
	for bad: Variant in [1, "0", "01", "1.0", "+1", "9223372036854775808"]:
		_refused(t, S.RACE_ECONOMY, 0, func(rec: Dictionary) -> void: rec["racePrizeByPositionCents"][3] = bad, "prêmio %s" % str(bad))
