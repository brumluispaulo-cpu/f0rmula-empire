extends RefCounted
## DEV-025A T01 — catálogos das rivais: contagens da CONT-003, referências,
## unicidade, pesos, capital e a versão sem suporte.

const Result := preload("res://core/contracts/result.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Rules := preload("res://core/domain/catalogs/catalog_content_rules.gd")
const RivalSlice := preload("res://core/domain/rivals/rival_slice.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")
const Parser := preload("res://persistence/catalogs/strict_json_parser.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")


func _count(items: Array, field: String, category: String) -> Dictionary:
	var out := {}
	for i: Dictionary in items:
		if i["categoryId"] == category:
			out[i[field].get_slice(":", 1)] = out.get(i[field].get_slice(":", 1), 0) + 1
	return out


func test_the_41_teams(t) -> void:
	var teams: Array = P.payload(S.RIVAL_TEAMS)["items"]
	t.eq([teams.size(), P.payload(S.MANAGEMENT_PROFILES)["items"].size()], [41, 6], "41 equipes, seis perfis")
	# Conservador, equilibrado, comercial, formador, inovador e agressivo; do investidor,
	# de conservador a elite (CONT-003).
	for row: Array in [[R.BRONZE, [2, 3, 3, 3, 2, 2], [3, 3, 3, 3, 3]], [R.SILVER, [2, 2, 3, 3, 2, 2], [2, 3, 3, 3, 3]],
			[R.GOLD, [2, 2, 2, 2, 2, 2], [2, 2, 3, 3, 2]]]:
		var management := _count(teams, "managementProfileId", row[0])
		var investors := _count(teams, "investorProfileId", row[0])
		t.eq(["conservative", "balanced", "commercial", "developer", "innovative", "aggressive"].map(func(k: String) -> int: return management[k]), row[1],
				"%s: administração" % row[0])
		t.eq(["conservative", "moderate", "competitive", "ambitious", "elite"].map(func(k: String) -> int: return investors[k]), row[2], "%s: investidores" % row[0])
	for field: String in ["id", "name", "order"]:
		var seen := {}
		for team: Dictionary in teams:
			seen[team[field]] = true
		t.eq(seen.size(), 41, "%s único" % field)
	t.is_true(teams.all(func(i: Dictionary) -> bool: return i["primaryColor"] != i["secondaryColor"] and i["foundedYear"] > 1900), "cores e fundação")


func _edited(file: String, edit: Callable) -> RefCounted:
	var source := Cases.real_source()
	var doc: Dictionary = Parser.parse(source.files[file]).value
	edit.call(doc["payload"]["items"])
	source.set_text(file, JSON.stringify(doc, "  ", false))
	return source


## Uma adulteração por regra: motivo e registro.
func test_each_rule_refuses(t) -> void:
	var teams := "rival_teams.json"
	var world := "rival_world_rules.json"
	for case: Array in [
			["reference_not_found", teams, func(i: Array) -> void: i[0]["countryId"] = "country:xx"],
			["reference_not_found", teams, func(i: Array) -> void: i[0]["managementProfileId"] = "management_profile:none"],
			["reference_not_found", world, func(i: Array) -> void: i[0]["initialFacilityIds"][0] = "facility:none"],
			["rival_name_taken", teams, func(i: Array) -> void: i[0]["name"] = P.payload(S.SPONSORS)["items"][0]["name"].to_upper()],
			["rival_reputation_mismatch", teams, func(i: Array) -> void: i[0]["initialReputation"] += 1],
			["rival_count_mismatch", teams, func(i: Array) -> void: i[0]["managementProfileId"] = "management_profile:conservative"],
			["rival_count_mismatch", teams, func(i: Array) -> void: i[0]["investorProfileId"] = "investor_profile:moderate"],
			["rival_investor_repeated", teams, func(i: Array) -> void: i[1]["investorId"] = i[0]["investorId"]],
			["content_count_mismatch", teams, func(i: Array) -> void: i.pop_back()],
			["invalid_color", teams, func(i: Array) -> void: i[0]["primaryColor"] = "#c8102e"],
			["same_colors", teams, func(i: Array) -> void: i[0]["secondaryColor"] = i[0]["primaryColor"]],
			["weights_total", world, func(i: Array) -> void: i[0]["bandWeights"][0]["staffBp"][0] += 1],
			["weights_total", world, func(i: Array) -> void: i[0]["bandWeights"][0]["titularBp"][0]["weightBp"] += 1],
			["references_incomplete", world, func(i: Array) -> void: i[0]["bandWeights"][0]["titularBp"].reverse()],
			["rival_capital_below_opening", "investor_profiles.json", func(i: Array) -> void: i[0]["categoryReferences"][2]["capitalCents"] = "100000000"]]:
		var opened := Cases.open(_edited(case[1], case[2]))
		t.eq([opened.is_ok, opened.context.get("reason")], [false, case[0]], "%s em %s" % [case[0], case[1]])
	t.ok(Cases.open(_edited(teams, func(_i: Array) -> void: pass)), "sem alteração, abre")
	# Outra regra já fixa o nível máximo de cada instalação nesta versão: esta só vale para a próxima.
	var payloads := {}
	for id: String in S.CATALOG_IDS:
		payloads[id] = P.payload(id)
	t.ok(Rules._check_rival_openings({}, payloads), "controle")
	for f: Dictionary in payloads[S.FACILITIES]["items"]:
		if f["id"] == "facility:research_aero":
			f["maxLevel"] = 4
	t.eq(Rules._check_rival_openings({}, payloads).context["reason"], "rival_facility_above_max_level", "centro sem o nível da Gold")


## O capital cobre as instalações da abertura, e o recorte recusa regra inativa.
func test_capital_and_slice(t) -> void:
	for team: Dictionary in R.world()["teams"]:
		var spent := 0
		for f: Dictionary in team["facilities"]:
			spent += f["costCents"]
		t.is_true(team["investor"]["capitalCents"] > spent, "%s: capital cobre a abertura" % team["teamId"])
	var slice := R.slice()
	t.is_true(slice.is_read_only() and slice["teams"].is_read_only(), "recorte travado")
	var world: Dictionary = P.payload(S.RIVAL_WORLD_RULES)
	world["items"][0]["status"] = "proposed"
	var refused := RivalSlice.build(P.payload(S.RIVAL_TEAMS), world, P.payload(S.INVESTORS), P.payload(S.INVESTOR_PROFILES), P.payload(S.FACILITIES), P.payload(S.RIVAL_DECISION_RULES),
			slice["rules"])
	t.eq([refused.code, refused.context["reason"]], [Result.NOT_IMPLEMENTED, "rival_rules_unsupported"], "regra não aprovada não gera mundo")
