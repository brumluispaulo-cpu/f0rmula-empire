extends RefCounted
## CONT-001 (DEV-015) — os 60 patrocinadores no catálogo de produção: regras de
## conjunto, cada uma com o negativo, e uso pela carreira nova.

const Result := preload("res://core/contracts/result.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


func test_published_set(t) -> void:
	var sectors := C.items(S.SPONSOR_SECTORS)
	var sponsors := C.items(S.SPONSORS)
	t.eq([sectors.size(), sponsors.size()], [12, 60], "12 setores, 60 marcas")
	var names := {}
	for sector: Dictionary in sectors:
		t.eq(sponsors.filter(func(s: Dictionary) -> bool: return s["sectorId"] == sector["id"]).size(), 5, "cinco em %s" % sector["namePtBr"])
	for s: Dictionary in sponsors:
		names[s["name"].to_lower()] = true
	t.eq([names.size(), sponsors.all(func(s: Dictionary) -> bool: return s["status"] == "active")], [60, true], "nomes distintos, todos ativos")
	for other: Dictionary in C.items(S.INVESTORS):
		t.is_false(names.has(other["namePtBr"].to_lower()), "não repete investidor: %s" % other["namePtBr"])


func _reject(t, file: String, edit: Callable, reason: String, label: String) -> void:
	var source = Cases.real_source()
	var doc: Dictionary = Parser.parse(source.files[file]).value
	edit.call(doc["payload"]["items"])
	source.set_text(file, JSON.stringify(doc, "  ", false))
	Cases.expect_reject(t, source, Result.INVALID_STATE, reason, label, file)


func test_set_rules(t) -> void:
	var put := func(key: String, value: Variant) -> Callable: return func(items: Array) -> void: items[0][key] = value
	_reject(t, "sponsors.json", put.call("sectorId", "sponsor_sector:outro"), "reference_not_found", "setor desconhecido")
	_reject(t, "sponsors.json", put.call("countryId", "country:zz"), "reference_not_found", "país desconhecido")
	_reject(t, "sponsors.json", put.call("name", C.items(S.INVESTORS)[0]["namePtBr"].to_upper()), "sponsor_name_taken", "nome de investidor")
	_reject(t, "sponsors.json", put.call("name", C.items(S.SPONSORS)[1]["name"]), "duplicate_value", "nome repetido")
	_reject(t, "sponsors.json", func(items: Array) -> void: items.pop_back(), "content_count_mismatch", "59 marcas")
	_reject(t, "sponsor_sectors.json", func(items: Array) -> void: items[0]["namePtBr"] = items[1]["namePtBr"], "duplicate_value", "setor repetido")
	var source = Cases.real_source()
	var doc: Dictionary = Parser.parse(source.files["sponsors.json"]).value
	doc["payload"]["items"][0]["sectorId"] = doc["payload"]["items"][-1]["sectorId"]
	source.set_text("sponsors.json", JSON.stringify(doc, "  ", false))
	Cases.expect_reject(t, source, Result.INVALID_STATE, "sponsors_per_sector_mismatch", "6 num setor e 4 no outro", "sponsor_sectors.json")


func test_new_career_uses_them(t) -> void:
	var s := M.created(M.production())
	var ids := C.items(S.SPONSORS).map(func(x: Dictionary) -> String: return x["id"])
	var offers: Array = C.section(s)["offers"]
	t.eq([offers.size(), C.ask(s, "offers").value["catalogMissing"]], [14, false], "14 ofertas")
	t.is_true(offers.all(func(o: Dictionary) -> bool: return ids.has(o["sponsorId"])), "marcas do catálogo")
