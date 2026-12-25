extends RefCounted
## DEV-014 T11 — desempenho (§4.8) com o módulo real: razão com 5.000 lançamentos,
## 500 obrigações em aberto, 420 vencendo num turno de 72 h com 9 passos. Meta de
## 1.000 ms headless. O turno de 47 passos só é registrado.
##
## O trabalho é sempre o mesmo, mas a máquina às vezes fica mais lenta por alguns
## segundos. Como isso só soma tempo, vale a menor de até SAMPLES medições:
## reprova se nenhuma couber na meta (PEND-DEV013-02-RELATORIO).

const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const LEDGER := 5000
const OBLIGATIONS := 500
const DUE := 420
const STEPS := 9
const MANY_STEPS := 47
const TARGET_MS := 1000.0
const SAMPLES := 5


func test_turn_target(t) -> void:
	var best := INF
	for n in SAMPLES:
		best = minf(best, _measure(t, STEPS, n + 1))
		if best <= TARGET_MS:
			break  # as seguintes não mudariam o resultado
	t.is_true(best <= TARGET_MS, "menor de até %d medições: turno %.0f ms (meta %.0f)" % [SAMPLES, best, TARGET_MS])


func test_many_steps_recorded(t) -> void:
	_measure(t, MANY_STEPS, 1)


## O mesmo turno numa carreira nova, preparada fora do tempo medido.
func _measure(t, steps: int, sample: int) -> float:
	var s := _loaded(steps)
	t.eq([F.state(s)["finance"]["ledger"].size() >= LEDGER, E.section(s)["obligations"].size()], [true, OBLIGATIONS], "cenário")
	var begin := Time.get_ticks_usec()
	var turn := D.turn(s)
	var spent := (Time.get_ticks_usec() - begin) / 1000.0
	t.eq([turn.value["steps"].size(), turn.value["stoppedBy"], E.section(s)["obligations"].size()], [steps, "limit", OBLIGATIONS - DUE], "%d passos" % steps)
	print("[dev014] razão %d, %d obrigações, %d vencendo, %d passos, medição %d: turno %.0f ms" % [LEDGER, OBLIGATIONS, DUE, steps, sample, spent])
	return spent


## O razão cresce pagando 5.000 parcelas de um centavo no dia 2; o turno medido
## parte do dia 5.
func _loaded(steps: int) -> RefCounted:
	var requester := E.client("staff")
	requester["subscribes"] = {}  # sem o diário da fixture, que copiaria 5.000 IDs a cada passo
	var s := E.career([requester])
	var past: Array = []
	for i in LEDGER:
		past.append(E.due(1, D.at(1, 2)))
	E.emit(s, [["obligation_requested", E.commitment("historico", past)]])
	D.move_to(s, D.at(1, 2))
	D.move_to(s, D.at(1, 5))
	var ahead: Array = []
	for i in OBLIGATIONS:
		ahead.append(E.due(1, D.at(1, 6 + (i % steps) / 24, (i % steps) % 24) if i < DUE else D.at(6, 1)))
	E.emit(s, [["obligation_requested", E.commitment("folha", ahead, {"kind": "salary_capped"})]])
	return s
