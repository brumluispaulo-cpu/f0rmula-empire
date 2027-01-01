extends RefCounted
## DEV-026A T07 — correções de segurança da §4.9 (A09). Cada save adulterado é
## recusado como corrompido com o motivo próprio, e nenhum save legítimo é: os casos
## nomeados abrem, salvam e reabrem.

const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const LedgerKinds := preload("res://core/domain/economy/ledger_kinds.gd")
const LedgerReferences := preload("res://core/domain/economy/ledger_references.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const Result := preload("res://core/contracts/result.gd")
const Snapshots := preload("res://tests/fixtures/modules/legacy_snapshots.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")
const TL := preload("res://tests/fixtures/modules/termination_lab.gd")

const OPENS := ["ok", null]


func _hired() -> Dictionary:
	return Composition.restore(PL.Format.decode(PL.sample("d26a_team"), 1)["envelope"]).value.capture_snapshot().value.duplicate(true)


func _refused(t, e: Dictionary, reason: String, message: String) -> void:
	t.eq(T.answer(e), [Result.INVALID_STATE, reason], message)


# --- Saves adulterados --------------------------------------------------------------

## 06: uma instalação que ninguém pagou, com preço para revender.
func test_invented_facility(t) -> void:
	for cents: int in [1, 5000000000]:
		var e := T.busy()
		var id := T.new_id(e, "facility_instance")
		T.state(e)["facilities"].append({"id": id, "facilityId": L.TRAINING, "level": 1, "costCents": cents, "acquiredSeason": 1, "acquiredMonth": 1, "acquiredDay": 1})
		T.section(e, "facilities")["levelCosts"][id] = [{"costCents": cents, "workId": null}]
		_refused(t, e, "facility_cost_outside_opening", "custo %d fora da abertura" % cents)


## 07a: agendar de novo a transmissão que já entrou.
func test_broadcast_twice(t) -> void:
	var e := T.busy()
	T.section(e, "commercial")["nextBroadcastAt"] = D.at(6, 1)
	_refused(t, e, "broadcast_already_received", "segunda transmissão da temporada")
	e = T.busy()
	T.section(e, "commercial")["nextBroadcastAt"] = D.at(1, 1, 0, 2)
	t.eq(T.answer(e), OPENS, "a da temporada seguinte é legítima")


## 07b: o save da SEC-020, 4 níveis pagos contra 5 existentes, e o contrário.
func test_levels_against_the_ledger(t) -> void:
	var e := T.busy()
	T.post(e, "facility_sale", T.state(e)["facilities"][0]["id"], 100)
	_refused(t, e, "facility_levels_not_reconciled", "vendeu e ficou com o nível")
	e = T.busy()
	T.post(e, "facility_purchase", T.new_id(e, "facility_work"), -100)
	_refused(t, e, "facility_levels_not_reconciled", "obra paga que não deu em nada")
	e = T.busy()
	var work: Dictionary = T.section(e, "facilities")["works"][0]
	T.section(e, "facilities")["works"].remove_at(0)
	_refused(t, e, "facility_levels_not_reconciled", "obra sumida: %s" % work["id"])


## 08: de quem é a manutenção.
func test_facility_of_an_obligation(t) -> void:
	var e := T.busy()
	T.owe(e, {"key": "facility_instance:%d" % (T.state(e)["nextEntitySequence"] - 1), "dueAt": D.at(12, 1)})
	_refused(t, e, "maintenance_of_unknown_instance", "pendente de instalação que nunca houve")
	e = T.busy()
	T.owe(e, {"key": "outra", "dueAt": D.at(12, 1)})
	_refused(t, e, "maintenance_of_unknown_instance", "chave que não é instalação")


func test_requester_must_be_a_module(t) -> void:
	for requester: String in ["competition", "career", "stranger"]:
		var e := T.busy()
		T.owe(e, {"requester": requester, "key": "k", "dueAt": D.at(12, 1)})
		_refused(t, e, "unknown_requester", requester)


## 08: cada tipo com uma referência que existe, mas é de outra entidade.
func test_ledger_reference_of_the_wrong_kind(t) -> void:
	var e := _hired()
	var next: int = T.state(e)["nextEntitySequence"]
	var all := {"team": T.state(e)["team"]["id"], "investor": T.state(e)["team"]["initialInvestor"]["investorId"]}
	for id_namespace: String in ["facility_instance", "obligation", "sponsor_contract", "loan", "facility_work", "staff_contract", "academy_funding"]:
		all[id_namespace] = "%s:%d" % [id_namespace, next - 1]
	for kind: String in LedgerReferences.ACCEPTED:
		for id_namespace: String in all:
			var ledger := [{"kind": kind, "referenceId": all[id_namespace], "amountCents": LedgerKinds.KINDS[kind]["sign"]}]
			t.eq(LedgerReferences.first_unexpected(ledger, 1), -1 if LedgerReferences.ACCEPTED[kind].has(id_namespace) else 0, "%s → %s" % [kind, id_namespace])
	for kind: String in ["development", "marketing"]:
		t.eq(LedgerReferences.first_unexpected([{"kind": kind, "referenceId": all["loan"], "amountCents": -1}], 0), -1, kind + ": sem recusa nova")
	# Todo tipo do jogo tem regra ou está dispensado de propósito.
	t.eq(LedgerKinds.KINDS.keys().filter(func(k: String) -> bool: return not LedgerReferences.ACCEPTED.has(k)), ["development", "marketing"] + LedgerKinds.RIVAL_ONLY, "tabela completa; o que só uma rival tem é recusado no razão do jogador (DEV-025B)")
	# E no save inteiro, um de cada sinal.
	T.post(e, "salary_other", all["team"], -100)
	_refused(t, e, "ledger_reference_not_of_kind", "salário da equipe")
	e = _hired()
	T.post(e, "facility_purchase", T.state(e)["facilities"][0]["id"], -100)
	_refused(t, e, "ledger_reference_not_of_kind", "instalação da abertura comprada outra vez")


## 09: patrocínio que não pagou a assinatura e temporada 1 acima do valor anual.
func test_sponsor_contracts_and_offers(t) -> void:
	var e := T.busy()
	var contract: Dictionary = T.section(e, "commercial")["contracts"][0]
	for entry: Dictionary in T.state(e)["finance"]["ledger"]:
		if entry["referenceId"] == contract["id"]:
			entry["referenceId"] = "sponsor_contract:1"
			contract["season1ValueCents"] -= entry["amountCents"]
	_refused(t, e, "sponsor_signature_not_received", "nada recebido no ato")
	e = T.busy()
	var offer: Dictionary = T.section(e, "commercial")["offers"][0]
	offer["season1ValueCents"] = offer["annualValueCents"] + 1
	_refused(t, e, "sponsor_season1_above_annual", "oferta")
	e = T.busy()
	contract = T.section(e, "commercial")["contracts"][0]
	var extra: int = contract["annualValueCents"] - contract["season1ValueCents"] + 1
	contract["season1ValueCents"] += extra
	contract["finalShareCents"] += extra
	_refused(t, e, "sponsor_season1_above_annual", "contrato")


## 11: em dezembro não há parcela na temporada, e um empréstimo inventado fecha com
## o razão.
func test_loans_over_the_limits(t) -> void:
	for case: Array in [[21, 12, "too_many_active_loans"], [1, 18, "loan_term_unknown"], [1, 48, "loan_term_unknown"], [20, 36, null]]:
		var e := _december()
		for i: int in case[0]:
			var loan := Loans.create(T.new_id(e, "loan"), 1000000, case[1], D.at(12, 5, 7))
			T.section(e, "economy")["loans"].append(loan)
			T.post(e, "loan_disbursement", loan["id"], 1000000)
		t.eq(T.answer(e), OPENS if case[2] == null else [Result.INVALID_STATE, case[2]], "%d de %d meses" % [case[0], case[1]])
	t.eq([Loans.MAX_ACTIVE_SAVED, Loans.SAVED_TERMS], [20, [12, 24, 36]], "constantes: só crescem")
	var rules: Dictionary = E.slice()["credit"]
	t.is_true(rules["maxActiveLoans"] <= Loans.MAX_ACTIVE_SAVED and rules["termsMonths"].all(func(m: int) -> bool: return Loans.SAVED_TERMS.has(m)),
			"e cobrem o catálogo de hoje")


func _december() -> Dictionary:
	var s: RefCounted = T.open(T.early()).value
	C.go_to(s, D.at(12, 5, 7))
	return s.capture_snapshot().value.duplicate(true)


func test_contract_without_salary(t) -> void:
	var e := _hired()
	t.eq(T.answer(e), OPENS, "controle")
	var id: String = T.section(e, "people")["contracts"][0]["id"]
	PL.drop(e, func(x: Dictionary) -> bool: return x["referenceId"] == id)
	t.eq(T.answer(e), OPENS, "a folha em aberto basta")
	var economy := T.section(e, "economy")
	economy["obligations"] = economy["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] != id)
	_refused(t, e, "contract_without_salary", "nem lançamento nem folha")


func test_offer_to_nobody(t) -> void:
	var e := _hired()
	T.section(e, "market")["offers"][0]["personId"] = "person:%d" % (T.state(e)["nextEntitySequence"] - 1)
	_refused(t, e, "market_offer_to_unknown_person", "proposta")
	e = _hired()
	T.section(e, "market")["answers"][-1]["personId"] = "person:%d" % (T.state(e)["nextEntitySequence"] - 1)
	_refused(t, e, "market_offer_to_unknown_person", "resposta")


## As regras valem também ao salvar: a sessão viva não grava o que não abriria.
func test_same_rules_when_saving(t) -> void:
	var s: RefCounted = T.open(T.busy()).value
	t.ok(s.capture_validated(), "controle")
	s = M.created(E.registry([E.client("staff")]))
	E.emit(s, [["income_requested", {"kind": "sponsor_income", "amountCents": 5, "referenceId": "team:1", "key": "x"}]])
	var r: Result = s.capture_validated()
	t.is_false(r.is_ok, "lançamento de outro tipo de entidade: não salva")
	t.eq(r.context["cause"], "ledger_reference_not_of_kind", "motivo")


# --- Casos legítimos nomeados -------------------------------------------------------

func _legit(t, s: RefCounted, registry: RefCounted, message: String) -> void:
	t.ok(s.capture_validated(), message + ": salva")
	var saved: Dictionary = s.capture_snapshot().value
	var again := Composition.restore(saved) if registry == null else M.restore(saved, registry)
	t.ok(again, message + ": abre")
	if again.is_ok:
		t.eq(again.value.capture_snapshot().value, saved, message + ": igual")


## (1) Vendida com a manutenção de fevereiro ainda vencida: a venda pagou uma dívida
## mais antiga do mesmo valor.
func test_legit_sold_with_overdue_maintenance(t) -> void:
	var s := L.career([L.AERO])
	C.go_to(s, D.at(1, 1, 1))
	var facility := L.of(s, L.AERO)
	var price: int = L.ask(s, "quote", {"instanceId": facility["id"]}).value["saleCents"]
	K.owe(s, "tudo", E.balance(s)["cashCents"], D.at(1, 20))
	K.owe(s, "antes", price, D.at(1, 25))
	C.go_to(s, D.at(2, 1, 5))
	t.ok(L.sell(s, L.AERO), "vende")
	var late: Array = E.section(s)["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] == facility["id"])
	t.eq([L.of(s, L.AERO), late.map(func(o: Dictionary) -> String: return o["status"])], [{}, ["overdue"]], "cenário: saiu e deve fevereiro")
	_legit(t, s, L.registry(), "vendida com manutenção vencida")
	D.turn(s, 30)
	late = E.section(s)["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] == facility["id"])
	t.eq([D.now(s)["day"], late.size()], [2, 1], "cenário: no dia seguinte, ainda deve")
	_legit(t, s, L.registry(), "vendida com manutenção vencida ontem")
	var e: Dictionary = s.capture_snapshot().value.duplicate(true)
	for o: Dictionary in T.section(e, "economy")["obligations"]:
		if o["key"] == facility["id"]:
			o.merge({"status": "pending", "dueAt": D.at(3, 1)}, true)
	t.eq(L.deep(M.restore(e, L.registry())), "maintenance_of_unknown_instance", "mas pendente, não")


## (2) Contratado em dezembro: sem folha futura, só o lançamento do ato.
func test_legit_hired_in_december(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(12, 3, 7))
	P.hire(s, P.MECHANIC)
	P.hire_driver(s, P.TITULAR)
	var contracts: Array = P.people(s)["contracts"]
	t.eq([contracts.size(), contracts.map(func(c: Dictionary) -> Array: return P.payroll(s, c["id"]))], [2, [[], []]], "cenário: sem obrigação")
	_legit(t, s, P.registry(), "contratado em dezembro")


## (3) 31/12 depois de obras, vendas e cancelamento: a conta dos níveis fecha.
func test_legit_year_end_after_sales(t) -> void:
	var s := L.career([L.AERO])
	C.go_to(s, D.at(1, 10, 9))
	L.upgrade(s, L.AERO)
	L.upgrade(s, "facility:warehouse")
	t.ok(L.cancel(s, L.section(s)["works"][1]["id"]), "cancela")
	L.build(s, L.TRAINING)
	C.go_to(s, D.at(4, 1, 9))
	for type: String in [L.AERO, L.AERO, L.TRAINING]:
		t.ok(L.sell(s, type), "vende um nível de " + type)
	L.upgrade(s, "facility:garage")
	_legit(t, s, L.registry(), "obra em andamento depois das vendas")
	C.go_to(s, D.at(12, 31, 9))
	_legit(t, s, L.registry(), "31/12")


## (4) Save anterior à DEV-015, sem patrocínio, aberto em 31/12 (PEND-SEC020-13).
func test_legit_before_sponsors_on_the_last_day(t) -> void:
	var e := Legacy.envelope("V3_TEAM")
	T.state(e).merge({"month": 12, "day": 31}, true)
	var r := T.open(e)
	t.ok(r, "abre")
	if r.is_ok:
		_legit(t, r.value, null, "e salva")


## (5) Manutenção, folha e parcela já pagas: o razão cita a obrigação de cada uma.
## (6) Contrato rescindido, com salário e multa no razão.
func test_legit_paid_obligations_and_termination(t) -> void:
	for name: String in PL.SAMPLES:
		var s: RefCounted = Composition.restore(PL.Format.decode(PL.sample(name), 1)["envelope"]).value
		C.go_to(s, D.at(6, 3, 7))
		var by_kind := {}
		for entry: Dictionary in F.state(s)["finance"]["ledger"]:
			by_kind[entry["kind"]] = by_kind.get(entry["kind"], {}).merged({(entry["referenceId"] as String).get_slice(":", 0): true})
		t.eq([by_kind["facility_maintenance"].keys(), by_kind["loan_installment"].keys(), by_kind["contract_termination"].keys()],
				[["obligation"], ["obligation"], ["staff_contract"]], name + ": cenário")
		t.is_true(by_kind["salary_driver"].has_all(["staff_contract", "obligation"]), name + ": salário no ato e pela folha")
		_legit(t, s, null, name)


## (7) Multa paga pela fila das vencidas: o razão cita a obrigação. O jogo passa a
## gravar assim na DEV-021C (PEND-021C-02); aqui o lançamento entra no save.
func test_legit_penalty_paid_from_the_queue(t) -> void:
	var e := _hired()
	T.post(e, "contract_termination", T.new_id(e, "obligation"), -1000)
	t.eq(T.answer(e), OPENS, "multa paga como obrigação")
	T.post(e, "contract_termination", T.state(e)["team"]["id"], -1000)
	_refused(t, e, "ledger_reference_not_of_kind", "mas não pela equipe")


## (8) Vendida à 0h do dia 1, antes da fase da manutenção: a parcela de hoje fica
## pendente (B1). Paga ou vencida no turno seguinte, também abre.
func test_legit_sold_before_todays_maintenance(t) -> void:
	var s := P.career([L.AERO])
	var id: String = L.of(s, L.AERO)["id"]
	t.ok(L.sell(s, L.AERO), "vende em 1/1, 0h")
	var owed: Array = E.section(s)["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] == id)
	t.eq([L.of(s, L.AERO), owed.map(func(o: Dictionary) -> Array: return [o["status"], o["dueAt"]])], [{}, [["pending", D.at(1, 1)]]], "cenário")
	_legit(t, s, P.registry(), "vendida com a parcela de hoje")
	var old := Snapshots.as_v5(s.capture_snapshot().value)
	t.ok(M.restore(old, P.registry()), "e em save v5")
	var e: Dictionary = s.capture_snapshot().value.duplicate(true)
	for o: Dictionary in T.section(e, "economy")["obligations"]:
		if o["key"] == id:
			o["dueAt"] = D.at(1, 2)
	t.eq(L.deep(M.restore(e, P.registry())), "maintenance_of_unknown_instance", "a de amanhã, não")
	t.ok(D.turn(s, 1), "o turno segue")
	_legit(t, s, P.registry(), "e depois dele")


## Ações sorteadas, com captura depois de cada uma (C5): começa à 0h do dia 1, antes
## do primeiro turno, e passa por outros dias 1, também à 0h. O que o jogo produz, o jogo salva e abre.
func test_random_careers_always_save(t) -> void:
	for career_seed: int in [1, 2, 3, 4]:
		var rng := RandomNumberGenerator.new()
		rng.seed = career_seed
		var s := P.career([L.AERO, "facility:research_body"], [], true, career_seed)
		var done := {}
		var log: Array = []
		for i in 60:
			var name: String = "next_month" if i % 12 == 11 else _ACTIONS[rng.randi_range(0, _ACTIONS.size() - (4 if i < 8 else 1))]
			if not _act(s, name, rng):
				continue
			done[name] = true
			log.append("%s %s" % [name, D.now(s)])
			var saved: Result = s.capture_validated()
			if not saved.is_ok:
				t.ok(saved, "carreira %d, depois de %s" % [career_seed, log.slice(-6)])
				break
			if i % 6 == 0:
				var envelope: Dictionary = s.capture_snapshot().value
				var again := M.restore(envelope, P.registry())
				t.ok(again, "carreira %d, abre depois de %s" % [career_seed, log.slice(-3)])
		t.is_true(done.size() >= 8 and D.now(s)["month"] > 3, "carreira %d: variada (%s) e longa" % [career_seed, done.keys()])


## "turn" vem no fim: fica fora das primeiras ações.
const _ACTIONS: Array[String] = ["build", "upgrade", "sell", "cancel", "take", "repay", "accept", "decline", "offer_staff", "offer_driver", "terminate",
		"fund", "end_funding", "turn", "turn", "turn"]


## Tenta a ação com um alvo sorteado. false: não havia alvo ou o jogo recusou.
func _act(s: RefCounted, name: String, rng: RandomNumberGenerator) -> bool:
	var pick := func(items: Array) -> Variant: return null if items.is_empty() else items[rng.randi_range(0, items.size() - 1)]
	var owned: Array = F.state(s)["facilities"].map(func(f: Dictionary) -> String: return f["facilityId"])
	var target: Variant = null
	match name:
		"build":
			target = pick.call([L.TRAINING, L.AERO, "facility:research_body", "facility:research_chassis"].filter(func(id: String) -> bool: return not owned.has(id)))
			return target != null and L.build(s, target).is_ok
		"upgrade":
			return L.upgrade(s, pick.call(owned)).is_ok
		"sell":
			return L.sell(s, pick.call(owned)).is_ok
		"cancel":
			target = pick.call(L.section(s)["works"])
			return target != null and L.cancel(s, target["id"]).is_ok
		"take":
			return K.take(s, K.MIN * rng.randi_range(1, 12), pick.call([12, 24, 36])).is_ok
		"repay":
			target = pick.call(K.loans(s))
			return target != null and K.repay(s, target["id"]).is_ok
		"accept", "decline":
			target = pick.call(C.section(s)["offers"])
			return target != null and (C.accept(s, target["id"]) if name == "accept" else C.decline(s, target["id"])).is_ok
		"offer_staff":
			target = pick.call(P.available(s, pick.call([P.MECHANIC, P.TECHNICIAN, P.ADMINISTRATIVE, P.ENGINEER])))
			return target != null and P.offer(s, target["personId"], target["askingMonthlyCents"], rng.randi_range(1, 3)).is_ok
		"offer_driver":
			target = pick.call(P.drivers(s, P.ROOKIE))
			return target != null and P.offer_driver(s, target["personId"], P.RESERVE, target["reserveMonthlyCents"]).is_ok
		"terminate":
			target = pick.call(P.people(s)["contracts"])
			return target != null and P.terminate(s, target["id"]).is_ok
		"fund":
			target = pick.call(A.youth_ids(s))
			return target != null and A.fund(s, target).is_ok
		"end_funding":
			target = pick.call(A.section(s)["fundings"])
			return target != null and A.run(s, "end_funding", {"personId": target["personId"]}).is_ok
		"next_month":
			# Para assim que o relógio chega, com as fases do dia ainda por fazer.
			var first: Dictionary = D.at(mini(D.now(s)["month"] + 1, 12), 1)
			var before := {}
			while D.now(s) != first and D.position(s) != before:
				before = D.position(s)
				D.step(s, first)
			return D.now(s) == first
	return D.turn(s, rng.randi_range(1, 72)).is_ok


## As duas conferências do `people` juntas: multa adiada (DEV-021C) de um contrato e
## salário de outro, ainda ativo. Cada adulteração sai pelo próprio motivo.
func test_legit_deferred_penalty_beside_an_active_contract(t) -> void:
	var s := P.career()
	P.hire_driver(s, "titular", 2)
	var contracts: Array = P.people(s)["contracts"]
	t.eq(contracts.size(), 2, "dois pilotos")
	TL.spend_all(s, 1)
	C.go_to(s, D.at(2, 3))
	t.ok(P.terminate(s, contracts[0]["id"]), "rescinde com conta vencida")
	t.eq([TL.debts(s).size(), P.people(s)["contracts"].size()], [1, 1], "cenário: uma multa a pagar, um contrato")
	_legit(t, s, P.registry(), "multa adiada e contrato ativo")
	var good: Dictionary = s.capture_snapshot().value
	var e := good.duplicate(true)
	T.section(e, "economy")["obligations"].filter(func(o: Dictionary) -> bool: return o["kind"] == TL.KIND)[0]["amountCents"] -= 1
	t.eq(L.deep(M.restore(e, P.registry())), "termination_debt_unfounded", "multa de outro valor")
	e = good.duplicate(true)
	var active: String = contracts[1]["id"]
	PL.drop(e, func(x: Dictionary) -> bool: return x["referenceId"] == active)
	var economy := T.section(e, "economy")
	economy["obligations"] = economy["obligations"].filter(func(o: Dictionary) -> bool: return o["key"] != active)
	t.eq(L.deep(M.restore(e, P.registry())), "contract_without_salary", "contrato sem salário")


## Academia (DEV-023+024): a mensalidade do ato cita o financiamento; as seguintes,
## a obrigação.
func test_legit_academy_fees(t) -> void:
	var s := A.career()
	t.ok(A.fund(s, A.youth_ids(s)[0]), "financia")
	C.go_to(s, D.at(3, 2, 1))
	var cited := {}
	for entry: Dictionary in F.state(s)["finance"]["ledger"]:
		if entry["kind"] == LedgerKinds.ACADEMY_FEE:
			cited[(entry["referenceId"] as String).get_slice(":", 0)] = true
	t.eq(cited.keys(), ["academy_funding", "obligation"], "cenário")
	_legit(t, s, A.registry(), "academia")


## Carreira encerrada continua abrindo.
func test_legit_ended_career(t) -> void:
	var s := K.opened(100)
	K.owe(s, "folha", 500, D.at(1, 5))
	while F.state(s)["endedAt"] == null and D.turn(s).is_ok:
		pass
	t.is_true(F.state(s)["endedAt"] != null, "cenário")
	_legit(t, s, K.registry(), "encerrada")
