extends RefCounted
## DEV-028B T02 — pontos ganhos na temporada (§4.8, A08): a variação da estimativa, e
## não o ganho interno. Alvos da M2 e da M3.

const Estimate := preload("res://core/domain/people/driver_estimate.gd")


func _driver(value: int, offset: int, gained: int) -> Dictionary:
	return {"values": [value], "potentials": [100], "valueOffsets": [offset], "potentialOffsets": [0], "gainsThisSeason": [gained]}


func test_gain(t) -> void:
	for case: Array in [[50, 3, 0, 0], [50, 3, 2, 2], [50, -5, 6, 6], [3, -5, 3, 0], [6, -5, 4, 1], [98, 5, 3, 0], [96, 5, 3, 2], [100, -5, 6, 6], [6, 0, 6, 6]]:
		t.eq(Estimate.gains(_driver(case[0], case[1], case[2])), [case[3]], "valor %d, desvio %d, ganho %d" % case.slice(0, 3))


## Em todo valor, desvio e ganho possível, é a diferença entre as duas estimativas que
## o jogador veria: no começo da temporada e hoje.
func test_equals_the_visible_variation(t) -> void:
	var bad: Array = []
	for value in range(0, 101):
		for offset in range(-5, 6):
			for gained in range(0, mini(6, value) + 1):
				var now: int = Estimate.of(_driver(value, offset, gained), ["a"])[0]["value"]
				var before: int = Estimate.of(_driver(value - gained, offset, 0), ["a"])[0]["value"]
				if Estimate.gains(_driver(value, offset, gained)) != [now - before]:
					bad.append([value, offset, gained])
	t.eq(bad, [], "sempre a variação da estimativa")


## A estimativa em si não mudou: rivais e academia não recebem o campo.
func test_estimate_has_no_gain(t) -> void:
	t.eq(Estimate.of(_driver(50, 2, 3), ["a"]), [{"attributeId": "a", "value": 52, "potential": 100}], "os três campos de antes")
