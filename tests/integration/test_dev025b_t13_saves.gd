extends RefCounted
## DEV-025B T13 — o save da DEV-025A ganha os campos novos e segue; salvar e abrir entre a
## proposta e a resposta não muda nada; cada adulteração é recusada com o próprio motivo.
## Alvos das M3, M4, M5, M14, M17 e M46.

const Result := preload("res://core/contracts/result.gd")
const Section := preload("res://core/domain/rivals/rivals_section.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

static var _march: Dictionary = {}


## 2/3, 5h, na produção: a rival da posição 0 perdeu um mecânico para o jogador em
## fevereiro, outra levou um do jogador hoje, e há obras em andamento.
static func march() -> Dictionary:
	if _march.is_empty():
		var s := R.career()
		C.go_to(s, D.at(2, 9, 5))
		var theirs: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == R.TEAM and c["functionId"] == P.MECHANIC)[0]
		P.offer(s, theirs["personId"], theirs["monthlyCents"] * 2)
		P.propose(s, P.MECHANIC)
		C.go_to(s, D.at(3, 1, 5))
		var mine: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == F.state(s)["team"]["id"])[-1]
		var to := V.with_seat(s, P.MECHANIC)
		var e: Dictionary = s.capture_snapshot().value
		var market := T.section(e, "market")  # sem a proposta do mês dela: é uma por tipo
		market["offers"] = market["offers"].filter(func(o: Dictionary) -> bool: return o["teamId"] != to)
		s = V.with_offers(M.restore(e, R.registry()).value, [[to, mine["personId"], "", mine["monthlyCents"] * 4]])
		C.go_to(s, D.at(3, 2, 5))
		_march = s.capture_snapshot().value
	return _march.duplicate(true)


func test_from_the_previous_version(t) -> void:
	for when: Dictionary in [D.at(1, 14, 5), D.at(1, 31, 23)]:
		var s: RefCounted = M.restore(R.created(), R.registry()).value
		C.go_to(s, when)
		var opened := M.restore(P.as_dev025a(s.capture_snapshot().value), R.registry())
		t.ok(opened, "%s: abre" % when)
		t.eq([R.section(opened.value)["nextReviewAt"], P.market(opened.value)["nextReplenishAt"]], [D.at(2, 1), D.at(2, 1)], "no dia 1 seguinte")
		t.is_true(opened.value.capture_snapshot().value["payload"]["modules"] == s.capture_snapshot().value["payload"]["modules"], "igual ao de quem nasceu na versão nova")
		C.go_to(opened.value, D.at(2, 1, 1))
		t.eq(R.section(opened.value)["nextReviewAt"], D.at(3, 1), "e decide")
	var old := T.section(P.as_dev025a(R.created()), "rivals")
	t.eq(Section.migrate_v1(old, D.at(12, 1), R.slice())["nextReviewAt"], null, "em dezembro não há próxima revisão")


## Salvando e abrindo entre a proposta e a resposta, o mesmo futuro (A04).
func test_reopened_in_the_middle(t) -> void:
	var straight: RefCounted = M.restore(march(), R.registry()).value
	var reopened: RefCounted = M.restore(march(), R.registry()).value
	for when: Dictionary in [D.at(4, 1, 1), D.at(4, 2, 1)]:
		C.go_to(straight, when)
		C.go_to(reopened, when)
		t.is_true(when["day"] == 2 or not P.market(reopened)["offers"].is_empty(), "controle: propostas pendentes em 1/4")
		reopened = M.restore(reopened.capture_snapshot().value, R.registry()).value
	t.is_true(Codec.encode(straight.capture_snapshot().value).value == Codec.encode(reopened.capture_snapshot().value).value, "byte a byte")


# --- Adulterações -----------------------------------------------------------------

static func _in_work(s: Dictionary) -> Dictionary:
	return s["teams"].filter(func(x: Dictionary) -> bool: return not x["facilityState"]["works"].is_empty())[0]


static func _transfer(e: Dictionary, test: Callable) -> Dictionary:
	for p: Dictionary in T.section(e, "people")["persons"]:
		for h: Dictionary in p["history"]:
			if h["kind"] == "transferred" and test.call(h["data"]):
				return h["data"]
	return {}


## {motivo: [adulterações]}; cada uma recebe o save, a seção `rivals` e a `market`.
func _cases() -> Dictionary:
	var me: String = T.state(march())["team"]["id"]
	return {
		"rivals_review_invalid": [func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: r["nextReviewAt"] = D.at(5, 1),
			func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: r["nextReviewAt"] = null],
		"rival_team_shape": [func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: r["teams"][0].erase("recovery")],
		"rival_field_not_supported": [func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: r["teams"][0]["keepsYouth"] = "person:1",
			func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: r["teams"][1]["restructuring"] = {"principalCents": 1},
			func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: r["teams"][1]["removedCostCents"] = [{"season": 1, "amountCents": 5}],
			func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: r["teams"][0]["academy"] = null],
		"facility_work_shape": [func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: _in_work(r)["facilityState"]["works"][0]["costCents"] = 0],
		"facility_work_id_invalid": [func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: _in_work(r)["facilityState"]["works"][0]["id"] = "facility_work:999999"],
		"facility_work_date_invalid": [func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: _in_work(r)["facilityState"]["works"][0]["completesAt"] = D.at(3, 1)],
		"level_costs_not_reconciled": [func(_e: Dictionary, r: Dictionary, _m: Dictionary) -> void: _in_work(r)["facilityState"]["works"][0]["costCents"] += 100],
		"market_offer_team_invalid": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: _offer(m)["teamId"] = "rival_team:none"],
		"market_offer_origin_invalid": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: _offer(m)["fromTeamId"] = R.TEAM],
		"market_offer_to_youth_not_supported": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: _offer(m)["priority"] = {"until": D.at(3, 9), "answer": ""}],
		"market_offer_repeated": [func(e: Dictionary, _r: Dictionary, m: Dictionary) -> void:
			var second: Dictionary = _offer(m).merged({"personId": "person:30"}, true)
			second["id"] = T.new_id(e, "market_offer")
			m["offers"].append(second)],
		"market_loss_invalid": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: m["losses"][0]["at"]["hour"] = 3,
			func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: m["losses"][0]["teamId"] = "rival_team:none"],
		"market_loss_repeated": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: m["losses"].append(m["losses"][0].duplicate(true))],
		"market_notice_without_loss": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: m["notices"] = [],
			func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: m["notices"][0]["dueAt"]["hour"] = 2],
		"market_notice_invalid": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: m["notices"][0]["amountCents"] = -1],
		"market_replenish_invalid": [func(_e: Dictionary, _r: Dictionary, m: Dictionary) -> void: m["nextReplenishAt"] = D.at(3, 2)],
		"youth_funder_not_supported": [func(e: Dictionary, _r: Dictionary, _m: Dictionary) -> void: T.section(e, "people")["youths"][0]["rivalFunderId"] = R.TEAM],
		"transfer_ledger_unfounded": [func(e: Dictionary, _r: Dictionary, _m: Dictionary) -> void: _transfer(e, func(h: Dictionary) -> bool: return h["toTeamId"] == me)["feeCents"] += 1],
		"transfer_without_ledger": [func(e: Dictionary, _r: Dictionary, _m: Dictionary) -> void:
			for entry: Dictionary in T.state(e)["finance"]["ledger"]:
				if entry["kind"] == "transfer_fee":
					entry.merge({"kind": "marketing", "referenceId": me}, true)],
		"rival_transfers_not_reconciled": [func(e: Dictionary, _r: Dictionary, _m: Dictionary) -> void:
			_transfer(e, func(h: Dictionary) -> bool: return h["teamId"] != me and h["toTeamId"] != me)["feeCents"] += 1],
	}


## Uma proposta de rival acrescentada a uma pessoa livre.
static func _offer(m: Dictionary) -> Dictionary:
	if m["offers"].is_empty():
		m["offers"].append({"id": "market_offer:%d" % 2, "teamId": R.TEAM, "personId": "person:3", "role": "", "bandAtSend": null, "fromTeamId": null, "priority": null,
				"monthlyCents": 1, "durationSeasons": 1, "sentAt": D.at(3, 2, 5), "respondsAt": D.at(3, 3)})
	return m["offers"][0]


func test_tampered(t) -> void:
	t.eq(R.answer(march()), ["ok", null], "controle: o save abre")
	var cases := _cases()
	for reason: String in cases:
		for i in cases[reason].size():
			var e := march()
			cases[reason][i].call(e, T.section(e, "rivals"), T.section(e, "market"))
			t.eq(R.answer(e), [Result.INVALID_STATE, reason], "%s %d" % [reason, i])


## A parcela da D11 não existe no razão do jogador (M46), nem receita de transferência
## que o histórico não conta.
func test_player_ledger(t) -> void:
	for case: Array in [["restructured_installment", "kind_only_for_rivals", -100], ["transfer_income", "transfer_ledger_unfounded", 100]]:
		var e := march()
		T.post(e, case[0], P.people(M.restore(march(), R.registry()).value)["contracts"][-1]["id"], case[2])
		t.eq(R.answer(e)[1], case[1], case[0])
