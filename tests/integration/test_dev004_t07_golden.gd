extends RefCounted
## DEV-004 T07 — golden data: os valores aprovados (DEV-004 §4, GDD
## consolidado; DEV-012 §5.1 e §7.5 nos nove migrados) lidos pelo leitor real são exatamente estes, sem registros a
## mais. Os testes podem repetir valores de referência; o runtime não.

const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")

var _reader


func _items(t, catalog_id: String) -> Array:
	if _reader == null:
		var r = Reader.open_default()
		t.ok(r, "conjunto real abre")
		_reader = r.value
	return _reader.read_catalog(catalog_id).value["payload"]["items"]


func _ids(items: Array) -> Array:
	return items.map(func(i): return i["id"])


func test_categories(t) -> void:
	var items := _items(t, "catalog:categories")
	t.eq(_ids(items), ["category:f3000", "category:f2000", "category:f1000"], "três categorias, ordem")
	var expected := [
		["Empire Bronze", "Empire Bronze", 1, 16, 1, 2500000000, true],
		["Empire Silver", "Empire Silver", 2, 14, 3, 7500000000, false],
		["Empire Gold", "Empire Gold", 3, 12, 5, 20000000000, false],
	]
	for i in 3:
		var c: Dictionary = items[i]
		var e: Array = expected[i]
		t.eq([c["namePtBr"], c["nameEn"], c["tier"], c["gridSize"], c["minimumCoreFacilityLevel"], c["annualCostCapCents"], c["entryCategory"]],
				e, "categoria %s" % c["id"])
		t.eq([c["order"], c["titularSlotsPerTeam"], c["reserveSlotsPerTeam"], c["carsPerTeam"], c["racesPerSeason"]],
				[i + 1, 2, 2, 2, 24], "%s: vagas, carros e corridas" % c["id"])


func test_countries(t) -> void:
	var items := _items(t, "catalog:countries")
	var codes := "BR AR CL CO MX US CA GB IE FR ES PT IT DE NL BE CH AT SE FI NO DK PL CZ JP KR CN IN AU NZ ZA AE".split(" ")
	t.eq(items.size(), 32, "32 países")
	for i in items.size():
		var c: Dictionary = items[i]
		t.eq([c["isoAlpha2"], c["id"], c["order"]], [codes[i], "country:" + codes[i].to_lower(), i + 1], "país %d" % (i + 1))
		t.eq(c.keys(), ["id", "order", "namePtBr", "nameEn", "isoAlpha2"], "%s: sem bônus, custo ou restrição" % c["id"])
	t.eq([items[0]["namePtBr"], items[0]["nameEn"]], ["Brasil", "Brazil"], "Brasil")
	t.eq([items[23]["namePtBr"], items[23]["nameEn"]], ["República Tcheca", "Czech Republic"], "República Tcheca")
	t.eq([items[31]["namePtBr"], items[31]["nameEn"]], ["Emirados Árabes Unidos", "United Arab Emirates"], "Emirados")


func test_investor_profiles_capital_and_targets(t) -> void:
	var items := _items(t, "catalog:investor_profiles")
	var expected := {
		"investor_profile:conservative": ["Conservador", [[1000000000, 12], [3000000000, 11], [8000000000, 9]]],
		"investor_profile:moderate": ["Moderado", [[1500000000, 9], [4500000000, 8], [12000000000, 7]]],
		"investor_profile:competitive": ["Competitivo", [[2000000000, 6], [6000000000, 5], [16000000000, 5]]],
		"investor_profile:ambitious": ["Ambicioso", [[2500000000, 3], [7500000000, 3], [20000000000, 2]]],
		"investor_profile:elite": ["Elite", [[3000000000, 1], [9000000000, 1], [24000000000, 1]]],
	}
	t.eq(_ids(items), expected.keys(), "cinco perfis na ordem 1–5")
	for p: Dictionary in items:
		var e: Array = expected[p["id"]]
		t.eq(p["namePtBr"], e[0], "%s: nome" % p["id"])
		var refs: Array = p["categoryReferences"]
		var got := refs.map(func(r): return [r["capitalCents"], r["targetConstructorsPosition"]])
		t.eq(got, e[1], "%s: 5×3 capitais (centavos) e metas" % p["id"])
		t.eq(refs.map(func(r): return r["categoryId"]), ["category:f3000", "category:f2000", "category:f1000"], "%s: categorias" % p["id"])


func test_investors_15_identities_5_offers(t) -> void:
	var items := _items(t, "catalog:investors")
	var expected := [
		["investor:arvenor", "Arvenor Capital", "investor_profile:conservative"],
		["investor:velmora", "Velmora Participações", "investor_profile:moderate"],
		["investor:torvian", "Torvian Ventures", "investor_profile:competitive"],
		["investor:naverix", "Naverix Investimentos", "investor_profile:ambitious"],
		["investor:orvantis", "Orvantis Capital", "investor_profile:elite"],
		["investor:selvarin", "Selvarin Capital", null], ["investor:merovex", "Merovex Partners", null],
		["investor:caldorin", "Caldorin Investimentos", null], ["investor:bravelyn", "Bravelyn Holdings", null],
		["investor:alveriq", "Alveriq Ventures", null], ["investor:novarven", "Novarven Partners", null],
		["investor:quintorel", "Quintorel Capital", null], ["investor:dravessa", "Dravessa Participações", null],
		["investor:veridorn", "Veridorn Investments", null], ["investor:lorvatek", "Lorvatek Holdings", null],
	]
	t.eq(items.size(), 15, "15 identidades")
	for i in items.size():
		var inv: Dictionary = items[i]
		t.eq([inv["id"], inv["namePtBr"], inv["nameEn"], inv["initialOfferProfileId"]], [expected[i][0], expected[i][1], expected[i][1], expected[i][2]], "investidor %d" % (i + 1))
		t.eq(inv.keys(), ["id", "order", "namePtBr", "nameEn", "initialOfferProfileId"], "%s: sem capital, meta, nacionalidade ou contrato" % inv["id"])


func test_facilities_and_totals(t) -> void:
	var items := _items(t, "catalog:facilities")
	var expected := [
		["headquarters", "Sede administrativa", 250000, 5000, true], ["factory", "Fábrica", 650000, 12000, true],
		["garage", "Garagem", 350000, 8000, true], ["warehouse", "Almoxarifado", 150000, 3000, true],
		["wind_tunnel", "Túnel de vento", 1200000, 20000, false], ["supercomputer", "Supercomputador", 900000, 15000, false],
		["training_center", "Centro de treinamento", 200000, 4000, false], ["research_aero", "Pesquisa: aerodinâmica", 350000, 6000, false],
		["research_body", "Pesquisa: carroceria", 300000, 5000, false], ["research_power", "Pesquisa: unidade de potência", 500000, 8000, false],
		["research_hybrid", "Pesquisa: sistemas híbridos", 450000, 7000, false], ["research_transmission", "Pesquisa: transmissão", 300000, 5000, false],
		["research_chassis", "Pesquisa: chassi e suspensão", 350000, 6000, false], ["research_auxiliary", "Pesquisa: sistemas auxiliares", 250000, 4000, false],
	]
	t.eq(items.size(), 14, "14 instalações")
	var build_core := 0
	var maintenance_core := 0
	for i in items.size():
		var f: Dictionary = items[i]
		var e: Array = expected[i]
		t.eq([f["id"], f["namePtBr"], f["baseBuildCents"], f["baseMonthlyMaintenanceCents"], f["mandatoryCore"], f["maxLevel"]],
				["facility:" + e[0], e[1], e[2] * 100, e[3] * 100, e[4], 5 if e[0] == "warehouse" else 10], "instalação %s" % e[0])
		if f["mandatoryCore"]:
			build_core += f["baseBuildCents"]
			maintenance_core += f["baseMonthlyMaintenanceCents"]
	t.eq(build_core, 140000000, "quatro obrigatórias no nível 1: US$ 1.400.000")
	t.eq(maintenance_core, 2800000, "manutenção mensal das obrigatórias: US$ 28.000")


func test_facility_levels(t) -> void:
	var items := _items(t, "catalog:facility_levels")
	var table := [[10000, 15], [11250, 20], [15000, 25], [18750, 30], [22500, 40], [30000, 50], [37500, 60], [45000, 75], [60000, 90], [75000, 120]]
	t.eq(items.size(), 10, "dez níveis")
	for i in items.size():
		var l: Dictionary = items[i]
		t.eq([l["id"], l["level"], l["incrementalBuildBp"], l["buildDays"]], ["facility_level:%d" % (i + 1), i + 1, table[i][0], table[i][1]], "nível %d" % (i + 1))


func test_symbols_liveries_defaults(t) -> void:
	var symbols := _items(t, "catalog:identity_symbols")
	t.eq(symbols.map(func(s): return [s["id"], s["namePtBr"], s["nameEn"], s["geometryKey"], s["colorSlots"]]), [
		["symbol:chevron", "Chevron", "Chevron", "chevron", ["primary", "secondary"]],
		["symbol:diamond", "Losango", "Diamond", "diamond", ["primary", "secondary"]],
		["symbol:hexagon", "Hexágono", "Hexagon", "hexagon", ["primary", "secondary"]],
		["symbol:orbit", "Órbita", "Orbit", "orbit", ["primary", "secondary"]],
		["symbol:wing", "Asa", "Wing", "wing", ["primary", "secondary"]],
		["symbol:bolt", "Raio", "Bolt", "bolt", ["primary", "secondary"]],
		["symbol:shield", "Escudo", "Shield", "shield", ["primary", "secondary"]],
		["symbol:apex", "Ápice", "Apex", "apex", ["primary", "secondary"]],
	], "oito símbolos")
	var liveries := _items(t, "catalog:livery_templates")
	t.eq(liveries.map(func(s): return [s["id"], s["namePtBr"], s["nameEn"], s["patternKey"]]), [
		["livery:solid", "Sólida", "Solid", "solid"], ["livery:stripe", "Faixa", "Stripe", "stripe"],
		["livery:diagonal", "Diagonal", "Diagonal", "diagonal"], ["livery:split", "Dividida", "Split", "split"],
	], "quatro modelos de pintura")
	var defaults := _items(t, "catalog:career_defaults")
	t.eq(defaults, [{"id": "career_defaults:standard", "entryCategoryId": "category:f3000", "initialSeason": 1,
			"startMonth": 1, "startDay": 1, "initialReputation": 10}], "padrões iniciais, sem caixa, ano, seed ou save")
