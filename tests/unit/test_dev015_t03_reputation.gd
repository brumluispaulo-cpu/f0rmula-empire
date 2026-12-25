extends RefCounted
## DEV-015 T03 — reputação em décimos: limites, eventos, faixas e limiares do
## investidor (A08).

const Result := preload("res://core/contracts/result.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const InvestorAccess := preload("res://core/domain/career/investor_access.gd")
const Reputation := preload("res://core/domain/commercial/reputation.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")


func test_events_clamped(t) -> void:
	var event := func(delta: int) -> Dictionary: return {"deltaTenths": delta, "status": "active"}
	for c: Array in [[100, -100, 0], [50, -100, 0], [0, -1, 0], [990, 20, 1000], [1000, 1, 1000], [998, 1, 999], [100, 5, 105]]:
		t.ok_value(Reputation.apply_event(c[0], event.call(c[1])), c[2], "%d %+d" % [c[0], c[1]])


func test_real_events(t) -> void:
	var events: Dictionary = C.slice()["events"]
	t.eq(events.size(), 9, "nove eventos do catálogo")
	for id: String in events:
		var r := Reputation.apply_event(500, events[id])
		if id == "reputation_event:insolvency_not_settled":
			t.ok_value(r, 400, "única ativa: 10 pontos a menos")
		else:
			t.fails(r, Result.NOT_IMPLEMENTED, "%s dormente" % id)


func test_bands_in_tenths(t) -> void:
	var bands := Reputation.bands_from(C.payload(CatalogSchema.REPUTATION)["items"])
	t.eq(bands.map(func(b: Dictionary) -> Array: return [b["id"].get_slice(":", 1), b["minimumTenths"], b["maximumTenths"]]),
			[["unknown", 0, 199], ["emerging", 200, 399], ["recognized", 400, 599], ["prestigious", 600, 799], ["world_reference", 800, 1000]], "faixas")
	for tenths in 1001:
		if Reputation.band_of(bands, tenths).is_empty():
			t.is_true(false, "%d décimos sem faixa" % tenths)
	t.eq([Reputation.band_of(bands, 199)["namePtBr"], Reputation.band_of(bands, 200)["namePtBr"]], ["Desconhecida", "Emergente"], "19,9 e 20,0")
	t.eq(Reputation.band_of(bands, 1001), {}, "fora da escala")


func test_investor_thresholds(t) -> void:
	t.eq(InvestorAccess.MAX_REPUTATION, 1000, "teto em décimos")
	t.eq([InvestorAccess.required_reputation("investor_profile:ambitious"), InvestorAccess.required_reputation("investor_profile:elite")], [300, 500], "limiares")
	var offers := [{"id": "investor:a", "profileId": "investor_profile:ambitious"}, {"id": "investor:e", "profileId": "investor_profile:elite"}]
	for c: Array in [[299, ["investor:a", "investor:e"]], [300, ["investor:e"]], [499, ["investor:e"]], [500, []]]:
		t.eq(InvestorAccess.locked_ids(offers, c[0]), c[1], "%d décimos" % c[0])


func test_one_decimal(t) -> void:
	for c: Array in [[0, "0.0"], [7, "0.7"], [105, "10.5"], [1000, "100.0"]]:
		t.eq(Reputation.decimal_text(c[0]), c[1], "texto técnico")
		t.eq(Locale.reputation(c[0]), (c[1] as String).replace(".", ","), "tela em português")
	Locale.set_language("en")
	t.eq(Locale.reputation(105), "10.5", "tela em inglês")
	Locale.set_language("pt_BR")
