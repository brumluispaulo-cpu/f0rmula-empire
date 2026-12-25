extends RefCounted
## DEV-018 T04 — vagas por instalação e nível (GDD §3, F6): sede, fábrica, garagem
## sem os mecânicos do pit, centro de treinamento e centros de pesquisa (M10).

const Capacity := preload("res://core/domain/facilities/facility_capacity.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")

const NONE := {"staff": 0, "engineers": 0, "fundedYouths": 0}


func test_every_level(t) -> void:
	var slice := L.slice()
	for level in range(0, 11):
		for case: Array in [["facility:headquarters", 4 * level], ["facility:factory", 3 * level], ["facility:garage", 6 * level]]:
			t.eq(Capacity.of(slice, case[0], level), NONE.merged({"staff": case[1]}, true), "%s no nível %d" % [case[0], level])
		t.eq(Capacity.of(slice, L.TRAINING, level), NONE.merged({"staff": mini(2 * level, 8), "fundedYouths": mini(level, 4)}, true), "treinamento no nível %d" % level)
		for research: String in L.RESEARCH:
			t.eq(Capacity.of(slice, research, level), NONE.merged({"engineers": 5 * level}, true), "%s no nível %d" % [research, level])
		for other: String in ["facility:warehouse", "facility:wind_tunnel", "facility:supercomputer"]:
			t.eq(Capacity.of(slice, other, level), NONE, "%s não oferece vagas" % other)
