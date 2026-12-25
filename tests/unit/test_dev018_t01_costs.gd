extends RefCounted
## DEV-018 T01 — custo e prazo de cada nível de cada tipo, contra a tabela do GDD
## §12.1, arredondamento e recorte do catálogo (A02, A04, M1, M2).

const Result := preload("res://core/contracts/result.gd")
const Costs := preload("res://core/domain/facilities/facility_costs.gd")
const FacilitySlice := preload("res://core/domain/facilities/facility_slice.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")

## GDD §3 e §12.1: preço-base e manutenção em dólares, nível máximo.
const TYPES := {
	"facility:headquarters": [250000, 5000, 10], "facility:factory": [650000, 12000, 10], "facility:garage": [350000, 8000, 10],
	"facility:warehouse": [150000, 3000, 5], "facility:wind_tunnel": [1200000, 20000, 10], "facility:supercomputer": [900000, 15000, 10],
	"facility:training_center": [200000, 4000, 10], "facility:research_aero": [350000, 6000, 10], "facility:research_body": [300000, 5000, 10],
	"facility:research_power": [500000, 8000, 10], "facility:research_hybrid": [450000, 7000, 10], "facility:research_transmission": [300000, 5000, 10],
	"facility:research_chassis": [350000, 6000, 10], "facility:research_auxiliary": [250000, 4000, 10]}
## Milésimos do preço-base e dias.
const PER_MILLE := [1000, 1125, 1500, 1875, 2250, 3000, 3750, 4500, 6000, 7500]
const DAYS := [15, 20, 25, 30, 40, 50, 60, 75, 90, 120]


func test_every_level_of_every_type(t) -> void:
	var slice := L.slice()
	t.eq(slice["types"].keys(), TYPES.keys(), "os 14 tipos, na ordem do catálogo")
	for type: String in TYPES:
		t.eq(slice["types"][type]["maxLevel"], TYPES[type][2], "%s: nível máximo" % type)
		var got: Array = []
		var expected: Array = []
		for level: int in range(1, TYPES[type][2] + 1):
			got.append([Costs.build_cost(slice, type, level).value, Costs.build_days(slice, level), Costs.monthly_maintenance(slice, type, level).value])
			expected.append([TYPES[type][0] * PER_MILLE[level - 1] / 10, DAYS[level - 1], TYPES[type][1] * 100 * level])
		t.eq(got, expected, type)


func test_rounding(t) -> void:
	var slice := L.slice().duplicate(true)
	for case: Array in [[1, 1], [3, 3], [4, 5], [12, 14], [20, 23]]:  # ×1,125: 1,125; 3,375; 4,5; 13,5; 22,5
		slice["types"]["facility:garage"]["buildCents"] = case[0]
		t.eq(Costs.build_cost(slice, "facility:garage", 2).value, case[1], "nível 2 de base %d: metade se afasta de zero" % case[0])
	for case: Array in [[1, 1, 1], [2, 1, 1], [3, 2, 2], [4, 2, 2], [5, 3, 3], [9, 5, 5]]:
		t.eq([Costs.sale_value(slice, case[0]).value, Costs.cancel_value(slice, case[0]).value], [case[1], case[2]], "60%% e 50%% de %d" % case[0])
	t.eq(Costs.monthly_maintenance(slice, "facility:garage", 9223372036854775807).code, Result.OVERFLOW, "estouro é recusado")


func test_completion_day(t) -> void:
	var slice := L.slice()
	for case: Array in [[1, D.at(1, 1), D.at(1, 16)], [1, D.at(1, 1, 23), D.at(1, 16)], [2, D.at(2, 20, 5), D.at(3, 12)],
			[10, D.at(12, 1), D.at(3, 31, 0, 2)], [1, D.at(12, 17), D.at(1, 1, 0, 2)]]:
		t.eq(Costs.completes_at(slice, case[1], case[0]), case[2], "nível %d pedido em %s" % [case[0], case[1]])


func test_slice(t) -> void:
	var slice := L.slice()
	t.is_true(slice.is_read_only() and slice["types"].is_read_only() and slice["levels"][0].is_read_only(), "imutável")
	t.eq([slice["minimumLevel"], slice["saleBp"], slice["cancelBp"]], [{"category:f3000": 1, "category:f2000": 3, "category:f1000": 5}, 6000, 5000], "mínimos e recuperações")
	var edits: Array = [
		func(rules: Dictionary) -> void: rules["buildPaidUpfront"] = false,
		func(rules: Dictionary) -> void: rules["previousLevelOperatesDuringUpgrade"] = false,
		func(rules: Dictionary) -> void: rules["status"] = "dormant",
		func(rules: Dictionary) -> void: rules["saleRecoveryBp"]["status"] = "dormant",
		func(rules: Dictionary) -> void: rules["cancelRecoveryBp"]["status"] = "dormant",
	]
	for i in edits.size():
		var payloads := L.payloads().duplicate(true)
		edits[i].call(payloads[2]["items"][0])
		var r: Result = FacilitySlice.build.callv(payloads)
		t.eq(L.why(r), [Result.NOT_IMPLEMENTED, "facility_policy_unsupported"], "política não implementada %d" % i)
