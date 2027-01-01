extends RefCounted
## DEV-025B T01 e T02 — o catálogo da política e quanto cada rival pode gastar. Alvos
## das M1, M2 e M35.

const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const Budget := preload("res://core/domain/rivals/rival_budget.gd")
const RivalSlice := preload("res://core/domain/rivals/rival_slice.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

const AT := {"season": 1, "month": 3, "day": 1, "hour": 0}


## Os números da §4.1 e a tabela de pesos da §4.5 (R-02).
func test_catalog(t) -> void:
	var item: Dictionary = P.payload(S.RIVAL_DECISION_RULES)["items"][0]
	t.eq([item["levelsAboveMinimum"], item["maxResearchCenters"], item["staffOffersPerMonth"], item["driverOffersPerMonth"], item["maxWorks"], item["factorMinBp"],
			item["factorMaxBp"], item["maxLossesPerMonth"], item["replenishStaffPerFunction"], item["replenishDrivers"]], [2, 4, 1, 1, 1, 9000, 11000, 1, 15, 30], "limites")
	var weights := {"headquarters": [0, 3, 6, 2, 1, 1], "factory": [0, 3, 2, 2, 2, 4], "garage": [0, 3, 2, 2, 1, 5], "research_aero": [0, 3, 1, 2, 6, 3],
			"wind_tunnel": [0, 1, 1, 0, 4, 2], "supercomputer": [0, 1, 1, 0, 4, 2], "training_center": [0, 0, 0, 6, 0, 0], "warehouse": [0, 0, 0, 0, 0, 0]}
	var profiles: Dictionary = R.slice()["decisions"]["profiles"]
	t.eq(profiles.size(), 6, "seis perfis")
	for name: String in weights:
		t.eq(profiles.values().map(func(p: Dictionary) -> int: return p["workWeights"]["facility:" + name]), weights[name], name)
	t.eq(profiles.values().map(func(p: Dictionary) -> bool: return p["comparesContracted"]), [false, false, false, false, false, true], "só a agressiva compara contratados (R-05)")


func test_inactive_rules_are_refused(t) -> void:
	var edited := P.payload(S.RIVAL_DECISION_RULES).duplicate(true)
	edited["items"][0]["status"] = "provisional"
	var ids := [S.RIVAL_TEAMS, S.RIVAL_WORLD_RULES, S.INVESTORS, S.INVESTOR_PROFILES, S.FACILITIES]
	t.is_false(RivalSlice.build.callv(ids.map(func(id: String) -> Dictionary: return P.payload(id)) + [edited, R.slice()["rules"]]).is_ok, "política sem status ativo")


## Caixa livre − meses do perfil × (folha + manutenção), por uma conta à parte.
func test_reserve_by_profile(t) -> void:
	for index in 6:
		var team := V.team(index)
		var contracts := V.contracts(team)
		var fixed := 0
		for c: Dictionary in contracts:
			fixed += c["monthlyCents"]
		for f: Dictionary in team["facilities"]:
			fixed += V.maintenance(f)
		var owed := 0
		for o: Dictionary in team["economy"]["obligations"]:
			owed += o["amountCents"]
		var got: Dictionary = Budget.of(R.cursor(team), R.slice(), contracts, AT).value
		var months: int = R.slice()["decisions"]["profiles"][team["managementProfileId"]]["reserveMonths"]
		t.eq([got["freeCashCents"], got["reserveCents"], Budget.available(got)], [team["cashCents"] - owed, months * fixed, team["cashCents"] - owed - months * fixed],
				team["managementProfileId"])


## INV-02: patrocínio a receber, por maior que seja, não muda nada.
func test_future_income_does_not_count(t) -> void:
	var team := V.team(1)
	var before: Dictionary = Budget.of(R.cursor(team), R.slice(), V.contracts(team), AT).value
	for c: Dictionary in team["commercial"]["contracts"]:
		for i: Dictionary in c["schedule"]:
			i["amountCents"] *= 1000
	t.eq(Budget.of(R.cursor(team), R.slice(), V.contracts(team), AT).value, before, "receita futura fora (M2)")


## Um centavo acima e abaixo do disponível, do caixa livre e da margem.
func test_edges(t) -> void:
	var budget := {"freeCashCents": 1000, "reserveCents": 400, "marginCents": 300}
	for case: Array in [[600, 0, false, true], [601, 0, false, false], [601, 0, true, true], [1000, 0, true, true], [1001, 0, true, false], [300, 300, false, true],
			[301, 301, false, false], [301, 301, true, false]]:
		t.eq(Budget.allows(budget, case[0], case[1], case[2]), case[3], "%s" % [case])
	t.eq(Budget.spend(budget, 250, 100), {"freeCashCents": 750, "reserveCents": 400, "marginCents": 200}, "o que sobra para a decisão seguinte")
