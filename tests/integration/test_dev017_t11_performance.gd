extends RefCounted
## DEV-017 T11 — desempenho (§4.9) com os módulos reais: o cenário da DEV-014
## (razão com 5.000 lançamentos, 500 obrigações, 420 vencendo em 9 passos) mais
## 20 empréstimos de 36 meses contratados em janeiro, o máximo de ativos
## (PEND-016-03), e uma vencida antiga. Meta de 1.000 ms headless.
##
## O trabalho é sempre o mesmo, mas a máquina às vezes fica mais lenta por alguns
## segundos. Como isso só soma tempo, vale a menor de até SAMPLES medições:
## reprova se nenhuma couber na meta (PEND-DEV013-02-RELATORIO).

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")

const LEDGER := 5000
const OBLIGATIONS := 500
const DUE := 420
const STEPS := 9
const LOANS := 20
const TARGET_MS := 1000.0
const SAMPLES := 5


func test_turn_target(t) -> void:
	var best := INF
	for n in SAMPLES:
		best = minf(best, _measure(t, n + 1))
		if best <= TARGET_MS:
			break  # as seguintes não mudariam o resultado
	t.is_true(best <= TARGET_MS, "menor de até %d medições: turno %.0f ms (meta %.0f)" % [SAMPLES, best, TARGET_MS])


## O mesmo turno numa carreira nova, preparada fora do tempo medido.
func _measure(t, sample: int) -> float:
	var s := _loaded()
	var count: int = E.section(s)["loans"].size()
	t.eq([F.state(s)["finance"]["ledger"].size() >= LEDGER, count, K.ask(s, "delinquency").value["stage"]], [true, LOANS, "alert"], "cenário")
	t.eq(K.why(K.take(s, K.MIN, 36))[1], "loan_limit_reached", "é o máximo")
	var owed: int = E.section(s)["obligations"].size()
	var begin := Time.get_ticks_usec()
	var turn := D.turn(s)
	var spent := (Time.get_ticks_usec() - begin) / 1000.0
	t.eq([turn.value["steps"].size(), turn.value["stoppedBy"], E.section(s)["obligations"].size()], [STEPS, "limit", owed - DUE], "turno medido")
	print("[dev017] razão %d, %d obrigações, %d empréstimos, %d vencendo, %d passos, medição %d: turno %.0f ms"
			% [LEDGER, owed, count, DUE, STEPS, sample, spent])
	return spent


func _loaded() -> RefCounted:
	var requester := E.client("staff")
	requester["subscribes"] = {}
	var s := K.M.created(C.registry(40, [requester], K.CommercialModule.REPUTATION_SOURCES))
	C.go_to(s, D.at(1, 1, 1))
	var past: Array = []
	for i in LEDGER:
		past.append(E.due(1, D.at(1, 2)))
	E.emit(s, [["obligation_requested", E.commitment("historico", past)]])
	K.owe(s, "antiga", 1000000000000, D.at(1, 3))
	C.go_to(s, D.at(1, 3))
	for _loan in LOANS:
		K.take(s, K.MIN, 36)
	C.go_to(s, D.at(1, 5))
	var ahead: Array = []
	for i in OBLIGATIONS:
		ahead.append(E.due(1, D.at(1, 6 + (i % STEPS) / 24, (i % STEPS) % 24) if i < DUE else D.at(6, 1)))
	E.emit(s, [["obligation_requested", E.commitment("folha", ahead, {"kind": "salary_capped"})]])
	return s
