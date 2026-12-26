extends RefCounted
## DEV-023+024 T02 — o ganho mensal pela conta exata (§4.4, A05). Alvos das M1,
## M2, M3, M12 e M14.

const Evolution := preload("res://core/domain/drivers/evolution.gd")
const Limits := preload("res://core/domain/career/snapshot_limits.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const FULL := 10000
const LEARNING := 15


func _rules() -> Dictionary:
	return P.people_slice()["drivers"]["development"]


## Todos os atributos com `value` e `potential`; o aprendizado, com o seu.
func _youth(value: int, potential: int, learning: int) -> Dictionary:
	var values: Array = []
	var potentials: Array = []
	for i in 16:
		values.append(learning if i == LEARNING else value)
		potentials.append(maxi(learning, potential) if i == LEARNING else potential)
	return {"values": values, "potentials": potentials}.merged(PeopleSection.no_evolution(16))


func test_monthly_gain(t) -> void:
	t.eq([_rules()["learningIndex"], Evolution.UNIT], [LEARNING, 12000000000], "aprendizado é o 16º; 1 ponto = 1,2 × 10^10")
	# [aprendizado, distância, idade em 1/1, prioritário, demais], pela conta da §4.4.
	for case: Array in [[100, 50, 16, 6000000000, 3000000000], [0, 50, 16, 3600000000, 1800000000], [40, 50, 20, 4560000000, 2280000000],
			[100, 10, 21, 4000000000, 2000000000], [100, 5, 16, 3000000000, 1500000000], [100, 2, 16, 1200000000, 600000000], [100, 1, 16, 1200000000, 600000000]]:
		var got := Evolution.train(_youth(30, 30 + case[1], case[0]), [0, 3], FULL, case[2], _rules())
		t.eq([got["progress"][0], got["progress"][3], got["progress"][1]], [case[3], case[3], case[4]], str(case))
		t.eq([got["values"].slice(0, 15), got["gainsThisSeason"].max()], [_youth(30, 80, 0)["values"].slice(0, 15), 0], "nenhum ponto completo")


## O exemplo do A05: em doze meses, exatamente o limite, nas cinco faixas (M12).
func test_exact_annual_limit(t) -> void:
	for case: Array in [[16, 6], [21, 4], [26, 3], [31, 2], [36, 1]]:
		var youth := _youth(20, 90, 100)
		for month in 11:
			youth = Evolution.train(youth, [0], FULL, case[0], _rules())
		t.is_true(youth["values"][0] < 20 + case[1], "%d anos: ainda não em 11 meses" % case[0])
		youth = Evolution.train(youth, [0], FULL, case[0], _rules())
		t.eq([youth["values"][0], youth["gainsThisSeason"][0], youth["progress"][0]], [20 + case[1], case[1], 0], "%d anos: exatamente o limite" % case[0])
		t.eq(youth["gainsThisSeason"][1] * Evolution.UNIT + youth["progress"][1], case[1] * Evolution.UNIT / 2, "os demais, metade")
		var after := Evolution.train(youth, [0], 2 * FULL, case[0], _rules())
		t.eq([after["values"][0], after["gainsThisSeason"][0], after["progress"][0]], [20 + case[1], case[1], 0], "e nada acima do limite (M2)")


## O potencial trava já contando o progresso (M3).
func test_potential(t) -> void:
	var youth := _youth(50, 51, 100)
	for month in 30:
		youth = Evolution.train(youth, [0], FULL, 16, _rules())
		t.is_true(youth["values"][0] * Evolution.UNIT + youth["progress"][0] <= 51 * Evolution.UNIT, "nunca acima")
	t.eq([youth["values"][0], youth["progress"][0], youth["gainsThisSeason"][0]], [51, 0, 1], "para no potencial")
	var full := _youth(60, 60, 100)
	t.eq(Evolution.train(full, [0], FULL, 16, _rules()), full, "no potencial, nada muda")
	var lost := youth.duplicate(true)
	lost["values"][0] = 40
	t.eq(Evolution.apply_gain(lost, 0, Evolution.UNIT, 16, _rules())["values"][0], 41, "o perdido volta (LAC-12)")


func test_several_points_and_no_negative(t) -> void:
	var up := Evolution.apply_gain(_youth(30, 80, 0), 2, 3 * Evolution.UNIT + 7, 16, _rules())
	t.eq([up["values"][2], up["gainsThisSeason"][2], up["progress"][2]], [33, 3, 7], "sobe ao atingir e guarda o resto")
	t.eq(Evolution.apply_gain(up, 2, Evolution.UNIT - 7, 16, _rules())["progress"][2], 0, "completa o ponto exato")
	t.eq(Evolution.apply_gain(up, 2, -5, 16, _rules()), up, "ganho negativo não existe")


## M1 do criador: a fração do mês de entrada soma à evolução seguinte.
func test_entry_fraction(t) -> void:
	var got := Evolution.train(_youth(30, 80, 100), [0], FULL + 5161, 16, _rules())
	t.eq(got["progress"][0], 6000000000 * 15161 / 10000, "1 mês e 51,61%")
	t.eq(Evolution.train(_youth(30, 80, 33), [], 3333, 16, _rules())["progress"][0], 6 * 4000 * 9150 * 10000 * 3333 / 10000000, "para baixo")


## R1: em qualquer mês, com qualquer aprendizado e distância, o mês cheio divide
## exato, e o progresso cabe no teto por inteiro do save (M14).
func test_exact_and_within_the_save(t) -> void:
	var inexact := 0
	var highest := 0
	for limit: int in [6, 4, 3, 2, 1]:
		for learning in 101:
			for distance in range(1, 60):
				var near := clampi(distance * _rules()["nearStep"], _rules()["nearFloor"], FULL)
				for weight: int in [_rules()["priorityWeight"], _rules()["otherWeight"]]:
					var product: int = limit * weight * (_rules()["learningBase"] + _rules()["learningSlope"] * learning) * near * FULL
					inexact += 1 if product % 10000000 != 0 else 0
					highest = maxi(highest, product)
	t.eq(inexact, 0, "sem resto no mês cheio")
	t.eq(2 * highest, 120000000000000000, "o maior produto cabe em 64 bits")
	t.is_true(Evolution.UNIT * 100 < Limits.MAX_INT, "progresso longe do teto")


## A conta usa os valores do início: subir o aprendizado no mês não muda os demais.
func test_values_of_the_beginning(t) -> void:
	var youth := _youth(30, 80, 60)
	youth["progress"][LEARNING] = Evolution.UNIT - 1
	var got := Evolution.train(youth, [LEARNING, 14], FULL, 16, _rules())
	t.eq([got["values"][LEARNING], got["progress"][14]], [61, 6 * 8000 * 10500 * 10000 / 1000], "aprendizado 60, não 61")
	t.eq(youth, _with_progress(_youth(30, 80, 60)), "o registro recebido não muda")


func _with_progress(youth: Dictionary) -> Dictionary:
	youth["progress"][LEARNING] = Evolution.UNIT - 1
	return youth
