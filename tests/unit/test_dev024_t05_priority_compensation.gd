extends RefCounted
## DEV-023+024 T05 — prioridade de sete dias e compensação de 150%, com equipes
## sintéticas (§4.7, A08). A conta do pago está aqui; a ligação dela, no T06.

const Priority := preload("res://core/domain/academy/priority.gd")
const Fees := preload("res://core/domain/academy/academy_fees.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _who(answer: Dictionary, instant: Dictionary) -> Array:
	var offer := {"sentAt": D.at(3, 10, 5)}
	if not answer.is_empty():
		offer["answer"] = answer
	var got := Priority.resolve("team:1", "team:2", offer, instant)
	return [got["status"], got["teamId"]]


func test_seven_days(t) -> void:
	t.eq(Priority.resolve("team:1", "team:2", {"sentAt": D.at(3, 10, 5)}, D.at(3, 10, 5))["deadline"], D.at(3, 17, 5), "sete dias do instante da proposta")
	t.eq(_who({}, D.at(3, 10, 5)), ["waiting", ""], "sem resposta, espera")
	t.eq(_who({}, D.at(3, 17, 5)), ["waiting", ""], "o último instante ainda é do prazo")
	t.eq(_who({}, D.at(3, 17, 6)), ["rival", "team:2"], "prazo vencido libera o rival")
	t.eq(_who({"kind": "offer", "at": D.at(3, 12)}, D.at(3, 12)), ["funder", "team:1"], "a financiadora propõe")
	t.eq(_who({"kind": "offer", "at": D.at(3, 17, 5)}, D.at(3, 20)), ["funder", "team:1"], "no último instante, vale")
	t.eq(_who({"kind": "offer", "at": D.at(3, 17, 6)}, D.at(3, 20)), ["rival", "team:2"], "uma hora depois, não")
	t.eq(_who({"kind": "refusal", "at": D.at(3, 11)}, D.at(3, 11)), ["rival", "team:2"], "recusa libera na hora")
	t.eq(Priority.resolve("a", "b", {"sentAt": D.at(12, 28)}, D.at(12, 31))["deadline"], {"season": 2, "month": 1, "day": 4, "hour": 0}, "atravessa a temporada")


func test_compensation(t) -> void:
	for case: Array in [[0, 0], [1500000, 2250000], [1, 2], [774193, 1161290]]:
		t.eq(Fees.compensation(case[0], P.academy_slice()).value, case[1], "150%% de %d" % case[0])


## pago = entrada + vencidas − as ainda em aberto (B4).
func test_paid(t) -> void:
	var slice := P.academy_slice()
	var funding := {"id": "academy_funding:1", "since": {"season": 1, "month": 3, "day": 17}}
	var paid := func(today: Dictionary, months: Array) -> int:
		var open := {}
		for m: int in months:
			open[m] = true
		return Fees.paid_cents(funding, today, {"academy_funding:1": open}, slice).value
	var entry := 725806  # 15 de 31 dias de US$ 15 mil
	t.eq(paid.call(D.at(3, 17), range(4, 13)), entry, "só a entrada")
	t.eq(paid.call(D.at(4, 1), range(4, 13)), entry, "a de hoje, antes da folha")
	t.eq(paid.call(D.at(4, 1), range(5, 13)), entry + 1500000, "depois dela")
	t.eq(paid.call(D.at(6, 9), [5] + range(7, 13)), entry + 3000000, "a vencida de maio não conta (M5)")
	t.eq(paid.call(D.at(6, 9), range(7, 13)), entry + 4500000, "paga depois, volta a contar")
	t.eq([1, 15, 31].map(func(d: int) -> int: return Fees.entry_bp({"season": 1, "month": 1, "day": d})), [10000, 5483, 322], "fração paga, para baixo")
