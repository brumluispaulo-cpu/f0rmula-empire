extends RefCounted
## DEV-023+024 T03 — faixa salarial do jovem pela média interna (§4.5, A06).

const DriverBand := preload("res://core/domain/people/driver_band.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


## 16 valores com a soma dada.
func _summing(sum: int) -> Array:
	var out: Array = []
	for i in 16:
		out.append(sum / 16 + (1 if i < sum % 16 else 0))
	return out


func test_nearest_centre(t) -> void:
	var centres: Array = P.people_slice()["drivers"]["centres"]
	t.eq(centres.map(func(c: Dictionary) -> int: return c["twice"]), [80, 100, 120, 140, 160], "centros 40, 50, 60, 70 e 80")
	var bands: Array = centres.map(func(c: Dictionary) -> String: return c["bandId"])
	t.eq(bands, ["driver_salary_band:rookie", "driver_salary_band:prospect", "driver_salary_band:experienced", "driver_salary_band:elite", "driver_salary_band:exceptional"],
			"da menor para a maior")
	# A média 45 empata: vale a menor. Um ponto a mais na soma já muda.
	for case: Array in [[0, 0], [16 * 40, 0], [16 * 45, 0], [16 * 45 + 1, 1], [16 * 50, 1], [16 * 55, 1], [16 * 55 + 1, 2], [16 * 65, 2], [16 * 65 + 1, 3],
			[16 * 75, 3], [16 * 75 + 1, 4], [1600, 4]]:
		t.eq(DriverBand.of(_summing(case[0]), centres), bands[case[1]], "soma %d" % case[0])
