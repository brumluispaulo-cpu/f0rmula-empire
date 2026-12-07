extends RefCounted
## DEV-006 T03 — seleção: 5 investidores e 7 centros, obrigatórias imutáveis,
## indisponíveis, IDs repetidos/fora do catálogo/tipo errado, patch atômico e
## ordem canônica (sem reordenação silenciosa).

const Result := preload("res://core/contracts/result.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const CENTERS := ["facility:research_aero", "facility:research_body", "facility:research_power", "facility:research_hybrid",
		"facility:research_transmission", "facility:research_chassis", "facility:research_auxiliary"]
const MANDATORY := ["facility:headquarters", "facility:factory", "facility:garage", "facility:warehouse"]
const UNAVAILABLE := ["facility:wind_tunnel", "facility:supercomputer", "facility:training_center"]


func test_options_classify_facilities(t) -> void:
	var o := F.options(F.session())
	var by := {"mandatory": [], "selectable": [], "unavailable": []}
	for f: Dictionary in o["facilities"]:
		by[f["availability"]].append(f["id"])
		t.eq(f["level1CostCents"], f["baseBuildCents"], "nível 1 = custo base (100%%): %s" % f["id"])
	t.eq(by["mandatory"], MANDATORY, "quatro obrigatórias")
	t.eq(by["selectable"], CENTERS, "sete centros selecionáveis, ordem autorada")
	t.eq(by["unavailable"], UNAVAILABLE, "três indisponíveis identificadas, não removidas do catálogo")
	t.eq(o["initialInvestors"].size(), 5, "cinco investidores iniciais")


func test_each_investor_and_center_selectable(t) -> void:
	var s := F.session()
	for inv: Dictionary in F.options(s)["initialInvestors"]:
		t.ok(F.set_draft(s, {"investorId": inv["id"]}), "investidor %s" % inv["id"])
	for c: String in CENTERS:
		t.ok(F.set_draft(s, {"researchCenterIds": [c]}), "centro %s" % c)
	t.ok(F.set_draft(s, {"researchCenterIds": CENTERS}), "todos os sete")
	t.ok(F.set_draft(s, {"researchCenterIds": []}), "[] limpa a seleção")
	t.eq(F.state(s)["draft"]["researchCenterIds"], [], "seleção vazia")


func _rejects(t, s, sel: Variant, code: String, reason: String, label: String) -> void:
	var before := F.state(s)
	var r := F.set_draft(s, {"name": "Atômico", "researchCenterIds": sel})
	t.fails(r, code, label)
	t.eq(r.context.get("reason"), reason, "motivo: " + label)
	t.eq(F.state(s), before, "patch atômico, nada aplicado: " + label)


func test_invalid_selections(t) -> void:
	var s := F.session()
	_rejects(t, s, ["facility:headquarters"], Result.INVALID_ARGUMENT, "mandatory_facility_not_selectable", "obrigatória não é opcional")
	for u in UNAVAILABLE:
		_rejects(t, s, [u], Result.INVALID_ARGUMENT, "facility_unavailable_in_creation", "indisponível %s" % u)
	_rejects(t, s, ["facility:research_aero", "facility:research_aero"], Result.INVALID_ARGUMENT, "duplicate_selection", "repetido")
	_rejects(t, s, ["facility:research_power", "facility:research_aero"], Result.INVALID_ARGUMENT, "selection_not_canonical", "fora da ordem canônica")
	_rejects(t, s, ["facility:nope"], Result.NOT_FOUND, "unknown_reference", "fora do catálogo")
	_rejects(t, s, ["country:br"], Result.NOT_FOUND, "unknown_reference", "tipo errado")
	_rejects(t, s, [1], Result.INVALID_ARGUMENT, "invalid_reference", "não String")
	_rejects(t, s, [&"facility:research_aero"], Result.INVALID_ARGUMENT, "invalid_reference", "StringName")
	_rejects(t, s, null, Result.INVALID_ARGUMENT, "selection_not_array", "null")
	_rejects(t, s, "facility:research_aero", Result.INVALID_ARGUMENT, "selection_not_array", "String solta")


func test_mandatory_always_included_in_quote(t) -> void:
	var s := F.session()
	F.set_draft(s, {"researchCenterIds": ["facility:research_body"]})
	var q := F.quote(s)
	t.eq(q["mandatoryFacilities"].map(func(l): return l["facilityId"]), MANDATORY, "obrigatórias sempre na cotação")
	t.eq(q["selectedFacilities"].map(func(l): return l["facilityId"]), ["facility:research_body"], "selecionada")
	t.eq(q["unavailableFacilities"].map(func(l): return l["reason"]), ["not_in_initial_selection", "not_in_initial_selection", "not_in_initial_selection"], "indisponíveis com motivo")
