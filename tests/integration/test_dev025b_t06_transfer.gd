extends RefCounted
## DEV-025B T06 — quem muda de equipe, na composição de produção, nas três direções:
## contrato, histórico, razão e folha dos dois lados, e os eventos internos. O save
## refaz todas as conferências. Alvos das M14, M15, M16, M28, M31, M32 e M42.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const Termination := preload("res://core/domain/people/termination.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")


static func _me(s: RefCounted) -> String:
	return F.state(s)["team"]["id"]


static func _contract_of(s: RefCounted, person_id: String) -> Dictionary:
	return PeopleSection.find(P.people(s)["contracts"], "personId", person_id)


static func _fee(contract: Dictionary, at: Dictionary) -> int:
	return Termination.penalty(contract, at, P.people_slice()["terminationPenaltyBp"]).value


static func _total(s: RefCounted, team_id: String, kind: String) -> int:
	return V.rival_of(s, team_id)["ledger"]["season"].filter(func(l: Dictionary) -> bool: return l["kind"] == kind).reduce(
			func(sum: int, l: Dictionary) -> int: return sum + l["amountCents"], 0)


func _check_moved(t, s: RefCounted, person_id: String, old: Dictionary, to: String, fee: int) -> Dictionary:
	var held: Array = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["personId"] == person_id)
	t.eq(held.map(func(c: Dictionary) -> String: return c["teamId"]), [to], "um contrato só, na equipe nova (A07)")
	var history: Array = PeopleSection.find(P.people(s)["persons"], "id", person_id)["history"].slice(-2)
	t.eq([history[0]["kind"], history[0]["data"], history[1]["kind"]], ["transferred", {"teamId": old["teamId"], "toTeamId": to, "contractId": old["id"],
			"feeCents": fee}, "hired"], "histórico")
	t.ok(M.restore(s.capture_snapshot().value, R.registry()), "o save abre: razão, folha e vagas conferem")
	return held[0]


## Rival → rival, no meio do mês e no dia da folha.
func test_between_rivals(t) -> void:
	for when: Dictionary in [D.at(1, 14, 5), D.at(1, 31, 5)]:
		var s := R.career()
		C.go_to(s, when)
		var old: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == R.TEAM and c["functionId"] == P.MECHANIC)[0]
		var to := V.with_seat(s, P.MECHANIC, [R.TEAM])
		var before := [V.rival_of(s, R.TEAM), V.rival_of(s, to)]
		var at := V.tomorrow(s, 0)
		var fee := _fee(old, at)
		s = V.with_offers(s, [[to, old["personId"], "", old["monthlyCents"] * 3]])
		var made := D.step(s, V.tomorrow(s))
		for _i in 20:
			if D.now(s) != V.tomorrow(s) and D.now(s) != SimInstant.add_hours(at, 1):
				made = D.step(s, SimInstant.add_hours(at, 1))
		var new := _check_moved(t, s, old["personId"], old, to, fee)
		t.eq([_total(s, R.TEAM, "transfer_income"), _total(s, to, "transfer_fee")], [fee, -fee], "paga = recebida (M14)")
		t.eq(P.market(s)["losses"], [{"teamId": R.TEAM, "personId": old["personId"], "at": at}], "perda anotada")
		t.eq([P.market(s)["offers"], P.market(s)["answers"], P.market(s)["notices"]], [[], [], []], "sem rastro para o jogador")
		if at["day"] != 1:
			var months := 11
			var owed := func(team: Dictionary) -> int: return R.owed(team, "salary_capped").reduce(func(sum: int, o: Array) -> int: return sum + o[1], 0)
			t.eq([owed.call(before[0]) - owed.call(V.rival_of(s, R.TEAM)), owed.call(V.rival_of(s, to)) - owed.call(before[1])],
					[old["monthlyCents"] * months, new["monthlyCents"] * months], "a folha sai de um lado e entra no outro (M15)")


## O jogador contrata de uma rival, sem outra rival na disputa (M31), e paga a multa.
func test_player_hires_from_a_rival(t) -> void:
	for role: String in ["", "titular"]:
		var s := R.career()
		C.go_to(s, D.at(1, 14, 5))
		var old: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == R.TEAM and (
				c["functionId"] == P.MECHANIC if role == "" else c["role"] == role))[0]
		P.leave_cash(s, 900000000)
		var at := V.tomorrow(s, 0)
		var fee := _fee(old, at)
		var quote: Dictionary = P.ask(s, "market:quote", {"personId": old["personId"], "monthlyCents": old["monthlyCents"] * 2}.merged({} if role == "" else {"role": role})).value
		t.eq([quote["feeCents"], quote["blockedBy"]], [fee, null], "a cotação mostra a multa")
		t.ok(P.offer(s, old["personId"], old["monthlyCents"] * 2) if role == "" else P.offer_driver(s, old["personId"], role, old["monthlyCents"] * 2), "propõe")
		var cash: int = F.state(s)["finance"]["cashCents"]
		var left: int = V.rival_of(s, R.TEAM)["cashCents"]
		C.go_to(s, SimInstant.add_hours(at, 1))
		t.eq(P.answer(s, old["personId"]), [true, null], "aceita")
		var new := _check_moved(t, s, old["personId"], old, _me(s), fee)
		t.eq(L.entries(s, "transfer_fee"), [[-fee, new["id"]]], "multa no razão, no contrato novo")
		t.eq(cash - F.state(s)["finance"]["cashCents"], fee + quote["immediateCents"], "multa e parte imediata")
		t.eq([_total(s, R.TEAM, "transfer_income"), V.rival_of(s, R.TEAM)["cashCents"] - left], [fee, fee], "a rival recebe")
		t.eq(P.market(s)["losses"].size(), 1, "perda da rival")
		t.eq(P.ask(s, "market:notices").value, [], "nenhum aviso: ele não perdeu ninguém")


## Uma rival leva o mecânico do jogador: multa recebida, folha cancelada antes dela (M16),
## salário vencido ainda devido: a multa o paga.
func test_player_loses(t) -> void:
	for broke: bool in [false, true]:
		var s := R.career()
		C.go_to(s, D.at(1, 1, 1))
		P.hire(s, P.MECHANIC)
		var old: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == _me(s))[0]
		if broke:
			var e: Dictionary = s.capture_snapshot().value
			T.post(e, "marketing", _me(s), -F.state(s)["finance"]["cashCents"])
			s = M.restore(e, R.registry()).value
		C.go_to(s, D.at(2, 9, 5))
		var owed := func(one: RefCounted) -> Array: return D.section(one, "economy")["obligations"].filter(
				func(o: Dictionary) -> bool: return o["key"].begins_with(old["id"])).map(func(o: Dictionary) -> String: return o["status"])
		t.eq(owed.call(s).count("overdue"), int(broke), "controle: fevereiro vencido")
		t.is_true(owed.call(s).has("pending"), "controle: folha por vencer")
		var to := V.with_seat(s, P.MECHANIC)
		s = V.with_offers(s, [[to, old["personId"], "", old["monthlyCents"] * 4]])
		var at := V.tomorrow(s, 0)
		var fee := _fee(old, at)
		var cash: int = F.state(s)["finance"]["cashCents"]
		C.go_to(s, at)
		_check_moved(t, s, old["personId"], old, to, fee)
		t.eq(L.entries(s, "transfer_income"), [[fee, old["id"]]], "multa recebida, no contrato que acabou (M32)")
		t.eq(owed.call(s), [], "nenhuma folha dele em aberto")
		for params: Dictionary in [{"personId": old["personId"]}, {"kind": "staff"}]:
			t.eq(P.ask(s, "people:history", params).value.map(func(h: Dictionary) -> Array: return [h["kind"], h["contractId"], h["penaltyCents"]]),
					[["transferred", old["id"], fee], ["hired", old["id"], null]], "no histórico do jogador, sem o contrato novo")
		if broke:
			t.eq(L.entries(s, "salary_capped").slice(-1)[0][0], -old["monthlyCents"], "o salário vencido foi pago, e só ele, com a multa recebida")
		if not broke:
			t.eq(F.state(s)["finance"]["cashCents"] - cash, fee, "só a multa entra")


## Ordem e destino dos eventos internos, e nada deles em resposta ao jogador (M28, M42).
func test_events(t) -> void:
	var log: Array = []
	var s := R.career()
	C.go_to(s, D.at(1, 14, 5))
	var old: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == R.TEAM and c["functionId"] == P.MECHANIC)[0]
	var to := V.with_seat(s, P.MECHANIC, [R.TEAM])
	s = V.with_offers(s, [[to, old["personId"], "", old["monthlyCents"] * 3]], V.spying(log))
	var seen: Array = []
	for _i in 8:
		seen.append_array(D.step(s, V.tomorrow(s) if D.now(s)["day"] == 14 else D.now(s)).value["events"])
	var chain: Array = log.filter(func(l: Array) -> bool: return l[1] in ["market.answers_due", "rivals.offer_context", "market.person_moved", "people.move_applied", "market.person_hired"])
	t.eq(chain.map(func(l: Array) -> String: return l[1]), ["market.answers_due", "rivals.offer_context", "market.person_moved", "people.move_applied"], "E2 a E5, e nenhum `person_hired`")
	t.eq(chain.map(func(l: Array) -> String: return l[0]), ["rivals", "market", "people", "rivals"], "quem ouve")
	t.eq(chain[0][2], {"at": D.at(1, 15), "teamIds": [to], "originIds": [R.TEAM]}, "E2")
	t.eq(chain[1][2]["teams"].keys().size(), 2, "E3: as duas")
	t.eq(chain[1][2]["teams"][R.TEAM].keys(), ["reputationTenths"], "da equipe atual, só a reputação")
	t.eq([chain[3][2]["newContractId"], chain[3][2]["feeCents"]], [_contract_of(s, old["personId"])["id"], _fee(old, D.at(1, 15))], "E5: já gravado")
	t.is_false(JSON.stringify(seen).contains("rival_team:") or JSON.stringify(seen).contains(old["personId"]), "nada sai da sessão")


## Pessoa livre contratada por uma rival: sai pelo evento interno, sem multa (M42).
func test_rival_hires_a_free_person(t) -> void:
	var log: Array = []
	var s := R.career()
	C.go_to(s, D.at(1, 14, 5))
	var free: Dictionary = P.available(s, P.MECHANIC)[0]
	var to := V.with_seat(s, P.MECHANIC)
	s = V.with_offers(s, [[to, free["personId"], "", free["askingMonthlyCents"]]], V.spying(log))
	C.go_to(s, V.tomorrow(s, 0))
	var moves: Array = log.filter(func(l: Array) -> bool: return l[1] in ["market.person_moved", "market.person_hired"])
	t.eq(moves.map(func(l: Array) -> String: return l[1]), ["market.person_moved"], "só o interno")
	t.eq([moves[0][2]["fromTeamId"], moves[0][2]["feeCents"], _contract_of(s, free["personId"])["teamId"]], [null, 0, to], "sem origem nem multa, e na equipe dela")
	t.eq(P.market(s)["losses"], [], "ninguém perdeu")


## Duas propostas a pessoas da mesma rival no mesmo instante, e a virada do mês.
func test_loss_limit(t) -> void:
	var s := R.career()
	C.go_to(s, D.at(1, 29, 5))
	P.leave_cash(s, 900000000)
	var theirs: Array = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == R.TEAM and c["functionId"] in [P.MECHANIC, P.ENGINEER])
	for i in 2:
		t.ok(P.offer(s, theirs[i]["personId"], theirs[i]["monthlyCents"] * 2), "propõe")
	C.go_to(s, D.at(1, 30, 1))
	t.eq([P.answer(s, theirs[0]["personId"]), P.answer(s, theirs[1]["personId"])], [[true, null], [false, "team_loss_limit"]], "só uma (M17)")
	t.eq(P.offer(s, theirs[1]["personId"], theirs[1]["monthlyCents"] * 2).context.get("reason"), "team_loss_limit", "em janeiro, não mais")
	C.go_to(s, D.at(1, 31, 5))
	t.ok(P.offer(s, theirs[1]["personId"], theirs[1]["monthlyCents"] * 2), "a resposta é em fevereiro")
