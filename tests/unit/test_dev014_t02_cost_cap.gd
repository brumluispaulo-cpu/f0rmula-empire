extends RefCounted
## DEV-014 T02 — teto: gasto, reserva, margem, troca de temporada e overflow.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")

const BRONZE := "category:f3000"
const CAP := 2500000000


func _entry(kind: String, amount: int, season: int = 1) -> Dictionary:
	return {"kind": kind, "amountCents": amount, "season": season}


func _owed(kind: String, amount: int, season: int, status: String = "pending") -> Dictionary:
	return {"kind": kind, "amountCents": amount, "status": status, "dueAt": {"season": season, "month": 5, "day": 1, "hour": 0}}


func _summary(ledger: Array, owed: Array, season: int = 1, current: int = 1, category: String = BRONZE) -> Dictionary:
	return CostCap.summary(E.slice(), category, ledger, owed, season, current).value


func test_spent_reserved_and_margin(t) -> void:
	var ledger := [_entry("investor_capital", 9000), _entry("facility_purchase", -500), _entry("development", -30),
			_entry("salary_capped", -4), _entry("salary_driver", -700), _entry("salary_other", -800), _entry("marketing", -900),
			_entry("facility_maintenance", -100)]
	var owed := [_owed("salary_capped", 50, 1), _owed("salary_driver", 60, 1), _owed("development", 7, 1)]
	t.eq(_summary(ledger, owed), {"season": 1, "capCents": CAP, "spentCents": 34, "reservedCents": 57, "marginCents": CAP - 91},
			"só o que está dentro do teto")
	t.eq(_summary(ledger, [], 1, 1, "category:f1000")["capCents"], 20000000000, "teto da categoria atual")
	# Pagar move da reserva para o gasto: a margem não muda (031A.02).
	t.eq(_summary(ledger + [_entry("salary_capped", -50)], owed.slice(1))["marginCents"], CAP - 91, "sem dupla contagem")
	t.eq(_summary([_entry("development", -CAP - 5)], [])["marginCents"], -5, "excesso visível")


func test_seasons_do_not_mix(t) -> void:
	var ledger := [_entry("development", -100, 1), _entry("development", -9, 2)]
	var owed := [_owed("development", 20, 1), _owed("development", 3, 2)]
	t.eq([_summary(ledger, owed)["marginCents"], _summary(ledger, owed, 2)["marginCents"]], [CAP - 120, CAP - 12], "cada ano com o seu")
	t.eq(_summary(ledger, owed, 2, 2)["marginCents"], CAP - 12, "sobra da temporada 1 não passa")
	# Vencida: reserva na temporada corrente até ser paga (A7).
	var late := [_owed("salary_capped", 40, 1, "overdue")]
	t.eq([_summary([], late, 1, 1)["reservedCents"], _summary([], late, 2, 1)["reservedCents"]], [40, 0], "antes da virada")
	t.eq([_summary([], late, 1, 2)["reservedCents"], _summary([], late, 2, 2)["reservedCents"]], [0, 40], "depois da virada")


func test_overflow(t) -> void:
	for case in [[[_entry("development", -Int64.MAX), _entry("development", -1)], []],
			[[], [_owed("development", Int64.MAX, 1), _owed("development", 1, 1)]],
			[[_entry("development", -Int64.MAX)], [_owed("development", Int64.MAX, 1)]]]:
		t.fails(CostCap.summary(E.slice(), BRONZE, case[0], case[1], 1, 1), Result.OVERFLOW, "soma verificada")
