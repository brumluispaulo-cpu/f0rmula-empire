extends RefCounted
## DEV-025A T10 — save adulterado: uma recusa por regra da §4.8, cada uma com motivo
## próprio, e os casos legítimos que abrem. Alvos das M12, M18, M22, M28, M30 e M31.

const Result := preload("res://core/contracts/result.gd")
const Section := preload("res://core/domain/rivals/rivals_section.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")


## Motivo da conferência da seção `rivals`, sozinha.
func _check(e: Dictionary) -> String:
	var r := Section.check(T.section(e, "rivals"), T.state(e), R.slice())
	return "" if r.is_ok else r.context["reason"]


## Acrescenta `cents` à linha do tipo e ao caixa: o razão continua fechando.
static func _add(team: Dictionary, kind: String, cents: int) -> void:
	for line: Dictionary in team["ledger"]["season"]:
		if line["kind"] == kind:
			line["amountCents"] += cents
	team["cashCents"] += cents


static func _owed(team: Dictionary, kind: String) -> Dictionary:
	return team["economy"]["obligations"].filter(func(o: Dictionary) -> bool: return o["kind"] == kind)[0]


## {motivo: [adulterações]}; cada uma recebe a primeira rival, a seção e o save.
func _cases() -> Dictionary:
	return {
		"rivals_section_shape": [func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["extra"] = 1],
		"rivals_rng_invalid": [func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["rng"]["state"] = 0],
		"rivals_birth_invalid": [
			func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["bornAt"] = null,
			func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["bornsAt"] = D.at(1, 2),
			func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["bornAt"] = D.at(1, 2),
			func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s.merge({"teams": [], "bornAt": null, "bornsAt": D.at(1, 9)}, true)],
		"rivals_birth_missing": [func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s.merge({"teams": [], "bornAt": null}, true)],
		"rival_teams_mismatch": [
			func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["teams"].pop_back(),
			func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["teams"].append(s["teams"].pop_front()),
			func(_r: Dictionary, s: Dictionary, _e: Dictionary) -> void: s["teams"][1] = s["teams"][0].duplicate(true)],
		"rival_team_shape": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r.erase("economy"),
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["cashCents"] = 1.0],
		"rival_team_reference_invalid": [
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["investor"]["investorId"] = "investor:none",
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["categoryId"] = "category:none",
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["managementProfileId"] = "management_profile:none"],
		"rival_reputation_invalid": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["reputationTenths"] = 1001],
		"rival_ledger_order": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["ledger"]["season"][0]["month"] = 2],
		"rival_ledger_kind_invalid": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["ledger"]["season"][0]["kind"] = "gift"],
		"rival_cash_not_reconciled": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["cashCents"] += 1],
		"rival_capital_not_reconciled": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _add(r, "investor_capital", 100)],
		"rival_broadcast_not_reconciled": [
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _add(r, "broadcast_income", 100),
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["commercial"]["nextBroadcastAt"] = D.at(1, 2)],
		"rival_facility_shape": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilities"][0]["level"] = "1"],
		"rival_facility_id_invalid": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilities"].reverse()],
		"rival_facility_invalid": [
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilities"][0]["level"] = 11,
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilities"][1]["facilityId"] = r["facilities"][0]["facilityId"]],
		"level_costs_not_reconciled": [
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilities"][0]["costCents"] += 1,
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _add(r, "facility_purchase", 1)],
		"level_costs_mismatch": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilityState"]["levelCosts"].clear()],
		"level_cost_invalid": [  # a rival já faz obras (DEV-025B): o nível pode citar uma, desde que o ID exista
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilityState"]["levelCosts"].values()[0][0]["workId"] = "facility_work:9999999",
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilityState"]["levelCosts"].values()[0][0]["costCents"] = 0],
		"maintenance_from_invalid": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["facilityState"]["maintenanceFrom"] = D.at(1, 2)],
		"sponsor_income_not_reconciled": [
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["commercial"]["contracts"][0]["schedule"][0]["amountCents"] -= 1,
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _add(r, "sponsor_income", 1)],
		"rival_offers_not_supported": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["commercial"]["nextOffersAt"] = D.at(2, 1)],
		"rival_loans_not_supported": [[{}], null, 1, true, {}].map(func(loans: Variant) -> Callable:
			return func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["economy"]["loans"] = loans),
		"rival_obligation_unknown": [
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _owed(r, "facility_maintenance")["requester"] = "nobody",
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _owed(r, "facility_maintenance")["requester"] = "people",
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _owed(r, "facility_maintenance")["key"] = "facility_instance:999999",
			func(r: Dictionary, s: Dictionary, _e: Dictionary) -> void:
				_owed(r, "facility_maintenance")["key"] = s["teams"][1]["facilities"][0]["id"],
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _owed(r, "salary_capped")["requester"] = "facilities",
			func(r: Dictionary, s: Dictionary, _e: Dictionary) -> void:
				_owed(r, "salary_capped")["key"] = "%s:salary_capped" % s["teams"][1]["teamId"],
			func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: _owed(r, "salary_capped")["kind"] = "academy_fee"],
		"rival_id_repeated": [func(r: Dictionary, s: Dictionary, _e: Dictionary) -> void:
			s["teams"][1]["economy"]["obligations"][0]["id"] = r["economy"]["obligations"][0]["id"]],
		"overdue_since_incoherent": [func(r: Dictionary, _s: Dictionary, _e: Dictionary) -> void: r["economy"]["overdueSince"] = D.at(1, 1)],
	}


func test_each_rule_refuses(t) -> void:
	var good := R.created()
	t.eq(_check(good), "", "controle")
	var cases := _cases()
	for reason: String in cases:
		for tamper: Callable in cases[reason]:
			var e: Dictionary = good.duplicate(true)
			tamper.call(R.rival(e), T.section(e, "rivals"), e)
			t.eq(_check(e), reason, reason)


## Pelo caminho dos slots, com o hash refeito: recusado como corrompido.
func test_refused_when_opening(t) -> void:
	for case: Array in [["rival_cash_not_reconciled", func(e: Dictionary) -> void: R.rival(e, 40)["cashCents"] += 1],
			["rival_payroll_not_reconciled", func(e: Dictionary) -> void: _salary(e)["amountCents"] += 1],
			["rival_payroll_not_reconciled", func(e: Dictionary) -> void: R.rival(e)["economy"]["obligations"].erase(_salary(e))],
			["rival_loans_not_supported", func(e: Dictionary) -> void:  # com `null`, o resto da conferência deixava de rodar
				R.rival(e)["economy"]["loans"] = null
				R.rival(e)["commercial"]["nextOffersAt"] = D.at(2, 1)],
			["rival_obligation_unknown", func(e: Dictionary) -> void: _owed(R.rival(e), "facility_maintenance")["requester"] = "nobody"],
			["rival_staff_above_capacity", _move_mechanic],
			["rival_people_before_birth", func(e: Dictionary) -> void:
				T.section(e, "rivals").merge({"teams": [], "bornAt": null, "bornsAt": D.at(1, 2), "nextReviewAt": null}, true)]]:
		var e := R.created()
		case[1].call(e)
		t.eq(T.answer(e), [Result.INVALID_STATE, case[0]], case[0])
	t.eq(T.answer(R.created()), ["ok", null], "sem adulteração, abre: folha por classe, níveis 3 e 5 da Silver e da Gold (M22)")


func _salary(e: Dictionary) -> Dictionary:
	return R.rival(e)["economy"]["obligations"].filter(func(o: Dictionary) -> bool: return o["kind"] == "salary_capped")[3]


## Um mecânico da 7ª equipe passa para a 6ª, agressiva e cheia, com o histórico coerente.
func _move_mechanic(e: Dictionary) -> void:
	var people: Dictionary = T.section(e, "people")
	var to: String = R.slice()["teams"][5]["id"]
	for c: Dictionary in people["contracts"]:
		if c["teamId"] == R.slice()["teams"][6]["id"] and c["functionId"] == P.MECHANIC:
			c["teamId"] = to
			P.PeopleSection.find(people["persons"], "id", c["personId"])["history"][0]["data"]["teamId"] = to
			return


func test_draft_and_unborn(t) -> void:
	var draft: Dictionary = M.session(R.registry()).capture_snapshot().value
	T.section(draft, "rivals")["bornsAt"] = D.at(1, 2)
	t.eq(R.answer(draft), [Result.INVALID_STATE, "rivals_before_team"], "rascunho com rivais marcadas")


## O que esta versão aceita sem prometer detectar (N2): a troca que mantém a soma.
func test_documented_limit(t) -> void:
	var e := R.created()
	var contracts: Array = R.rival(e)["commercial"]["contracts"]
	contracts[0]["season1ValueCents"] += 100
	contracts[1]["season1ValueCents"] -= 100
	t.eq(_check(e), "", "valor movido entre contratos da mesma rival")
