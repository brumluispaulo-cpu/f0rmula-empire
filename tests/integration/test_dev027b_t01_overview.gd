extends RefCounted
## DEV-027B T01 — `facilities:overview`: as 14 linhas contra `quote`, `works`, `capacity`,
## `can_charge` e o efeito dos comandos. M27 e M35.

const Result := preload("res://core/contracts/result.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const TeamCapacity := preload("res://core/domain/facilities/facility_capacity.gd")
const Queries := preload("res://modules/facilities/facilities_queries.gd")

const NOTHING := {"staff": 0, "engineers": 0, "fundedYouths": 0}
const GARAGE := "facility:garage"
const WAREHOUSE := "facility:warehouse"


static func _rows(s: RefCounted) -> Array:
	return L.ask(s, "overview").value


static func _row(s: RefCounted, facility_id: String) -> Dictionary:
	return _rows(s).filter(func(r: Dictionary) -> bool: return r["facilityId"] == facility_id)[0]


## Cada campo contra as consultas que já existiam.
func _compare(t, s: RefCounted, label: String) -> void:
	var before := M.fingerprint(s)
	var rows := _rows(s)
	t.eq(M.fingerprint(s), before, "%s: não muda o estado" % label)
	t.eq(rows.map(func(r: Dictionary) -> String: return r["facilityId"]), L.slice()["types"].keys(), "%s: os tipos, na ordem do catálogo" % label)
	var works := {}
	for w: Dictionary in L.ask(s, "works").value:
		works[w["facilityId"]] = w
	var owned := {}
	for f: Dictionary in L.ask(s, "list").value:
		owned[f["facilityId"]] = f
	var places := {}
	for c: Dictionary in L.ask(s, "capacity").value:
		places[c["facilityId"]] = {"staff": c["staff"], "engineers": c["engineers"], "fundedYouths": c["fundedYouths"]}
	for r: Dictionary in rows:
		var id: String = r["facilityId"]
		var what := "%s, %s" % [label, id]
		var mine: Dictionary = owned.get(id, {})
		t.eq([r["instanceId"], r["level"], r["maxLevel"], r["monthlyMaintenanceCents"], r["capacity"]],
				[mine.get("instanceId"), mine.get("level", 0), L.slice()["types"][id]["maxLevel"], mine.get("monthlyMaintenanceCents", 0), places.get(id, NOTHING)], what)
		var quote: Dictionary = L.ask(s, "quote", {"facilityId": id} if mine.is_empty() else {"instanceId": mine["instanceId"]}).value
		t.eq(r["nextReason"], quote["workReason"], "%s: motivo da obra" % what)
		t.eq(r["next"] == null, quote["work"] == null, "%s: há próxima obra" % what)
		var missing := 0
		if r["next"] != null:
			t.eq(r["next"], quote["work"].merged({"capacity": TeamCapacity.of(L.slice(), id, quote["work"]["targetLevel"])}), "%s: próxima obra" % what)
			var charge: Dictionary = s.query(F.qry("economy:can_charge", {"kind": "facility_purchase", "amountCents": r["next"]["costCents"]})).value
			if charge["reason"] == "insufficient_free_cash":
				missing = r["next"]["costCents"] - charge["freeCashCents"]
		t.eq(r["missingCents"], missing, "%s: quanto falta" % what)
		t.eq([r["sale"]["valueCents"] if r["sale"] != null else null, r["saleReason"]], [quote["saleCents"], quote["saleReason"]], "%s: venda" % what)
		if r["sale"] != null:
			t.eq([r["sale"]["levelAfter"], r["sale"]["capacity"]], [r["level"] - 1, TeamCapacity.of(L.slice(), id, r["level"] - 1)], "%s: o que fica" % what)
		var work: Variant = null
		if works.has(id):
			work = {}
			for key: String in ["id", "kind", "targetLevel", "costCents", "completesAt", "cancelRefundCents"]:
				work[key] = works[id][key]
		t.eq(r["work"], work, "%s: obra em andamento" % what)


func test_rows_match_the_other_queries(t) -> void:
	var s := P.career([L.AERO])
	_compare(t, s, "abertura")
	t.eq(_rows(s).size(), 14, "14 tipos")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "aporte")]])
	L.upgrade(s, GARAGE)
	L.build(s, L.TRAINING)
	_compare(t, s, "com duas obras")
	t.eq([_row(s, GARAGE)["nextReason"], _row(s, GARAGE)["saleReason"], _row(s, GARAGE)["next"]], ["work_in_progress", "activity_in_progress", null], "obra em andamento")
	while _row(s, WAREHOUSE)["next"] != null:
		L.upgrade(s, WAREHOUSE)
		C.go_to(s, _row(s, WAREHOUSE)["work"]["completesAt"])
	_compare(t, s, "almoxarifado no máximo")
	t.eq([_row(s, WAREHOUSE)["level"], _row(s, WAREHOUSE)["maxLevel"], _row(s, WAREHOUSE)["nextReason"]], [5, 5, "max_level"], "nível 5")
	P.leave_cash(s, 0)
	_compare(t, s, "sem caixa")


func test_effect_of_the_commands(t) -> void:
	var s := P.career([L.AERO])
	E.emit(s, [["income_requested", E.charge("sponsor_income", 100000000000, "aporte")]])
	for id: String in [L.TRAINING, L.AERO, GARAGE]:
		var row := _row(s, id)
		var cash: int = E.balance(s)["cashCents"]
		t.ok(L.build(s, id) if row["level"] == 0 else L.upgrade(s, id), "%s: obra" % id)
		var ordered: Dictionary = _row(s, id)["work"]
		t.eq([cash - E.balance(s)["cashCents"], ordered["targetLevel"], ordered["completesAt"], ordered["costCents"]],
				[row["next"]["costCents"], row["next"]["targetLevel"], row["next"]["completesAt"], row["next"]["costCents"]], "%s: o que foi mostrado" % id)
		C.go_to(s, ordered["completesAt"])
		var done := _row(s, id)
		t.eq([done["level"], done["monthlyMaintenanceCents"], done["capacity"], done["work"]],
				[row["next"]["targetLevel"], row["next"]["monthlyMaintenanceCents"], row["next"]["capacity"], null], "%s: concluída" % id)
		cash = E.balance(s)["cashCents"]
		t.ok(L.sell(s, id), "%s: venda" % id)
		var sold := _row(s, id)
		t.eq([E.balance(s)["cashCents"] - cash, sold["level"], sold["monthlyMaintenanceCents"], sold["capacity"]],
				[done["sale"]["valueCents"], done["sale"]["levelAfter"], done["sale"]["monthlyMaintenanceCents"], done["sale"]["capacity"]], "%s: vendida" % id)
	t.eq([_row(s, L.TRAINING)["level"], _row(s, L.TRAINING)["sale"], _row(s, GARAGE)["saleReason"]], [0, null, "below_category_minimum"], "nível 0 e mínimo da categoria")
	L.upgrade(s, GARAGE)
	var refund: int = _row(s, GARAGE)["work"]["cancelRefundCents"]
	var before: int = E.balance(s)["cashCents"]
	L.cancel(s, _row(s, GARAGE)["work"]["id"])
	t.eq(E.balance(s)["cashCents"] - before, refund, "cancelamento")


## Um centavo a menos e o caixa exato, com caixa total bem maior que o livre (M35).
func test_missing_cents(t) -> void:
	var s := L.career()
	var cost: int = _row(s, GARAGE)["next"]["costCents"]
	P.leave_cash(s, cost - 1)
	t.is_true(E.balance(s)["cashCents"] > cost, "o caixa total cobriria")
	t.eq([_row(s, GARAGE)["nextReason"], _row(s, GARAGE)["missingCents"]], ["insufficient_free_cash", 1], "falta um centavo")
	E.emit(s, [["income_requested", E.charge("sponsor_income", 1, "um")]])
	t.eq([_row(s, GARAGE)["nextReason"], _row(s, GARAGE)["missingCents"]], [null, 0], "caixa exato")


## Só a falta de caixa diz quanto falta.
func test_other_reasons_have_no_missing(t) -> void:
	var s := L.career()
	K.owe(s, "folha", 100000000000, D.at(1, 2))
	C.go_to(s, D.at(4, 3))
	t.eq([_row(s, GARAGE)["nextReason"], _row(s, GARAGE)["missingCents"], _row(s, GARAGE)["next"] != null], ["financial_crisis", 0, true], "crise")
	_compare(t, s, "crise")
	# Compra de instalação fica fora do teto no catálogo; com ela dentro, o motivo é o teto.
	var asked := {"career": {"team": {}, "categoryId": "category:f3000"}.merged(D.at(1, 1)), "ask": func(_type: String, _params: Dictionary) -> Result:
		return Result.success({"allowed": false, "reason": "cap_margin_exceeded", "freeCashCents": 5, "freeMarginCents": 0, "deferredUntil": null})}
	var rows: Array = Queries.overview(asked, L.team({GARAGE: 1}), L.slice()).value
	t.eq(rows.map(func(r: Dictionary) -> Array: return [r["nextReason"], r["missingCents"]]).filter(func(p: Array) -> bool: return p != ["cap_margin_exceeded", 0]), [], "teto")


func test_refusals(t) -> void:
	var draft := M.session(L.registry())
	t.eq(L.why(L.ask(draft, "overview")), L.why(L.ask(draft, "list")), "antes da equipe")
	t.eq(L.why(L.ask(L.career(), "overview", {"x": 1})), [Result.INVALID_ARGUMENT, "unexpected_params"], "parâmetro a mais")
