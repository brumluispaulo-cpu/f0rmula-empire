extends RefCounted
## DEV-014 T04 e T05 (recebimento) — cobrança imediata, recebimento e prévia pela
## sessão: travas de caixa e margem, recusa que desfaz o módulo pedinte e
## `ifAffordable`. Também as consultas e os pedidos malformados.

const Result := preload("res://core/contracts/result.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const CAP := 2500000000


func _refused(t, s: RefCounted, requests: Array, code: String, reason: String, label: String) -> void:
	var before := M.fingerprint(s)
	var r := E.emit(s, requests)
	t.eq([r.code, r.context.get("reason")], [code, reason], label)
	t.eq(M.fingerprint(s), before, "%s: tudo desfeito, inclusive no módulo pedinte" % label)


func test_charge(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	var entries: int = F.state(s)["finance"]["ledger"].size()
	t.ok(E.emit(s, [["charge_requested", E.charge("facility_purchase", 400, "obra")]]), "aceita")
	t.eq(F.state(s)["finance"]["ledger"][-1], {"entry": entries + 1, "kind": "facility_purchase", "referenceId": "facility_work:1",
			"amountCents": -400, "season": 1, "month": 1, "day": 1}, "lançamento negativo")
	t.eq(E.log_of(s)[-1], ["charged", {"key": "obra", "entry": entries + 1, "amountCents": 400}], "evento com o número do lançamento")
	t.eq([E.balance(s)["cashCents"], E.balance(s)["freeCashCents"], E.ledger_sum(s)], [600, 600, 600], "caixa, livre e soma do razão")
	_refused(t, s, [["charge_requested", E.charge("marketing", 601, "x")]], Result.INVALID_STATE, "insufficient_free_cash", "um centavo a mais")
	_refused(t, s, [["charge_requested", E.charge("marketing", 600, "a")], ["charge_requested", E.charge("marketing", 1, "b")]],
			Result.INVALID_STATE, "insufficient_free_cash", "operação composta")
	t.ok(E.emit(s, [["charge_requested", E.charge("marketing", 600, "tudo")]]), "exatamente o livre")
	t.eq(E.balance(s)["cashCents"], 0, "zerado")


func test_obligations_reduce_free_cash(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(300, D.at(2, 1)), E.due(300, D.at(12, 31, 23)), E.due(900, D.at(1, 1, 0, 2))])]])
	t.eq(E.balance(s), {"cashCents": 1000, "freeCashCents": 400, "pendingCents": 1500, "overdueCents": 0}, "só até 31/12")
	_refused(t, s, [["charge_requested", E.charge("marketing", 401, "x")]], Result.INVALID_STATE, "insufficient_free_cash", "dinheiro da folha")
	t.ok(E.emit(s, [["charge_requested", E.charge("marketing", 400, "x")]]), "até o livre")


func test_margin(t) -> void:
	var s := E.career([E.client("staff")])
	E.emit(s, [["income_requested", E.charge("sponsor_income", CAP, "aporte")]])
	t.eq(E.cap(s), {"season": 1, "capCents": CAP, "spentCents": 0, "reservedCents": 0, "marginCents": CAP}, "abertura fora do teto")
	t.ok(E.emit(s, [["charge_requested", E.charge("development", CAP - 10, "carro")]]), "dentro")
	t.eq([E.cap(s)["spentCents"], E.cap(s)["marginCents"]], [CAP - 10, 10], "conta no gasto")
	_refused(t, s, [["charge_requested", E.charge("development", 11, "x")]], Result.INVALID_STATE, "cap_margin_exceeded", "acima da margem")
	t.ok(E.emit(s, [["charge_requested", E.charge("marketing", 11, "x")]]), "fora do teto não usa margem")
	t.ok(E.emit(s, [["charge_requested", E.charge("development", 10, "y")]]), "exatamente a margem")
	t.eq(E.cap(s)["marginCents"], 0, "margem zerada")


func test_if_affordable(t) -> void:
	var s := E.career([E.client("staff")], 100)
	var optional := {"ifAffordable": true}
	t.ok(E.emit(s, [["charge_requested", E.charge("marketing", 101, "caro", optional)], ["charge_requested", E.charge("marketing", 80, "bom", optional)]]),
			"não recusa")
	t.eq(E.log_of(s).slice(-2).map(func(e: Array) -> Array: return [e[0], e[1]["key"], e[1].get("reason")]),
			[["charge_declined", "caro", "insufficient_free_cash"], ["charged", "bom", null]], "declinada e aceita")
	t.eq(E.balance(s)["cashCents"], 20, "só a aceita sai do caixa")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 2 * CAP, "aporte")]])
	t.ok(E.emit(s, [["charge_requested", E.charge("development", CAP + 1, "carro", optional)]]), "margem")
	t.eq(E.log_of(s)[-1], ["charge_declined", {"key": "carro", "reason": "cap_margin_exceeded"}], "declinada pela margem")
	_refused(t, s, [["charge_requested", E.charge("marketing", 101, "x", {"ifAffordable": false})], ["charge_requested", E.charge("marketing", 2 * CAP, "y")]],
			Result.INVALID_STATE, "insufficient_free_cash", "false é recusa normal")


func test_income(t) -> void:
	var s := E.career([E.client("staff")], 0)
	var entries: int = F.state(s)["finance"]["ledger"].size()
	t.ok(E.emit(s, [["income_requested", E.charge("sponsor_income", 70, "cota")], ["income_requested", E.charge("broadcast_income", 5, "tv")]]), "aceito")
	t.eq(E.log_of(s).slice(-2), [["received", {"key": "cota", "entry": entries + 1, "amountCents": 70}],
			["received", {"key": "tv", "entry": entries + 2, "amountCents": 5}]], "eventos")
	t.eq([E.balance(s)["cashCents"], E.ledger_sum(s), E.cap(s)["spentCents"]], [75, 75, 0], "caixa e razão; entrada não mexe no teto")


func test_bad_requests(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	for kind: String in ["race_prize", "investor_settlement"]:
		for suffix: String in ["charge_requested", "income_requested"]:
			_refused(t, s, [[suffix, E.charge(kind, 1, "x")]], Result.NOT_IMPLEMENTED, "official_result_required", "%s %s" % [suffix, kind])
		_refused(t, s, [["obligation_requested", E.commitment("x", [E.due(1, D.at(2, 1))], {"kind": kind})]], Result.NOT_IMPLEMENTED,
				"official_result_required", "obrigação %s" % kind)
	for case in [["charge_requested", E.charge("sponsor_income", 1, "x"), "ledger_kind_wrong_direction"],
			["income_requested", E.charge("marketing", 1, "x"), "ledger_kind_wrong_direction"],
			["charge_requested", E.charge("synthetic", 1, "x"), "unknown_ledger_kind"],
			["charge_requested", E.charge("marketing", 0, "x"), "amount_not_positive"],
			["charge_requested", E.charge("marketing", -5, "x", {"ifAffordable": true}), "amount_not_positive"],
			["income_requested", E.charge("sponsor_income", -5, "x"), "amount_not_positive"],
			["income_requested", E.charge("sponsor_income", 5, "x", {"ifAffordable": true}), "unexpected_field"],
			["charge_requested", {"kind": "marketing", "amountCents": 1, "key": "x"}, "missing_field"],
			["charge_requested", E.charge("marketing", 1, "x", {"voluntary": true}), "unexpected_field"],
			["charge_requested", E.charge("marketing", 1, "com espaço"), "invalid_key"],
			["charge_requested", {"kind": "marketing", "amountCents": 1.0, "referenceId": "team:1", "key": "x"}, "wrong_type"]]:
		_refused(t, s, [[case[0], case[1]]], Result.INVALID_ARGUMENT, case[2], "%s: %s" % [case[0], case[2]])


## A8: além de investidor, equipe e instalação, só obrigação já alocada.
func test_references(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	var next: int = F.state(s)["nextEntitySequence"]
	for bad: String in ["obligation:%d" % next, "obligation:0", "contract:1", "driver:1", "team:2"]:
		_refused(t, s, [["charge_requested", E.charge("marketing", 1, "x").merged({"referenceId": bad}, true)]], Result.NOT_FOUND, "unknown_reference", bad)
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(1, D.at(2, 1))])]])
	for good: String in ["obligation:%d" % next, "facility_instance:2", "team:1"]:
		t.ok(E.emit(s, [["charge_requested", E.charge("marketing", 1, "x").merged({"referenceId": good}, true)]]), good)


func test_preview(t) -> void:
	var s := E.career([E.client("staff")], 1000)
	var ask := func(params: Dictionary) -> Variant:
		var r: Result = s.query(F.qry("economy:can_charge", params))
		return [r.value["allowed"], r.value["reason"], r.value["freeCashCents"], r.value["freeMarginCents"]] if r.is_ok else r.context.get("reason")
	var before := M.fingerprint(s)
	t.eq(ask.call({"kind": "marketing", "amountCents": 1000}), [true, null, 1000, CAP], "cabe")
	t.eq(ask.call({"kind": "marketing", "amountCents": 1001}), [false, "insufficient_free_cash", 1000, CAP], "não cabe")
	t.eq(ask.call({"kind": "salary_other", "amountCents": 100, "totalUntilSeasonEndCents": 1200}), [false, "insufficient_free_cash", 1000, CAP],
			"compromisso pelo total, não pela primeira parcela")
	t.eq(ask.call({"kind": "salary_other", "amountCents": 5000, "totalUntilSeasonEndCents": 0}), [true, null, 1000, CAP], "nada até 31/12")
	t.eq(ask.call({"kind": "race_prize", "amountCents": 1}), "official_result_required", "bloqueado")
	t.eq(ask.call({"kind": "marketing", "amountCents": 1, "totalUntilSeasonEndCents": -1}), "amount_not_positive", "total negativo")
	t.eq(M.fingerprint(s), before, "pura")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 2 * CAP, "aporte")]])
	t.eq(ask.call({"kind": "development", "amountCents": 1, "totalUntilSeasonEndCents": CAP + 1}), [false, "cap_margin_exceeded", 2 * CAP + 1000, CAP],
			"total contra a margem")


func test_queries(t) -> void:
	var s := E.career([E.client("staff")], 100)
	E.emit(s, [["obligation_requested", E.commitment("folha", [E.due(70, D.at(1, 3)), E.due(70, D.at(1, 4, 9))])]])
	t.eq(E.open(s), ["folha#0", "folha#1"], "lista em ordem")
	var days: Result = s.query(F.qry("economy:projection", {"until": {"season": 1, "month": 1, "day": 5}}))
	t.eq(days.value["days"].map(func(d: Dictionary) -> Array: return [d["date"]["day"], d["balanceCents"]]),
			[[1, 100], [2, 100], [3, 30], [4, -40], [5, -40]], "saldo dia a dia, falta visível")
	t.eq(s.query(F.qry("economy:projection", {"until": {"season": 1, "month": 12, "day": 31}})).value["days"][-1]["date"],
			{"season": 1, "month": 12, "day": 31}, "até o fim da temporada (DEV-016 §4.3)")
	for bad: Variant in [{"season": 2, "month": 1, "day": 1}, {"season": 1, "month": 2, "day": 30}, null]:
		t.fails(s.query(F.qry("economy:projection", {"until": bad})), Result.INVALID_ARGUMENT, "até %s" % [bad])
	for type: String in ["economy:balance", "economy:cap", "economy:obligations", "economy:projection"]:
		t.fails(s.query(F.qry(type, {"outro": 1})), Result.INVALID_ARGUMENT, "%s com parâmetro estranho" % type)
	var draft := M.session(E.registry([E.client("staff")]))
	for case in [["economy:balance", {}], ["economy:cap", {}], ["economy:obligations", {}], ["economy:projection", {"until": {"season": 1, "month": 2, "day": 1}}],
			["economy:can_charge", {"kind": "marketing", "amountCents": 1}]]:
		t.fails(draft.query(F.qry(case[0], case[1])), Result.INVALID_STATE, "%s antes da equipe" % case[0])
	t.ok_value(draft.query(F.qry("economy:next_due")), null, "rascunho sem vencimento")
