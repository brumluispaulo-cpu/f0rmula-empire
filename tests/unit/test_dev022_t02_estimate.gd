extends RefCounted
## DEV-022 T02 — estimativa dos atributos (J3, O-01): no máximo 5 pontos do real,
## de 0 a 100, potencial nunca abaixo do valor, sem campo interno. Alvo da M2.

const Estimate := preload("res://core/domain/people/driver_estimate.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _of(value: int, potential: int, value_offset: int, potential_offset: int) -> Array:
	var got := Estimate.of({"values": [value], "potentials": [potential], "valueOffsets": [value_offset], "potentialOffsets": [potential_offset]}, ["a"])
	return [got[0]["value"], got[0]["potential"]]


func test_estimate(t) -> void:
	for case: Array in [[[50, 60, 0, 0], [50, 60]], [[50, 60, 3, -2], [53, 58]], [[50, 50, 5, -5], [55, 55]], [[98, 100, 5, 5], [100, 100]],
			[[3, 4, -5, -5], [0, 0]], [[0, 100, -5, 5], [0, 100]], [[50, 52, 5, -5], [55, 55]]]:
		t.eq(_of.callv(case[0]), case[1], str(case[0]))


## Todas as combinações de desvio, nos valores perto dos limites.
func test_never_more_than_five_points(t) -> void:
	var bad: Array = []
	for value: int in [0, 1, 4, 5, 50, 95, 96, 100]:
		for gain in range(0, mini(15, 100 - value) + 1):
			for a in range(-5, 6):
				for b in range(-5, 6):
					var got := _of(value, value + gain, a, b)
					if absi(got[0] - value) > 5 or absi(got[1] - value - gain) > 5 or got[1] < got[0] or got[0] < 0 or got[1] > 100:
						bad.append([value, gain, a, b, got])
	t.eq(bad, [], "a no máximo 5 pontos, coerente e entre 0 e 100")


func test_no_internal_field(t) -> void:
	var ids: Array = P.people_slice()["drivers"]["attributeIds"]
	t.eq([ids.size(), ids[0], ids[15]], [16, P.payload("catalog:driver_attributes")["items"][0]["id"], P.payload("catalog:driver_attributes")["items"][15]["id"]], "ordem do catálogo (C9)")
	var row: Dictionary = Estimate.of({"values": [50], "potentials": [60], "valueOffsets": [2], "potentialOffsets": [1]}, [ids[0]])[0]
	t.eq(row, {"attributeId": ids[0], "value": 52, "potential": 61}, "só as estimativas")
