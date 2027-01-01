extends RefCounted
## FIXTURE DE TESTE (SEC-020-A) — carreira de produção em 20/2, 5h, com
## patrocínios, empréstimos e obras em andamento, e a abertura de um save
## adulterado pelo caminho dos slots: arquivo com o hash refeito e
## CareerComposition.restore. Montada uma vez por execução; cada caso usa cópia.

const Result := preload("res://core/contracts/result.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")

const INT64_MAX := 9223372036854775807

static var _early: Dictionary = {}
static var _busy: Dictionary = {}
static var _works_due: Dictionary = {}


static func _created() -> RefCounted:
	var s: RefCounted = Composition.create_new("career:sec020", 20261225).value
	F.set_draft(s, F.ready_patch(F.options(s), 1, [L.AERO]))
	F.confirm(s)
	return s


## 1/1, 0h, antes do primeiro passo.
static func early() -> Dictionary:
	if _early.is_empty():
		_early = _created().capture_snapshot().value
	return _early.duplicate(true)


## 20/2, 5h: dois empréstimos (um quitado), dois contratos e duas obras.
static func busy() -> Dictionary:
	if _busy.is_empty():
		var s := _created()
		D.move_to(s, D.at(1, 1, 5))
		for slot in ["sponsor_slot:main", "sponsor_slot:front_wing"]:
			C.accept(s, C.offer(s, slot)["id"])
		for loan in [[5000000, 12], [2000000, 24]]:
			s.execute(F.cmd("economy:take_loan", {"amountCents": loan[0], "termMonths": loan[1]}))
		C.go_to(s, D.at(2, 10, 5))
		L.upgrade(s, L.AERO)
		L.build(s, "facility:research_body")
		C.go_to(s, D.at(2, 20, 5))
		s.execute(F.cmd("economy:repay_loan", {"loanId": section(s.capture_snapshot().value, "economy")["loans"][1]["id"]}))
		_busy = s.capture_snapshot().value
	return _busy.duplicate(true)


## A mesma, jogada até 24/2, 23h, com o relógio posto em 25/2, 0h: as obras de 10/2
## concluem agora, e nenhuma rival ficou para trás (DEV-025B).
static func works_due() -> Dictionary:
	if _works_due.is_empty():
		var s: RefCounted = open(busy()).value
		C.go_to(s, D.at(2, 24, 23))
		_works_due = s.capture_snapshot().value
		state(_works_due)["day"] = 25
		section(_works_due, "calendar").merge({"hour": 0, "phase": ""}, true)
	return _works_due.duplicate(true)


## As rotinas do mês contam de `next`, e nenhuma rival tem obra: o save pode trocar de
## mês sem que as decisões delas fiquem para trás (DEV-025B).
static func skip_reviews(e: Dictionary, next: Dictionary) -> void:
	section(e, "market")["nextReplenishAt"] = next
	section(e, "rivals")["nextReviewAt"] = next
	for team: Dictionary in section(e, "rivals")["teams"]:
		for work: Dictionary in team["facilityState"]["works"]:
			for line: Dictionary in team["ledger"]["season"]:
				if line["kind"] == "facility_purchase" and line["month"] == work["orderedAt"]["month"]:
					line["amountCents"] += work["costCents"]
			team["cashCents"] += work["costCents"]
		team["facilityState"]["works"] = []
		team["ledger"]["season"] = team["ledger"]["season"].filter(func(line: Dictionary) -> bool: return line["amountCents"] != 0)


static func open(envelope: Dictionary) -> Result:
	var bytes := FormatV1.encode(1, 1, 1, envelope)
	return bytes if not bytes.is_ok else Composition.restore(Format.decode(bytes.value, 1)["envelope"])


## [código, motivo] da abertura; ["ok", null] se abriu.
static func answer(envelope: Dictionary) -> Array:
	var r := open(envelope)
	return ["ok", null] if r.is_ok else [r.code, r.context["reason"]]


static func state(e: Dictionary) -> Dictionary:
	return e["payload"]["state"]


static func section(e: Dictionary, id: String) -> Dictionary:
	return e["payload"]["modules"][id]["data"]


static func new_id(e: Dictionary, id_namespace: String) -> String:
	state(e)["nextEntitySequence"] += 1
	return "%s:%d" % [id_namespace, state(e)["nextEntitySequence"] - 1]


static func post(e: Dictionary, kind: String, reference: String, amount: int) -> void:
	var finance: Dictionary = state(e)["finance"]
	finance["ledger"].append({"entry": finance["ledger"].size() + 1, "kind": kind, "referenceId": reference, "amountCents": amount,
			"season": state(e)["season"], "month": state(e)["month"], "day": state(e)["day"]})
	finance["cashCents"] += amount


## Obrigação de manutenção pendente, igual à primeira do save, com as trocas dadas.
static func owe(e: Dictionary, changes: Dictionary) -> void:
	var obligations: Array = section(e, "economy")["obligations"]
	obligations.append(obligations[0].merged({"id": new_id(e, "obligation"), "installment": 0}, true).merged(changes, true))


## Turnos de 72 h até recusar; "" se todos andaram.
static func play(s: RefCounted, turns: int) -> String:
	for i in turns:
		var r := D.turn(s)
		if not r.is_ok:
			return str(r.context.get("reason", r.code))
	return ""
