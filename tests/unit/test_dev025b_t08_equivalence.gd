extends RefCounted
## DEV-025B T08 — a mesma ordem dada ao jogador e à rival na mesma situação: mesmo custo,
## mesma recusa, mesmo caixa (A05). Obra e contratação; venda, crédito, rescisão e jovem
## são do segundo PR. Alvos das M13, M15 e M45.

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TeamFacilities := preload("res://core/domain/facilities/team_facilities.gd")
const Moves := preload("res://core/domain/rivals/rival_moves.gd")
const Works := preload("res://core/domain/rivals/rival_works.gd")
const PayrollSchedule := preload("res://core/domain/people/payroll_schedule.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")


static func _owed(list: Array, kinds: Array) -> int:
	return list.filter(func(o: Dictionary) -> bool: return o["kind"] in kinds).reduce(func(sum: int, o: Dictionary) -> int: return sum + o["amountCents"], 0)


## Melhoria da garagem em 1/2: preço, prazo, caixa e manutenção até dezembro; depois a
## recusa por obra em andamento e por falta de caixa.
func test_work(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(2, 1, 1))
	var now := R.now(D.now(s), "notice")
	var state := F.state(s)
	var garage: Dictionary = state["facilities"].filter(func(f: Dictionary) -> bool: return f["facilityId"] == "facility:garage")[0]
	var rival := R.team(state["finance"]["cashCents"], {"facilities": state["facilities"].map(func(f: Dictionary) -> Dictionary: return f.duplicate()),
			"facilityState": D.section(s, "facilities").duplicate(true)})
	rival["economy"]["obligations"] = D.section(s, "economy")["obligations"].duplicate(true)
	var at := R.cursor(rival, state["nextEntitySequence"])
	var option := {"facilityId": "facility:garage", "instanceId": garage["id"]}
	var ordered := Works.order(at, R.slice(), now, option)
	t.ok(ordered, "a rival pede")
	L.upgrade(s, "facility:garage")
	var work: Dictionary = D.section(s, "facilities")["works"][0]
	var theirs: Dictionary = ordered.value["team"]["facilityState"]["works"][0]
	t.eq([theirs["costCents"], theirs["orderedAt"], theirs["completesAt"]], [work["costCents"], work["orderedAt"], work["completesAt"]], "mesmo preço e prazo")
	t.eq(ordered.value["team"]["cashCents"], F.state(s)["finance"]["cashCents"], "mesmo caixa")
	t.eq(Works.order(ordered.value, R.slice(), now, option).context.get("reason"), _order_again(s, garage["id"]), "mesma recusa com a obra em andamento")
	var poor := at.merged({"team": rival.merged({"cashCents": 1000}, true)}, true)
	P.leave_cash(s, 1000)
	t.eq(Works.order(poor, R.slice(), now, option).context.get("reason"), "insufficient_free_cash", "sem caixa")
	C.go_to(s, SimInstant.add_hours(work["completesAt"], 1))
	var done := R.run(ordered.value, work["completesAt"])
	var mine: Dictionary = F.state(s)["facilities"].filter(func(f: Dictionary) -> bool: return f["id"] == garage["id"])[0]
	var built: Dictionary = done["team"]["facilities"].filter(func(f: Dictionary) -> bool: return f["id"] == garage["id"])[0]
	t.eq(built["level"], mine["level"], "mesmo nível")
	t.eq(built["costCents"], garage["costCents"] + work["costCents"], "o custo inclui o nível novo (M45)")
	t.is_true(built["level"] == garage["level"] + 1, "controle: subiu")


static func _order_again(s: RefCounted, instance_id: String) -> String:
	return TeamFacilities.order_upgrade(_as_team(s), R.slice()["rules"]["facilities"], R.now(D.now(s), "notice"), instance_id).context.get("reason", "")


static func _as_team(s: RefCounted) -> Dictionary:
	var state := F.state(s)
	return {"teamId": state["team"]["id"], "categoryId": state["categoryId"], "facilities": state["facilities"], "nextEntityId": state["nextEntitySequence"],
			"section": D.section(s, "facilities")}


## Um mecânico contratado no mesmo dia, pelo mesmo salário, com a mesma multa.
func test_hiring(t) -> void:
	for when: Dictionary in [D.at(3, 14), D.at(3, 1)]:
		var cents := 300000
		var contract := {"teamId": R.TEAM, "personId": "person:1", "functionId": P.MECHANIC, "role": "", "kind": "salary_capped", "monthlyCents": cents,
				"startDate": {"season": 1, "month": when["month"], "day": when["day"]}}
		var move := {"kind": "salary_capped", "monthlyCents": cents, "feeCents": 12345, "newContractId": "staff_contract:9"}
		var rival := R.team(1000000000, {"facilities": L.team({"facility:garage": 1})["facilities"]})
		var got := Moves.join(R.cursor(rival), R.slice()["rules"], R.now(when, "notice"), move, [contract])
		t.ok(got, "a rival contrata")
		var schedule: Dictionary = PayrollSchedule.of("salary_capped", cents, when).value
		t.eq(1000000000 - got.value["team"]["cashCents"], 12345 + schedule["immediateCents"], "multa e parte imediata, pela agenda do jogador")
		t.eq(_owed(got.value["team"]["economy"]["obligations"], ["salary_capped"]), schedule["untilSeasonEndCents"] - schedule["immediateCents"], "e a folha até 31/12 (M15)")
		var full: Array = range(20).map(func(_i: int) -> Dictionary: return contract)
		t.eq(Moves.join(R.cursor(rival), R.slice()["rules"], R.now(when, "notice"), move, full).context.get("reason"), "capacity_exceeded", "sem vaga, a recusa do jogador")
