extends RefCounted
## DEV-017 T09 — save e replay com empréstimo e atraso em curso, conversão de
## saves reais da DEV-014 (v3) e da DEV-015 (v4), recusa pelo app anterior e
## seção adulterada (A12, A14).

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const P := 20000000


## Um empréstimo ativo com a parcela de fevereiro vencida, outro quitado; 10/2.
func _in_trouble() -> RefCounted:
	var s := K.opened(0)
	K.take(s, P)
	K.take(s, K.MIN, 24)
	K.repay(s, K.loans(s)[1]["id"])
	K.owe(s, "gasto", P, D.at(1, 20))
	C.go_to(s, D.at(2, 10))
	return s


func test_save_and_replay(t) -> void:
	var s := _in_trouble()
	t.eq([K.loans(s).map(func(l: Dictionary) -> String: return l["status"]), E.section(s)["nextMilestoneAt"]], [["active", "repaid"], D.at(5, 2)], "cenário")
	var lab := Lab.open(K.registry())
	t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "grava")
	var again: RefCounted = Composition.open(lab.store.load_slot("slot:1").value["validated"], K.registry()).value
	lab.close()
	t.eq(again.capture_snapshot().value, s.capture_snapshot().value, "reabre idêntico")
	for one: RefCounted in [s, again]:
		C.go_to(one, D.at(3, 15))
		E.emit(one, [["income_requested", E.charge("sponsor_income", 5000000, "cota")]])
		K.take(one, 2 * K.MIN, 36)
		while D.turn(one).is_ok:
			if D.now(one)["month"] > 9:
				break
	t.is_true(Codec.encode(again.capture_snapshot().value).value == Codec.encode(s.capture_snapshot().value).value, "mesmo futuro, byte a byte")
	# Do zero, com a mesma semente e os mesmos comandos.
	t.eq(_in_trouble().capture_snapshot().value, _in_trouble().capture_snapshot().value, "replay desde a criação")


## Arquivos gravados pelo código da DEV-014 e da DEV-015.
func test_real_saves_open_converted(t) -> void:
	for name: String in ["V3_DRAFT", "V3_TEAM", "V4_DRAFT", "V4_TEAM"]:
		var old := Legacy.envelope(name)
		var lab := Lab.open(M.production())
		lab.plant(1, "a", 1, old)
		var loaded: Result = lab.store.load_slot("slot:1")
		t.ok(loaded, name)
		var s: RefCounted = Composition.open(loaded.value["validated"]).value
		var got: Dictionary = s.capture_snapshot().value["payload"]
		t.eq([s.capture_snapshot().value["schemaVersion"], got["state"]["endedAt"], got["modules"]["economy"]["sectionVersion"], got["state"]["catalogVersion"]],
				[6, null, 2, "2.6.0"], "%s: versões atuais" % name)
		t.eq(got["modules"]["economy"]["data"], {"obligations": [], "overdueSince": null, "noticeAt": null, "loans": [], "nextMilestoneAt": null}, "%s: seção" % name)
		var was: Dictionary = old["payload"]
		if was["creation"] != null:
			t.is_true(got["creation"].has("endedAt") and got["creation"]["endedAt"] == null, "%s: prova com o campo (M20)" % name)
			t.eq([got["creation"]["catalogVersion"], got["state"]["finance"]], [was["creation"]["catalogVersion"], was["state"]["finance"]], "%s: origem e razão" % name)
			t.eq(D.turn(s).is_ok, true, "%s: joga" % name)
			t.ok(K.take(s, K.MIN), "%s: toma empréstimo" % name)
		t.ok(lab.store.write_snapshot("slot:1", s.capture_snapshot().value), "%s: salva" % name)
		t.ok(lab.store.load_slot("slot:1"), "%s: reabre" % name)
		lab.close()


## Turnos até o fim da carreira; para também se um for recusado ou em 31/12.
func _to_the_end(s: RefCounted) -> void:
	var turn := D.turn(s)
	while turn.is_ok and not turn.value["stoppedBy"] in ["career_ended", "season_end"]:
		turn = D.turn(s)


## Vencida na versão 1: o marco da crise é refeito pelo vencimento dela.
func test_real_save_with_overdue(t) -> void:
	var s: RefCounted = M.restore(Legacy.envelope("V4_OVERDUE"), K.registry()).value
	t.eq([E.open(s, "overdue"), E.section(s)["nextMilestoneAt"], E.section(s)["loans"]], [["folha#0"], D.at(4, 3), []], "3/1 + 90 dias")
	_to_the_end(s)
	t.eq(F.state(s)["endedAt"], D.at(5, 3), "e segue até a insolvência")


## O app da DEV-015 conhece até o v4 e a seção 1; recusa e preserva o arquivo.
func test_older_app_refuses(t) -> void:
	var reg := K.registry()
	var snapshot: Dictionary = K.opened(5).capture_snapshot().value
	var newer: Dictionary = snapshot.duplicate(true)
	newer["schemaVersion"] = 7
	var lab := Lab.open(reg)
	var got: Dictionary = lab.probe(snapshot, newer)
	t.eq([got["state"], got["files_same"]], ["incompatible", true], "snapshot de versão futura")
	lab.close()
	var old_module := EconomyModule.descriptor(E.slice(), ["staff.charge_requested"])
	old_module["sectionVersion"] = 1
	old_module["sectionMigrations"] = {}
	old_module["validateSection"] = func(_d: Dictionary, _v: Dictionary) -> Result: return Result.success(null)
	var older := D.registry([M.descriptor("commercial"), old_module, E.client("staff")])
	var r := M.restore(E.career().capture_snapshot().value, older)
	t.eq([r.is_ok, r.context.get("reason")], [false, "future_section_version"], "seção mais nova que o módulo")


func test_field_smuggled_into_an_old_save(t) -> void:
	for name: String in ["V3_TEAM", "V4_TEAM"]:
		for part: String in ["state", "creation"]:
			var bad := Legacy.envelope(name)
			bad["payload"][part]["endedAt"] = D.at(1, 4)
			t.is_false(M.restore(bad).is_ok, "%s com endedAt em %s" % [name, part])
	var overdue := Legacy.envelope("V4_OVERDUE")
	overdue["payload"]["modules"]["economy"]["data"]["loans"] = [{}]
	t.is_false(M.restore(overdue, K.registry()).is_ok, "empréstimo numa seção versão 1")
	for value: Variant in [null, 7, [null], [{"status": "overdue"}], [{"status": "overdue", "dueAt": 3}]]:
		var broken := Legacy.envelope("V4_OVERDUE")
		broken["payload"]["modules"]["economy"]["data"]["obligations"] = value
		t.is_false(M.restore(broken, K.registry()).is_ok, "obrigações %s" % [value])


## Cada adulteração, pelo próprio motivo (A14).
func test_tampered(t) -> void:
	var reg := K.registry()
	var s := _in_trouble()
	E.emit(s, [["income_requested", E.charge("sponsor_income", 1800000, "cota")]])  # paga a de fevereiro
	C.go_to(s, D.at(3, 5))  # a de março vence
	var good: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(good, reg), "controle")
	t.eq([K.loans(s)[0]["payments"].slice(0, 2).map(func(p: Variant) -> bool: return p != null), E.open(s, "overdue").size()], [[true, false], 1], "uma paga, uma vencida")
	var loan := func(edit: Callable, index: int = 0) -> Callable: return func(p: Dictionary) -> void: edit.call(p["modules"]["economy"]["data"]["loans"][index])
	var section := func(edit: Callable) -> Callable: return func(p: Dictionary) -> void: edit.call(p["modules"]["economy"]["data"])
	var paid: int = K.loans(s)[0]["payments"][0]
	var mine := func(o: Dictionary) -> bool: return o["requester"] == "economy" and o["status"] == "pending"
	var cases := [
		["economy_section_shape", section.call(func(d: Dictionary) -> void: d.erase("loans"))],
		["loan_shape", section.call(func(d: Dictionary) -> void: d["loans"] = {})],
		["loan_shape", loan.call(func(l: Dictionary) -> void: l["schedule"] = [])],
		["loan_shape", loan.call(func(l: Dictionary) -> void: l.erase("status"))],
		["loan_shape", loan.call(func(l: Dictionary) -> void: l["principalCents"] = float(P))],
		["loan_shape", loan.call(func(l: Dictionary) -> void: l["payments"][1] = "x")],
		["loan_shape", loan.call(func(l: Dictionary) -> void: l["payments"].pop_back())],
		["loan_shape", loan.call(func(l: Dictionary) -> void: l["repaidEntry"] = "x")],
		["loan_id_invalid", loan.call(func(l: Dictionary) -> void: l["id"] = "loan:9999")],
		["loan_id_invalid", loan.call(func(l: Dictionary) -> void: l["id"] = "obligation:3")],
		["loan_id_invalid", section.call(func(d: Dictionary) -> void: d["loans"].reverse())],
		["loan_date_invalid", loan.call(func(l: Dictionary) -> void: l["takenAt"] = D.at(3, 6))],
		["loan_date_invalid", loan.call(func(l: Dictionary) -> void: l["takenAt"] = D.at(2, 30))],
		["loan_terms_invalid", loan.call(func(l: Dictionary) -> void: l["principalCents"] = 0)],
		["loan_disbursement_mismatch", loan.call(func(l: Dictionary) -> void: l["principalCents"] = P + 1)],
		["loan_disbursement_mismatch", loan.call(func(l: Dictionary) -> void: l["takenAt"] = D.at(1, 2))],
		["loan_payment_mismatch", loan.call(func(l: Dictionary) -> void: l["payments"][0] = 1)],
		["loan_payment_mismatch", loan.call(func(l: Dictionary) -> void: l["payments"][0] = 9999)],
		["loan_payment_mismatch", loan.call(func(l: Dictionary) -> void: l["payments"][1] = paid)],
		["loan_obligation_mismatch", loan.call(func(l: Dictionary) -> void:
			l["payments"][3] = paid
			l["payments"][0] = null)],
		["loan_obligation_mismatch", loan.call(func(l: Dictionary) -> void: l["payments"][0] = null)],
		["loan_obligation_mismatch", section.call(func(d: Dictionary) -> void: d["obligations"] = d["obligations"].filter(func(o: Dictionary) -> bool: return not mine.call(o)))],
		["loan_obligation_mismatch", section.call(func(d: Dictionary) -> void: d["obligations"].filter(mine)[0]["amountCents"] += 1)],
		["loan_obligation_mismatch", section.call(func(d: Dictionary) -> void: d["obligations"].filter(mine)[0]["requester"] = "staff")],
		["loan_obligation_mismatch", section.call(func(d: Dictionary) -> void: d["obligations"].filter(mine)[0]["stopsTurn"] = true)],
		["loan_obligation_mismatch", section.call(func(d: Dictionary) -> void: d["obligations"].filter(mine)[0]["key"] = "loan:77")],
		["loan_repayment_mismatch", loan.call(func(l: Dictionary) -> void: l["repaidEntry"] = 1, 1)],
		["loan_obligation_mismatch", loan.call(func(l: Dictionary) -> void: l.merge({"repaidEntry": null, "status": "active"}, true), 1)],
		["loan_status_invalid", loan.call(func(l: Dictionary) -> void: l["status"] = "repaid")],
		["loan_status_invalid", loan.call(func(l: Dictionary) -> void: l["status"] = "active", 1)],
		["loan_entry_orphan", section.call(func(d: Dictionary) -> void: d["loans"].remove_at(1))],
		["milestone_invalid", section.call(func(d: Dictionary) -> void: d["nextMilestoneAt"] = null)],
		["milestone_invalid", section.call(func(d: Dictionary) -> void: d["nextMilestoneAt"] = D.at(5, 31))],
		["career_end_unfounded", func(p: Dictionary) -> void: p["state"]["endedAt"] = D.at(3, 5)],
		["ended_at_invalid", func(p: Dictionary) -> void: p["state"]["endedAt"] = D.at(3, 4)],
		["ended_at_invalid", func(p: Dictionary) -> void: p["state"]["endedAt"] = D.at(3, 5, 24)],
		["ended_at_invalid", func(p: Dictionary) -> void: p["state"]["endedAt"] = true],
	]
	for i in cases.size():
		var bad: Dictionary = good.duplicate(true)
		cases[i][1].call(bad["payload"])
		var r := M.restore(bad, reg)
		t.eq([r.is_ok, _deep(r)], [false, cases[i][0]], "caso %d" % i)
	var proof: Dictionary = good.duplicate(true)
	proof["payload"]["creation"]["endedAt"] = D.at(1, 1)
	t.is_false(M.restore(proof, reg).is_ok, "prova encerrada")


## Insolvente na Bronze com marco e fim nulos: a insolvência não some do save.
func test_tampered_after_the_end(t) -> void:
	var reg := K.registry()
	var s := K.opened(100)
	K.owe(s, "folha", 500, D.at(1, 5))
	_to_the_end(s)
	var good: Dictionary = s.capture_snapshot().value
	t.ok(M.restore(good, reg), "encerrada")
	var erased: Dictionary = good.duplicate(true)
	erased["payload"]["state"]["endedAt"] = null
	t.eq(_deep(M.restore(erased, reg)), "milestone_invalid", "fim apagado")
	var again: Dictionary = good.duplicate(true)
	again["payload"]["modules"]["economy"]["data"]["nextMilestoneAt"] = again["payload"]["state"]["endedAt"]
	t.eq(_deep(M.restore(again, reg)), "milestone_invalid", "marco depois do fim")


## Motivo original, sob os invólucros da restauração.
func _deep(r: Result) -> Variant:
	var context: Dictionary = r.context
	while typeof(context.get("cause")) == TYPE_DICTIONARY:
		context = context["cause"].get("context", context["cause"])
	return context.get("reason")
