extends RefCounted
## DEV-006 T04 — cotação: 5 capitais/metas, mínimo US$ 1,4 mi, máximo
## US$ 3,9 mi, saldo exato nas 5 × 128 combinações (tabela dourada
## independente), zero/negativo/estouro com fixtures de domínio (índice
## copiado — o catálogo oficial não muda) e cotação sem efeitos.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Creation := preload("res://core/domain/career/career_creation.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

## Tabela dourada independente (029A.02 e 029B.01, golden DEV-004), em centavos.
const OFFERS := [["investor:arvenor", 1000000000, 12], ["investor:velmora", 1500000000, 9],
		["investor:torvian", 2000000000, 6], ["investor:naverix", 2500000000, 3], ["investor:orvantis", 3000000000, 1]]
const MANDATORY_TOTAL := 140000000
const CENTER_COSTS := [["facility:research_aero", 35000000], ["facility:research_body", 30000000],
		["facility:research_power", 50000000], ["facility:research_hybrid", 45000000],
		["facility:research_transmission", 30000000], ["facility:research_chassis", 35000000],
		["facility:research_auxiliary", 25000000]]


func _index() -> Dictionary:
	return Loader.load_index(F.reader()).value


func _draft(investor: Variant, research: Array) -> Dictionary:
	var d := {"name": "Q", "countryId": "country:br", "primaryColor": "#000000", "secondaryColor": "#FFFFFF",
			"symbolId": "symbol:apex", "liveryId": "livery:solid", "investorId": investor, "researchCenterIds": research}
	return d


func test_offers_and_bounds(t) -> void:
	var index := _index()
	for o in OFFERS:
		var q := Creation.quote(_draft(o[0], []), index, 1000)
		t.eq([q["investor"]["capitalCents"], q["investor"]["targetConstructorsPosition"]], [o[1], o[2]], "oferta %s" % o[0])
		t.eq(q["totalCostCents"], MANDATORY_TOTAL, "mínimo US$ 1,4 mi (%s)" % o[0])
		t.eq(q["projectedCashCents"], o[1] - MANDATORY_TOTAL, "caixa com o mínimo (%s)" % o[0])
	var all: Array = CENTER_COSTS.map(func(c): return c[0])
	var q_all := Creation.quote(_draft(OFFERS[0][0], all), index, 1000)
	t.eq([q_all["mandatoryTotalCents"], q_all["optionalTotalCents"], q_all["totalCostCents"]], [140000000, 250000000, 390000000],
			"todos os centros: US$ 2,5 mi + 1,4 mi = 3,9 mi")


func test_all_640_combinations_exact(t) -> void:
	var index := _index()
	var mismatches := 0
	var checked := 0
	for o in OFFERS:
		for mask in 128:
			var research: Array = []
			var expected_optional := 0
			for i in 7:
				if mask & (1 << i):
					research.append(CENTER_COSTS[i][0])
					expected_optional += CENTER_COSTS[i][1]
			var q := Creation.quote(_draft(o[0], research), index, 1000)
			var cash: int = o[1] - MANDATORY_TOTAL - expected_optional
			checked += 1
			if q["optionalTotalCents"] != expected_optional or q["projectedCashCents"] != cash or not q["canConfirm"] \
					or typeof(q["projectedCashCents"]) != TYPE_INT:
				mismatches += 1
	t.eq(checked, 640, "5 × 128 combinações")
	t.eq(mismatches, 0, "saldo exato (int64) em todas as combinações")


func test_pending_without_fabrication(t) -> void:
	var q := Creation.quote({"name": null, "countryId": null, "primaryColor": null, "secondaryColor": null, "symbolId": null,
			"liveryId": null, "investorId": null, "researchCenterIds": []}, _index(), 1000)
	t.eq(q["pending"], ["name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId", "investorId"], "o que falta")
	t.eq([q["investor"], q["projectedCashCents"], q["canConfirm"]], [null, null, false], "sem investidor: sem oferta fabricada nem caixa")
	t.eq(q["totalCostCents"], MANDATORY_TOTAL, "custo obrigatório já informado")


func test_zero_negative_overflow_with_domain_fixtures(t) -> void:
	var index := _index()
	var zero := index.duplicate(true)
	zero["offers"]["investor:arvenor"]["capitalCents"] = MANDATORY_TOTAL
	var qz := Creation.quote(_draft("investor:arvenor", []), zero, 1000)
	t.eq([qz["projectedCashCents"], qz["canConfirm"]], [0, true], "caixa zero permitido (custo não passa do capital)")
	var neg := index.duplicate(true)
	neg["offers"]["investor:arvenor"]["capitalCents"] = MANDATORY_TOTAL - 1
	var qn := Creation.quote(_draft("investor:arvenor", []), neg, 1000)
	t.eq([qn["projectedCashCents"], qn["canConfirm"], qn["problems"][0]["reason"]], [-1, false, "insufficient_funds"], "custo acima do capital bloqueia")
	var over := index.duplicate(true)
	over["facilities"]["facility:research_aero"]["level1CostCents"] = Int64.MAX
	var qo := Creation.quote(_draft("investor:arvenor", ["facility:research_aero"]), over, 1000)
	t.eq([qo["totalCostCents"], qo["canConfirm"], qo["problems"][0]["reason"]], [null, false, "cost_overflow"], "estouro de soma detectado")
	var sub := index.duplicate(true)
	sub["offers"]["investor:arvenor"]["capitalCents"] = Int64.MIN
	var qs := Creation.quote(_draft("investor:arvenor", []), sub, 1000)
	t.eq(qs["problems"][0]["reason"], "cost_overflow", "estouro na subtração detectado")
	var built := Creation.build_team_state(_setup_state(neg, "investor:arvenor"), neg)
	t.fails(built, Result.INVALID_STATE, "confirmação com orçamento insuficiente")
	t.eq(built.context.get("reason"), "insufficient_funds", "motivo")


func _setup_state(index: Dictionary, investor: String) -> Dictionary:
	return {"careerId": "career:q", "catalogVersion": index["catalogVersion"], "phase": "setup_pending", "season": 1,
			"month": 1, "day": 1, "categoryId": "category:f3000", "reputation": 100, "nextEntitySequence": 1,
			"draft": _draft(investor, []), "team": null, "finance": null, "facilities": []}


func test_quote_has_no_side_effects(t) -> void:
	var rng = F.rng(31)
	var s = F.CareerSession.create(F.reader(), rng, F.CAREER_ID).value
	F.set_draft(s, F.ready_patch(F.options(s), 2, ["facility:research_hybrid"]))
	var before := F.state(s)
	var seq: int = s.last_sequence()
	var rng_before: Dictionary = rng.capture_state()
	var q := F.quote(s)
	q["investor"]["capitalCents"] = 1
	(q["mandatoryFacilities"] as Array).clear()
	var q2 := F.quote(s)
	t.eq(q2["investor"]["capitalCents"], 2000000000, "mutar a cotação devolvida não muda a próxima")
	t.eq([F.state(s), s.last_sequence(), rng.capture_state()], [before, seq, rng_before], "estado, sequência e RNG intactos")
	t.fails(s.query(F.qry("career:get_creation_quote", {"x": 1})), Result.INVALID_ARGUMENT, "params não vazio")
