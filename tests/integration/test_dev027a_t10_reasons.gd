extends RefCounted
## DEV-027A T10 — motivos de recusa (§4.7): inventário por leitura do código, texto
## nos dois idiomas, execução real de cada recusa que o jogador pode provocar, com
## cotações e turno, e controles negativos da leitura.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const TeamAcademy := preload("res://core/domain/academy/team_academy.gd")
const AcademySection := preload("res://core/domain/academy/academy_section.gd")
const Termination := preload("res://core/domain/people/termination.gd")
const Resolution := preload("res://core/domain/market/offer_resolution.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const Checker := preload("res://tools/dependency_checker.gd")
const Table := preload("res://tests/fixtures/ui/reason_table.gd")
const Scanner := preload("res://tests/fixtures/ui/reason_scanner.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const H := preload("res://tests/fixtures/modules/termination_lab.gd")

const GARAGE := "facility:garage"
const WAREHOUSE := "facility:warehouse"

## Pares "origem código" já provocados nesta conferência.
var _seen := {}


# --- 1. Inventário ----------------------------------------------------------

static func _sources() -> Dictionary:
	var all := Checker.collect_project_sources()
	var out := {}
	for path: String in all:
		if Table.is_read(path):
			out[path] = all[path]
	return out


func test_every_reason_is_classified(t) -> void:
	var sources := _sources()
	var found := Scanner.scan(sources, Table.skipped())
	var known: Array = Table.with_text() + Table.technical()
	var unique := {}
	for code: String in known:
		t.is_false(unique.has(code), "%s aparece duas vezes na tabela" % code)
		unique[code] = true
	t.eq(found.keys().filter(func(c: String) -> bool: return not unique.has(c)).map(func(c: String) -> String: return "%s em %s" % [c, found[c]]), [],
			"motivo novo: classifique em tests/fixtures/ui/reason_table.gd")
	t.eq(known.filter(func(c: String) -> bool: return not found.has(c)), [], "linha da tabela sem motivo no código")
	t.eq(Scanner.built_reasons(sources), [] as Array[String], "motivo montado em execução: a leitura não o veria")
	t.is_true(found.size() > 150, "a leitura achou os motivos (%d)" % found.size())
	_check_lists(t, sources)


## Toda função das listas existe.
func _check_lists(t, sources: Dictionary) -> void:
	var missing := Scanner.missing_functions(sources, Table.skipped())
	t.eq(missing, [] as Array[String], "função das listas que não existe mais")


# --- 2. Texto ---------------------------------------------------------------

func test_texts(t) -> void:
	var tables := LocalizationSetup.tables()
	for language: String in tables:
		Locale.set_language(language)
		var reasons: Dictionary = tables[language]["REASONS"]
		var generic := Text.t("io.unknown")
		for code: String in Table.with_text():
			var text: String = reasons.get(code, "")
			t.is_true(not text.strip_edges().is_empty() and text != generic, "%s: %s tem texto próprio" % [language, code])
			t.is_false(text.contains("%") or text.contains(code) or RegEx.create_from_string("[a-z]_[a-z]").search(text) != null, "%s: %s sem marcador nem código" % [language, code])
			t.eq(Reason.text(code), text, "%s: a fachada devolve o texto de %s" % [language, code])
		for code: String in Table.technical():
			t.eq(Reason.text(code), generic, "%s: %s cai no genérico" % [language, code])
		t.eq(reasons.keys().filter(func(c: String) -> bool: return not (Table.with_text() + Table.FROM_SCREENS).has(c)), [], "%s: texto sem motivo na tabela" % language)
	Locale.set_language("pt_BR")


# --- 3. Execução ------------------------------------------------------------

## A recusa de `answer` (resultado, ou o motivo já lido de uma cotação) é `code`.
func _got(t, source: String, code: String, answer: Variant) -> void:
	var reason: Variant = answer.context.get("reason") if answer is Result else answer
	t.eq(reason, code, "%s: %s" % [source, code])
	if reason == code:
		_seen["%s %s" % [source, code]] = true


func _run(s: RefCounted, type: String, payload: Dictionary) -> Result:
	return s.execute(F.cmd(type, payload))


## Campo `field` da resposta de uma cotação; o motivo, se ela mesma foi recusada.
func _ask(s: RefCounted, type: String, params: Dictionary, field: String = "blockedBy") -> Variant:
	var r := P.ask(s, type, params)
	return r.value[field] if r.is_ok else r.context.get("reason")


func test_player_refusals_happen(t) -> void:
	_commercial(t)
	_credit(t)
	_facilities(t)
	_people(t)
	_market(t)
	_loss_limit(t)
	_academy(t)
	_crisis(t)
	_after_the_end(t)
	var expected := {}
	for code: String in Table.PLAYER:
		for source: String in Table.PLAYER[code]:
			expected["%s %s" % [source, code]] = true
	t.eq(expected.keys().filter(func(k: String) -> bool: return not _seen.has(k)), [], "recusa da tabela não provocada")
	t.eq(_seen.keys().filter(func(k: String) -> bool: return not expected.has(k)), [], "recusa provocada fora da tabela")


func _commercial(t) -> void:
	var s := P.career()
	var id: String = C.offer(s, C.SLOTS[0])["id"]
	t.ok(C.accept(s, id), "primeiro toque")
	_got(t, "commercial:accept_offer", "unknown_offer", C.accept(s, id))
	id = C.offer(s, C.SLOTS[1])["id"]
	t.ok(C.decline(s, id), "primeiro toque")
	_got(t, "commercial:decline_offer", "unknown_offer", C.decline(s, id))
	C.go_to(s, D.at(1, 31, 23))
	D.step(s, D.at(2, 1))
	_got(t, "commercial:accept_offer", "offer_expired", C.accept(s, C.section(s)["offers"][0]["id"]))


func _credit(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	for case: Array in [["below_minimum_principal", K.MIN - 1], ["principal_too_large", Int64.MAX], ["debt_limit_exceeded", 100000000000]]:
		_got(t, "economy:take_loan", case[0], K.take(s, case[1]))
		_got(t, "economy:loan_quote", case[0], _ask(s, "economy:loan_quote", {"amountCents": case[1], "termMonths": 12}, "reason"))
	for i in 20:
		t.ok(K.take(s, K.MIN), "empréstimo %d" % i)
	_got(t, "economy:take_loan", "loan_limit_reached", K.take(s, K.MIN))
	_got(t, "economy:loan_quote", "loan_limit_reached", _ask(s, "economy:loan_quote", {"amountCents": K.MIN, "termMonths": 12}, "reason"))
	var ids := K.loans(s).map(func(l: Dictionary) -> String: return l["id"])
	t.ok(K.repay(s, ids[0]), "primeiro toque")
	_got(t, "economy:repay_loan", "loan_already_repaid", K.repay(s, ids[0]))
	P.leave_cash(s, 0)
	_got(t, "economy:repay_loan", "insufficient_free_cash", K.repay(s, ids[1]))
	_got(t, "economy:can_charge", "insufficient_free_cash", _ask(s, "economy:can_charge", {"kind": "marketing", "amountCents": 1}, "reason"))
	H.spend_all(s, 1)
	C.go_to(s, D.at(2, 3))
	_got(t, "economy:repay_loan", "overdue_installments", K.repay(s, ids[1]))


func _facilities(t) -> void:
	var s := P.career([L.AERO])
	E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "aporte")]])
	var aero: String = L.of(s, L.AERO)["id"]
	var garage: String = L.of(s, GARAGE)["id"]
	_got(t, "facilities:order_build", "facility_owned", L.build(s, L.AERO))
	_got(t, "facilities:quote", "facility_owned", _ask(s, "facilities:quote", {"facilityId": L.AERO}, "workReason"))
	_got(t, "facilities:sell_level", "below_category_minimum", L.sell(s, GARAGE))
	_got(t, "facilities:quote", "below_category_minimum", _ask(s, "facilities:quote", {"instanceId": garage}, "saleReason"))
	t.ok(L.build(s, L.RESEARCH[1]), "primeiro toque")
	_got(t, "facilities:order_build", "work_in_progress", L.build(s, L.RESEARCH[1]))
	t.ok(L.upgrade(s, GARAGE), "primeiro toque")
	_got(t, "facilities:order_upgrade", "work_in_progress", L.upgrade(s, GARAGE))
	_got(t, "facilities:quote", "work_in_progress", _ask(s, "facilities:quote", {"instanceId": garage}, "workReason"))
	_got(t, "facilities:sell_level", "activity_in_progress", L.sell(s, GARAGE))
	_got(t, "facilities:quote", "activity_in_progress", _ask(s, "facilities:quote", {"instanceId": garage}, "saleReason"))
	var work: String = L.ask(s, "works").value[0]["id"]
	t.ok(L.cancel(s, work), "primeiro toque")
	_got(t, "facilities:cancel_work", "unknown_work", L.cancel(s, work))
	t.ok(L.sell(s, L.AERO), "primeiro toque")
	_got(t, "facilities:sell_level", "unknown_instance", _run(s, "facilities:sell_level", {"instanceId": aero}))
	_got(t, "facilities:order_upgrade", "unknown_instance", _run(s, "facilities:order_upgrade", {"instanceId": aero}))
	_got(t, "facilities:quote", "unknown_instance", _ask(s, "facilities:quote", {"instanceId": aero}))
	_facility_limits(t)


func _facility_limits(t) -> void:
	var s := P.career([L.AERO])
	P.hire(s, P.ENGINEER)
	_got(t, "facilities:sell_level", "capacity_occupied", L.sell(s, L.AERO))
	P.leave_cash(s, 0)
	_got(t, "facilities:order_build", "insufficient_free_cash", L.build(s, L.RESEARCH[1]))
	_got(t, "facilities:order_upgrade", "insufficient_free_cash", L.upgrade(s, L.AERO))
	_got(t, "facilities:quote", "insufficient_free_cash", _ask(s, "facilities:quote", {"facilityId": L.RESEARCH[1]}, "workReason"))
	E.emit(s, [["income_requested", E.charge("sponsor_income", 1000000000000, "aporte")]])
	var top: int = L.ask(s, "list").value.filter(func(f: Dictionary) -> bool: return f["facilityId"] == WAREHOUSE)[0]["maxLevel"]
	while L.of(s, WAREHOUSE)["level"] < top and L.upgrade(s, WAREHOUSE).is_ok:
		C.go_to(s, SimInstant.add_hours(L.ask(s, "works").value[0]["completesAt"], 1))
	_got(t, "facilities:order_upgrade", "max_level", L.upgrade(s, WAREHOUSE))
	_got(t, "facilities:quote", "max_level", _ask(s, "facilities:quote", {"instanceId": L.of(s, WAREHOUSE)["id"]}, "workReason"))


func _people(t) -> void:
	var made := H.hired("titular", 5)  # a multa passa do salário que a rescisão libera
	var s: RefCounted = made[0]
	var id: String = made[1]["id"]
	P.leave_cash(s, 0)
	_got(t, "people:terminate_quote", "insufficient_free_cash", _ask(s, "people:terminate_quote", {"contractId": id}))
	_got(t, "people:terminate", "insufficient_free_cash", P.terminate(s, id))
	H.income(s, 100000000)
	t.ok(P.terminate(s, id), "primeiro toque")
	_got(t, "people:terminate", "contract_not_found", P.terminate(s, id))
	_got(t, "people:terminate_quote", "contract_not_found", _ask(s, "people:terminate_quote", {"contractId": id}))


func _market(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	var free: String = P.available(s, P.MECHANIC)[0]["personId"]
	_got(t, "market:offer", "amount_not_positive", P.offer(s, free, 0))
	_got(t, "market:offer", "salary_out_of_range", P.offer(s, free, Int64.MAX))
	_got(t, "market:quote", "amount_not_positive", _ask(s, "market:quote", {"personId": free, "monthlyCents": 0}))
	_got(t, "market:quote", "salary_out_of_range", _ask(s, "market:quote", {"personId": free, "monthlyCents": Int64.MAX}))
	var engineer: String = P.available(s, P.ENGINEER)[0]["personId"]
	_got(t, "market:offer", "capacity_exceeded", P.offer(s, engineer, 400000))
	_got(t, "market:quote", "capacity_exceeded", _ask(s, "market:quote", {"personId": engineer}))
	var row := P.propose(s, P.MECHANIC)
	_got(t, "market:offer", "offer_already_pending", P.offer(s, row["personId"], row["askingMonthlyCents"]))
	C.go_to(s, D.at(1, 2, 1))
	_got(t, "market:offer", "person_unavailable", P.offer(s, row["personId"], row["askingMonthlyCents"]))
	_got(t, "market:quote", "person_unavailable", _ask(s, "market:quote", {"personId": row["personId"]}))
	var youth: String = A.ask(s, "list").value.filter(func(y: Dictionary) -> bool: return y["age"] < 18)[0]["personId"]
	_got(t, "market:offer", "underage", P.offer_driver(s, youth, "titular", 1000000))
	_got(t, "market:quote", "underage", _ask(s, "market:quote", {"personId": youth, "role": "titular"}))
	P.hire_driver(s, "titular", 2)
	var driver: String = P.drivers(s)[0]["personId"]
	_got(t, "market:offer", "roster_full", P.offer_driver(s, driver, "titular", 100000000))
	_got(t, "market:quote", "roster_full", _ask(s, "market:quote", {"personId": driver, "role": "titular"}))
	free = P.available(s, P.MECHANIC)[0]["personId"]
	P.leave_cash(s, 1)
	_got(t, "market:quote", "insufficient_free_cash", _ask(s, "market:quote", {"personId": free}))
	P.leave_margin(s, 1)
	_got(t, "market:quote", "cap_margin_exceeded", _ask(s, "market:quote", {"personId": free}))
	_got(t, "economy:can_charge", "cap_margin_exceeded", _ask(s, "economy:can_charge", {"kind": "development", "amountCents": 2}, "reason"))


## A segunda pessoa da mesma rival no mesmo mês (DEV-025B).
func _loss_limit(t) -> void:
	var s := R.career()
	C.go_to(s, D.at(1, 1, 1))
	P.leave_cash(s, 900000000)
	var theirs: Array = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == R.TEAM and c["functionId"] == P.MECHANIC)
	P.offer(s, theirs[0]["personId"], theirs[0]["monthlyCents"] * 2)
	C.go_to(s, D.at(1, 2, 1))
	_got(t, "market:offer", "team_loss_limit", P.offer(s, theirs[1]["personId"], theirs[1]["monthlyCents"] * 2))
	_got(t, "market:quote", "team_loss_limit", _ask(s, "market:quote", {"personId": theirs[1]["personId"], "monthlyCents": theirs[1]["monthlyCents"] * 2}))


func _academy(t) -> void:
	var s := A.career(1)
	var ids := A.youth_ids(s)
	var other: String = P.drivers(s)[0]["personId"]
	_got(t, "academy:fund", "not_youth", A.fund(s, other))
	_got(t, "academy:watch", "not_youth", A.run(s, "watch", {"personId": other}))
	_got(t, "academy:quote", "not_youth", _ask(s, "academy:quote", {"personId": other}))
	_got(t, "academy:fund", "too_many_priorities", A.fund(s, ids[0], [0, 1, 2, 3]))
	t.ok(A.fund(s, ids[0]), "primeiro toque")
	_got(t, "academy:fund", "already_funded", A.fund(s, ids[0]))
	_got(t, "academy:quote", "already_funded", _ask(s, "academy:quote", {"personId": ids[0]}))
	_got(t, "academy:set_priorities", "too_many_priorities", A.run(s, "set_priorities", {"personId": ids[0], "priorities": A.ids([0, 1, 2, 3])}))
	_got(t, "academy:fund", "no_vacancy", A.fund(s, ids[1]))
	_got(t, "academy:quote", "no_vacancy", _ask(s, "academy:quote", {"personId": ids[1]}))
	t.ok(A.run(s, "end_funding", {"personId": ids[0]}), "primeiro toque")
	_got(t, "academy:end_funding", "not_funded", A.run(s, "end_funding", {"personId": ids[0]}))
	_got(t, "academy:set_priorities", "not_funded", A.run(s, "set_priorities", {"personId": ids[0], "priorities": []}))
	t.ok(A.run(s, "watch", {"personId": ids[0]}), "primeiro toque")
	_got(t, "academy:watch", "already_watched", A.run(s, "watch", {"personId": ids[0]}))
	t.ok(A.run(s, "unwatch", {"personId": ids[0]}), "primeiro toque")
	_got(t, "academy:unwatch", "not_watched", A.run(s, "unwatch", {"personId": ids[0]}))
	_got(t, "academy:set_filter", "filter_too_many", A.run(s, "set_filter", {"minimums": _minimums([0, 1, 2, 3])}))
	_got(t, "academy:set_filter", "filter_attribute_repeated", A.run(s, "set_filter", {"minimums": _minimums([0, 0])}))
	P.leave_cash(s, 1)
	_got(t, "academy:fund", "cash_unavailable", A.fund(s, ids[1]))
	_got(t, "academy:quote", "cash_unavailable", _ask(s, "academy:quote", {"personId": ids[1]}))


static func _minimums(positions: Array) -> Array:
	return A.ids(positions).map(func(id: String) -> Dictionary: return {"attributeId": id, "minEstimate": 40})


## Folha vencida em janeiro: em abril a equipe está em crise.
func _crisis(t) -> void:
	var s := P.career([L.AERO])
	K.owe(s, "folha", 100000000000, D.at(1, 2))
	C.go_to(s, D.at(4, 3))
	_got(t, "economy:can_charge", "financial_crisis", _ask(s, "economy:can_charge", {"kind": "marketing", "amountCents": 1}, "reason"))
	_got(t, "facilities:order_build", "financial_crisis", L.build(s, L.RESEARCH[1]))
	_got(t, "facilities:order_upgrade", "financial_crisis", L.upgrade(s, L.AERO))
	_got(t, "facilities:quote", "financial_crisis", _ask(s, "facilities:quote", {"facilityId": L.RESEARCH[1]}, "workReason"))


## A crise vira insolvência e encerra a carreira.
func _after_the_end(t) -> void:
	var s := P.career()
	K.owe(s, "folha", 100000000000, D.at(1, 2))
	var turn := D.turn(s)
	while turn.is_ok and turn.value["stoppedBy"] != "career_ended":
		turn = D.turn(s)
	_got(t, "TurnService.advance", "career_ended", D.turn(s))
	_got(t, "calendar:step", "career_ended", D.step(s, D.at(12, 31)))
	_got(t, "commercial:accept_offer", "career_ended", C.accept(s, "sponsor_offer:1"))


## Respostas a propostas: pela regra pura, com equipes sintéticas.
func test_responses(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	var id: String = P.available(s, P.MECHANIC)[0]["personId"]
	var people := {id: P.candidate(s, id)}
	var asking: int = people[id]["askingCents"]
	var context := P.context(D.at(1, 2), people, {"team:1": {}, "team:2": {}})
	var answers := Resolution.resolve([P.bid(1, "team:1", id, asking - 1), P.bid(2, "team:1", id, asking), P.bid(3, "team:2", id, asking * 2)],
			context, P.market_slice(), P.stream())
	var reasons := answers.values()
	reasons.sort()
	t.eq(reasons, ["", "below_asking", "outbid"], "uma aceita, uma abaixo do pedido e uma superada")
	var broken := Resolution.resolve([P.bid(1, "team:1", id, Int64.MAX)], context, P.market_slice(), P.stream())
	t.eq(broken.values(), ["calculation_failed"], "salário que estoura a conta")
	var hired: Dictionary = people[id].merged({"free": false, "contract": {"contractId": "staff_contract:9", "teamId": "team:2", "monthlyCents": asking * 3, "seasonsLeft": 1, "feeCents": 0}}, true)
	var stayed := Resolution.resolve([P.bid(1, "team:1", id, asking).merged({"fromTeamId": "team:2"})], context.merged({"people": {id: hired}}, true), P.market_slice(), P.stream())
	t.eq(stayed.values(), ["stayed_with_team"], "o contrato atual vence")
	t.eq([reasons[1], reasons[2], broken.values()[0], stayed.values()[0]], Table.RESPONSE.keys(), "todas as da tabela")


func test_defensive_refusals(t) -> void:
	var got := {}
	var see := func(r: Variant) -> void: got[r.context.get("reason") if r is Result else r] = true
	var s := P.career()
	C.go_to(s, D.at(1, 1, 1))
	var section := C.section(s)
	var offer: Dictionary = section["offers"][0]
	var signed := {"id": "sponsor_contract:1", "slotId": offer["slotId"], "sponsorId": "sponsor:outro"}
	for contract: Dictionary in [signed, signed.merged({"slotId": "outro", "sponsorId": offer["sponsorId"]}, true)]:
		see.call(TeamCommercial.accept(C.team({"section": section.merged({"contracts": [contract]}, true)}), C.slice(), D.at(1, 1, 1), offer["id"]))
	see.call(K.repay(s, "loan:99"))
	see.call(K.take(s, K.MIN, 13))
	see.call(D.step(s, D.at(1, 1, 0, 2)))
	see.call(Termination.penalty({"endSeason": 1, "monthlyCents": 1}, D.at(1, 1, 0, 2), 5000))
	var free: String = P.available(s, P.MECHANIC)[0]["personId"]
	see.call(P.offer(s, "person:9999", 1000000))
	see.call(P.offer(s, free, 1000000, 6))
	see.call(P.offer_driver(s, free, "titular", 1000000))
	see.call(TeamAcademy.funding_problem({"facilities": [], "section": AcademySection.empty(D.at(1, 1))}, P.academy_slice(), {"personId": "person:1", "age": 40}))
	var watching := AcademySection.empty(D.at(1, 1))
	watching["watchlist"] = range(1, P.academy_slice()["watchlistMax"] + 1).map(func(i: int) -> String: return "person:%d" % i)
	see.call(TeamAcademy.watch(watching, P.academy_slice(), {"personId": "person:99"}))
	var youth: String = A.youth_ids(A.career(1))[0]
	see.call(A.run(A.career(1), "fund", {"personId": youth, "priorities": ["driver_attribute:x"]}))
	see.call(A.fund(A.career(1), youth, [0, 0]))
	see.call(A.run(s, "set_filter", {"minimums": [{"attributeId": "driver_attribute:x", "minEstimate": 40}]}))
	see.call(A.run(s, "set_filter", {"minimums": [{"attributeId": A.ids([0])[0], "minEstimate": 101}]}))
	var expected := Table.DEFENSIVE.keys()
	var seen := got.keys()
	expected.sort()
	seen.sort()
	t.eq(seen, expected, "cada recusa defensiva pela regra ou pelo comando que a tabela diz")


## Vencimento recusado por um módulo: o turno embrulha o motivo, e nem o embrulho
## nem a causa aparecem na tela.
func test_turn_hides_the_cause(t) -> void:
	var refuse := func(_ctx: Dictionary, _keys: Array, _event: Dictionary) -> Result: return Result.failure(Result.INVALID_STATE, {"reason": "insufficient_free_cash", "field": "x"})
	var s := D.career([D.owner("aa", [D.item(D.at(1, 1, 5), "income", "k")], refuse)])
	var turn := D.turn(s)
	t.eq([turn.context.get("reason"), turn.context["cause"]["context"]["reason"]], ["due_processing_refused", "insufficient_free_cash"], "embrulho e causa")
	t.eq(Reason.text(turn.context["reason"]), Text.t("io.unknown"), "a tela mostra o genérico")


# --- 4. Controles negativos -------------------------------------------------

## Caminhos fictícios, montados para o verificador de dependências não os procurar.
const ROOT := "res:/" + "/"
const HERE := ROOT + "probe.gd"
const PROBE := """extends RefCounted
const NEW := "by_constant"
const Other := preload("@probe_other.gd")


static func direct() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "by_literal", "field": "x"})


static func through() -> Result:
	return _refuse("by_function", "x")


static func from_constant() -> Result:
	return _refuse(NEW, "x")


static func from_other() -> Result:
	return _refuse(Other.FAR, "x") if true else Other.refuse("by_other_file")


static func as_text(limit: int) -> String:
	if limit > 1:
		return "by_return"
	return "" if limit == 0 else "by_ternary"


static func held() -> Result:
	var problem: String = "by_variable"
	return _refuse(problem, "x")


static func check_save() -> String:
	return "only_in_save"


static func _refuse(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
"""
const PROBE_OTHER := """extends RefCounted
const FAR := "by_far_constant"


static func refuse(why: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": why})
"""


func test_scanner_controls(t) -> void:
	var sources := {HERE: PROBE.replace("@", ROOT), ROOT + "probe_other.gd": PROBE_OTHER}
	var found := Scanner.scan(sources, {HERE: ["check_save"]}).keys()
	found.sort()
	t.eq(found, ["by_constant", "by_far_constant", "by_function", "by_literal", "by_other_file", "by_return", "by_ternary", "by_variable"],
			"todas as formas apanhadas; a conferência de save, não")
	t.is_true(Scanner.scan(sources, {}).has("only_in_save"), "fora da lista, ela seria apanhada")
	t.eq(Scanner.missing_functions(sources, {HERE: ["gone", "held"], ROOT + "gone.gd": ["x"]}), [HERE + ":gone", ROOT + "gone.gd:x"] as Array[String],
			"função que não existe mais")
	for built: String in ["\"by_\" + kind", "\"by_%s\" % kind", "kind + \"_x\"", "PREFIX + kind", "\"by_{x}\".format({})"]:
		var source := "static func f(kind: String) -> Result:\n\treturn Result.failure(Result.INVALID_STATE, {\"reason\": %s, \"field\": \"x\"})\n" % built
		t.eq(Scanner.built_reasons({ROOT + "a.gd": source}), ["a.gd:f"] as Array[String], "motivo montado: %s" % built)
