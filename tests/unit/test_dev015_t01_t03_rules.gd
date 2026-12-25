extends RefCounted
## DEV-015 T01, T02 e T03 — multiplicador, valor da oferta, proporção por mês,
## cronograma, reputação em décimos e recorte do catálogo (A04, A05, A08).

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")
const Terms := preload("res://core/domain/commercial/sponsor_terms.gd")
const Slice := preload("res://core/domain/commercial/commercial_slice.gd")
const Access := preload("res://core/domain/career/investor_access.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")

const USD := 100
const BRONZE := "category:f3000"
const SILVER := "category:f2000"
const GOLD := "category:f1000"


func test_t01_multiplier_and_offer_value(t) -> void:
	var slice := C.slice()
	var rules: Dictionary = slice["reputation"]
	t.eq([0, 1, 100, 500, 1000].map(func(r: int) -> int: return Reputation.multiplier_bp(r, rules)),
			[7500, 7505, 8000, 10000, 12500], "0,75; 0,7505; 0,80; 1,00; 1,25")
	var annual := func(principal: bool, category: String, tenths: int) -> int:
		return Terms.value(principal, slice["references"][category], Reputation.multiplier_bp(tenths, rules), 1).value["annualValueCents"]
	t.eq([0, 100, 1000].map(func(r: int) -> int: return annual.call(true, BRONZE, r)),
			[2250000 * USD, 2400000 * USD, 3750000 * USD], "principal Bronze, US$ 3 mi")
	t.eq([BRONZE, SILVER, GOLD].map(func(c: String) -> int: return annual.call(false, c, 100)),
			[480000 * USD, 1440000 * USD, 4000000 * USD], "demais espaços com reputação 10,0")


func test_t01_rounding_and_overflow(t) -> void:
	var value := func(reference: int, bp: int, month: int) -> Variant:
		var r := Terms.value(true, {"principalCents": reference, "secondaryCents": 1}, bp, month)
		return [r.value["annualValueCents"], r.value["season1ValueCents"]] if r.is_ok else r.code
	t.eq(value.call(10, 7500, 1), [8, 8], "7,5 sobe para 8")
	t.eq(value.call(9, 7500, 1), [7, 7], "6,75 vai a 7")
	t.eq(value.call(100, 10000, 12), [100, 8], "100/12 = 8,33")
	t.eq(value.call(6, 10000, 12), [6, 1], "6/12 = 0,5 sobe para 1")
	t.eq(value.call(Int64.MAX, 12500, 1), Result.OVERFLOW, "não cabe em int64")


func test_t02_months_of_the_first_season(t) -> void:
	t.eq(range(1, 13).map(Terms.months_left), [12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1], "conta o mês da oferta")
	var reference: Dictionary = C.slice()["references"][BRONZE]
	t.eq([1, 6, 11, 12].map(func(m: int) -> int: return Terms.value(true, reference, 8000, m).value["season1ValueCents"]),
			[2400000 * USD, 1400000 * USD, 400000 * USD, 200000 * USD], "12/12, 7/12, 2/12, 1/12 de US$ 2,4 mi")
	t.eq([1, 2, 4, 12].map(func(m: int) -> Dictionary: return Terms.expires_at(D.at(m, 1))),
			[D.at(1, 31, 23), D.at(2, 28, 23), D.at(4, 30, 23), D.at(12, 31, 23)], "última hora do mês")


## Contas feitas à mão com as divisões 45/40/15, 35/50/15 e 25/60/15.
func test_t02_schedule_by_hand(t) -> void:
	var references: Dictionary = C.slice()["references"]
	var plan: Dictionary = Terms.plan(240000000, references[BRONZE], D.at(1, 1)).value
	t.eq([plan["dueNowCents"], plan["schedule"].size(), plan["finalShareCents"]], [108000000 + 8000000, 11, 36000000], "Bronze em janeiro")
	t.eq(plan["schedule"][0], {"installment": 1, "amountCents": 8000000, "dueAt": D.at(2, 1)}, "primeira parcela seguinte")
	t.eq(plan["schedule"][-1], {"installment": 11, "amountCents": 8000000, "dueAt": D.at(12, 1)}, "última")
	t.eq(Terms.plan(24000000, references[SILVER], D.at(11, 17, 5)).value, {"dueNowCents": 8400000 + 6000000, "finalShareCents": 3600000,
			"schedule": [{"installment": 1, "amountCents": 6000000, "dueAt": D.at(12, 1)}]}, "Silver em novembro")
	t.eq(Terms.plan(1000, references[GOLD], D.at(12, 31, 23)).value, {"dueNowCents": 250 + 600, "finalShareCents": 150, "schedule": []},
			"Gold em dezembro: tudo no aceite")
	# 1.001 centavos: assinatura 450, por GP 400 = 11 × 33 + 37, final 151.
	plan = Terms.plan(1001, references[BRONZE], D.at(1, 1)).value
	t.eq([plan["dueNowCents"], plan["schedule"].map(func(p: Dictionary) -> int: return p["amountCents"]), plan["finalShareCents"]],
			[483, [33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 37], 151], "resto na última parcela e na parte final")


func test_t02_every_month_adds_up(t) -> void:
	var slice := C.slice()
	for category: String in [BRONZE, SILVER, GOLD]:
		var reference: Dictionary = slice["references"][category]
		for month in range(1, 13):
			for tenths in [0, 1, 100, 333, 1000]:
				var value: int = Terms.value(tenths != 1, reference, Reputation.multiplier_bp(tenths, slice["reputation"]), month).value["season1ValueCents"]
				var plan: Dictionary = Terms.plan(value, reference, D.at(month, 28)).value
				var schedule: Array = plan["schedule"]
				t.eq([plan["dueNowCents"] + C.total(schedule) + plan["finalShareCents"], schedule.size()], [value, 12 - month],
						"%s, mês %d, reputação %d: soma exata" % [category, month, tenths])
				t.is_true(absi(plan["finalShareCents"] * 100 - value * 15) <= 100, "parte final de 15%")


func test_t03_reputation_events(t) -> void:
	var rules: Dictionary = C.slice()["reputation"]
	var after := func(tenths: int) -> int: return Reputation.apply_event(tenths, C.INSOLVENCY, rules).value
	t.eq([1000, 250, 100, 99, 0].map(after), [900, 150, 0, 0, 0], "insolvência não regularizada: −10,0, sem passar de zero")
	var generous := {"events": {"x": {"deltaTenths": 50, "status": "active"}}}
	t.eq([900, 950, 951, 1000].map(func(r: int) -> int: return Reputation.apply_event(r, "x", generous).value), [950, 1000, 1000, 1000], "teto 100,0")
	var active: Array = []
	for id: String in rules["events"]:
		var r := Reputation.apply_event(500, id, rules)
		if r.is_ok:
			active.append(id)
		else:
			t.eq([r.code, r.context["reason"]], [Result.NOT_IMPLEMENTED, "reputation_event_dormant"], "dormente: %s" % id)
	t.eq([active, rules["events"].size()], [[C.INSOLVENCY], 9], "um único evento ativo na 0.2.0")
	t.fails(Reputation.apply_event(500, "reputation_event:outro", rules), Result.NOT_FOUND, "desconhecido")


func test_t03_bands_and_investor_thresholds(t) -> void:
	var bands: Array = C.slice()["reputation"]["bands"]
	t.eq([0, 199, 200, 399, 400, 599, 600, 799, 800, 1000].map(func(r: int) -> String: return Reputation.band(r, bands)["namePtBr"]),
			["Desconhecida", "Desconhecida", "Emergente", "Emergente", "Reconhecida", "Reconhecida", "Prestigiada", "Prestigiada",
			"Referência mundial", "Referência mundial"], "limites em décimos")
	t.eq([Reputation.points(100), Reputation.points(5), Reputation.points(1000)], [10.0, 0.5, 100.0], "valor exibido")
	var offers := [{"id": "a", "profileId": "investor_profile:ambitious"}, {"id": "e", "profileId": "investor_profile:elite"}]
	t.eq([299, 300, 499, 500].map(func(r: int) -> Array: return Access.locked_ids(offers, r)), [["a", "e"], ["e"], ["e"], []], "30,0 e 50,0")


func test_slice(t) -> void:
	var slice := C.slice(3)
	t.eq(slice["slots"].map(func(s: Dictionary) -> String: return s["id"]), C.SLOTS, "espaços na ordem do catálogo")
	t.eq(slice["slots"].filter(func(s: Dictionary) -> bool: return s["principal"]).size(), 1, "um principal")
	t.eq(C.slice(-1)["sponsorIds"], null, "sem catalog:sponsors")
	t.is_true(slice.is_read_only() and slice["sponsorIds"].is_read_only() and slice["references"][BRONZE].is_read_only(), "travado")
	var mixed := {"items": [{"id": "sponsor:b", "status": "active"}, {"id": "sponsor:c", "status": "dormant"}, {"id": "sponsor:a", "status": "active"}]}
	var build := func(reputation: Array) -> Result:
		return Slice.build({"items": C.items(S.SPONSOR_SLOTS)}, {"items": C.items(S.COMMERCIAL_REFERENCES)}, {"items": reputation}, mixed)
	t.eq(build.call(C.items(S.REPUTATION)).value["sponsorIds"], ["sponsor:a", "sponsor:b"], "só ativos, em ordem do texto")
	var uneven: Array = C.items(S.REPUTATION).duplicate(true)
	for i: Dictionary in uneven:
		if i.has("commercialMultiplierPerPointBp"):
			i["commercialMultiplierPerPointBp"] = 55
	t.eq(build.call(uneven).context.get("reason"), "multiplier_not_exact", "divisão por 10 inexata é recusada (C6)")
