extends RefCounted
## DEV-015 T01 e T02 — multiplicador, valor da oferta, proporção da temporada 1 e
## cronograma (A04, A05). Puro, com as referências do catálogo real.

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CommercialSlice := preload("res://core/domain/commercial/commercial_slice.gd")
const Terms := preload("res://core/domain/commercial/commercial_terms.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")

const F3000 := "category:f3000"


func test_t01_multiplier(t) -> void:
	var slice := C.slice()
	for c: Array in [[0, 7500], [1, 7505], [100, 8000], [500, 10000], [999, 12495], [1000, 12500]]:
		t.eq(Terms.multiplier_bp(slice, c[0]), c[1], "M com %d décimos" % c[0])


func test_t01_offer_value(t) -> void:
	var slice := C.slice()
	var dollars := 100
	for c: Array in [["principal", 0, 2250000], ["principal", 100, 2400000], ["principal", 1000, 3750000],
			["secondary", 0, 450000], ["secondary", 100, 480000], ["secondary", 1000, 750000]]:
		t.ok_value(Terms.annual_value(slice, F3000, c[0], c[1]), c[2] * dollars, "Bronze, %s, %d décimos" % [c[0], c[1]])
	t.ok_value(Terms.annual_value(slice, "category:f2000", "principal", 100), 7200000 * dollars, "Silver")
	t.ok_value(Terms.annual_value(slice, "category:f1000", "secondary", 100), 4000000 * dollars, "Gold")


func test_t01_rounding_and_overflow(t) -> void:
	# 6 × 0,75 = 4,5: o arredondamento para o par daria 4.
	t.ok_value(Terms.annual_value(_synthetic(6), F3000, "principal", 0), 5, "meio centavo se afasta de zero")
	t.ok_value(Terms.annual_value(_synthetic(5), F3000, "principal", 0), 4, "3,75 vira 4")
	t.ok_value(Terms.annual_value(_synthetic(3), F3000, "principal", 0), 2, "2,25 vira 2")
	t.fails(Terms.annual_value(_synthetic(9223372036854775807), F3000, "principal", 1000), Result.OVERFLOW, "produto fora do int64")


func _synthetic(cents: int) -> Dictionary:
	return {"references": {F3000: {"principalCents": cents}}, "multiplier": {"baseBp": 7500, "perTenthBp": 5}}


func test_t01_slice_refuses_what_it_cannot_do(t) -> void:
	var build := func(change: Callable) -> Result:
		var payloads := [CatalogSchema.SPONSOR_SLOTS, CatalogSchema.COMMERCIAL_REFERENCES, CatalogSchema.REPUTATION].map(
				func(id: String) -> Dictionary: return C.payload(id).duplicate(true))
		change.call(payloads)
		return CommercialSlice.from_catalogs(payloads[0], payloads[1], payloads[2], C.sponsors(3))
	t.ok(build.call(func(_p: Array) -> void: pass), "controle")
	var cases := {
		"multiplier_not_exact": func(p: Array) -> void: p[2]["items"][0]["commercialMultiplierPerPointBp"] = 55,
		"payment_split_unsupported": func(p: Array) -> void: p[1]["items"][0]["paymentSplitBp"]["finalStatus"] = "active",
	}
	for wanted: String in cases:
		t.eq(C.reason(build.call(cases[wanted])), wanted, wanted)


func test_t01_slice_is_locked_and_sorted(t) -> void:
	var slice := C.slice()
	t.is_true(slice.is_read_only() and slice["slots"].is_read_only() and slice["references"][F3000].is_read_only(), "recorte travado")
	t.eq(slice["slots"][0], {"id": C.MAIN, "kind": "principal"}, "principal primeiro")
	var shuffled := {"items": ["sponsor:b", "sponsor:a10", "sponsor:c", "sponsor:a9"].map(
			func(id: String) -> Dictionary: return {"id": id, "status": "dormant" if id == "sponsor:c" else "active"})}
	var got := CommercialSlice.from_catalogs(C.payload(CatalogSchema.SPONSOR_SLOTS), C.payload(CatalogSchema.COMMERCIAL_REFERENCES),
			C.payload(CatalogSchema.REPUTATION), shuffled)
	t.eq(got.value["sponsorIds"], ["sponsor:a10", "sponsor:a9", "sponsor:b"], "só ativos, pelo texto do ID")


func test_t02_season_share(t) -> void:
	for c: Array in [[1, 2400], [2, 2200], [7, 1200], [11, 400], [12, 200]]:
		t.ok_value(Terms.season_value(2400, c[0]), c[1], "mês %d" % c[0])
	t.ok_value(Terms.season_value(100, 8), 42, "41,67 arredonda")


## Oráculo independente: refaz a divisão com a proporção da tabela da D4.
func test_t02_payment_plan_every_month(t) -> void:
	var slice := C.slice()
	var split := {"category:f3000": [45, 40], "category:f2000": [35, 50], "category:f1000": [25, 60]}
	for category: String in split:
		for month in range(1, 13):
			for season_cents: int in [240000000, 99999999, 100001]:
				var label := "%s, mês %d, %d" % [category, month, season_cents]
				var signed_at := D.at(month, 17, 5)
				var plan: Dictionary = Terms.payment_plan(slice["references"][category], season_cents, signed_at).value
				var signature := _percent(season_cents, split[category][0])
				var races := _percent(season_cents, split[category][1])
				var count := 13 - month
				var amounts: Array = plan["schedule"].map(func(p: Dictionary) -> int: return p["amountCents"])
				var expected: Array = []
				expected.resize(count)
				expected.fill(races / count)
				expected[-1] += races % count
				t.eq([plan["signingCents"] - signature] + amounts, expected, "%s: parcelas, resto na última" % label)
				t.eq(plan["finalCents"], season_cents - signature - races, "%s: resto no final" % label)
				t.eq(plan["schedule"].map(func(p: Dictionary) -> Array: return [p["installment"], p["dueAt"]]),
						range(1, count).map(func(i: int) -> Array: return [i, D.at(month + i, 1)]), "%s: dia 1 às 0h" % label)


## Percentual inteiro com meio centavo para cima.
func _percent(cents: int, percent: int) -> int:
	return (cents * percent + 50) / 100


func test_t02_dates(t) -> void:
	t.eq(Terms.month_end(D.at(2, 3, 7)), D.at(2, 28, 23), "fim de fevereiro")
	t.eq([Terms.next_month(D.at(1, 15, 3)), Terms.next_month(D.at(12, 1))], [D.at(2, 1), null], "mês seguinte")
	t.eq([Terms.next_day({"season": 1, "month": 1, "day": 31}), Terms.next_day({"season": 1, "month": 12, "day": 31})],
			[D.at(2, 1), null], "dia seguinte, sem passar da temporada")
	t.eq(Terms.next_day({"season": 3, "month": 12, "day": 30}), SimInstant.at_hour({"season": 3, "month": 12, "day": 31}, 0), "31/12 ainda vale")
