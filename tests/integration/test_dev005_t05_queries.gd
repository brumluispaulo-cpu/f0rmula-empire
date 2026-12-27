extends RefCounted
## DEV-005 T05 — consultas: DTO correto, cinco opções com capitais/metas do
## DEV-004 (029A.02), 32 países, 8 símbolos, 4 pinturas, 14 instalações, sem
## efeitos colaterais; mutar o retorno não muda estado nem catálogo.

const Result := preload("res://core/contracts/result.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const H := preload("res://core/application/career/career_handlers.gd")

## Tabela aprovada (029A.02 / golden DEV-004): investidor -> [perfil, capital US$ em centavos, meta construtores].
const GOLDEN_OFFERS := [
	["investor:arvenor", "investor_profile:conservative", 1000000000, 12],
	["investor:velmora", "investor_profile:moderate", 1500000000, 9],
	["investor:torvian", "investor_profile:competitive", 2000000000, 6],
	["investor:naverix", "investor_profile:ambitious", 2500000000, 3],
	["investor:orvantis", "investor_profile:elite", 3000000000, 1],
]


func test_creation_options_dto(t) -> void:
	var o := F.options(F.session())
	t.eq(o.keys(), ["catalogVersion", "entryCategory", "countries", "symbols", "liveries", "initialInvestors", "facilities"],
			"chaves do DTO")
	t.eq(o["catalogVersion"], "2.7.0", "versão")
	t.eq([o["countries"].size(), o["symbols"].size(), o["liveries"].size(), o["initialInvestors"].size(), o["facilities"].size()],
			[32, 8, 4, 5, 14], "32 países, 8 símbolos, 4 pinturas, 5 investidores, 14 instalações")
	var entry: Dictionary = o["entryCategory"]
	t.eq(entry["id"], "category:f3000", "categoria de entrada")
	t.eq(entry["annualCostCapCents"], 2500000000, "teto de custo int64 exato")
	t.eq(typeof(entry["annualCostCapCents"]), TYPE_INT, "dinheiro como int")
	for i in GOLDEN_OFFERS.size():
		var g: Array = GOLDEN_OFFERS[i]
		var got: Dictionary = o["initialInvestors"][i]
		t.eq([got["id"], got["profileId"], got["capitalCents"], got["targetConstructorsPosition"]], g, "oferta %d conforme 029A.02" % (i + 1))
		t.eq(typeof(got["capitalCents"]), TYPE_INT, "capital int64")
	var mandatory: Array = o["facilities"].filter(func(f: Dictionary) -> bool: return f["mandatoryCore"]).map(
			func(f: Dictionary) -> String: return f["id"])
	mandatory.sort()
	t.eq(mandatory, ["facility:factory", "facility:garage", "facility:headquarters", "facility:warehouse"], "quatro obrigatórias")
	for f: Dictionary in o["facilities"]:
		t.eq(typeof(f["baseBuildCents"]), TYPE_INT, "custo base int (%s)" % f["id"])
		t.is_false(f.has("purchased") or f.has("level"), "%s é tipo/custo base, não compra" % f["id"])
	for inv: Dictionary in o["initialInvestors"]:
		t.is_false(inv.has("revenueCents") or inv.has("contractSeasons"), "sem receita/contrato calculado")


func test_authored_order(t) -> void:
	var reader = F.reader()
	var o := F.options(F.session())
	for pair in [["catalog:countries", "countries"], ["catalog:identity_symbols", "symbols"],
			["catalog:livery_templates", "liveries"], ["catalog:facilities", "facilities"]]:
		var items: Array = reader.read_catalog(pair[0]).value["payload"]["items"].duplicate()
		items.sort_custom(func(a, b): return a["order"] < b["order"])
		t.eq(o[pair[1]].map(func(x): return x["id"]), items.map(func(x): return x["id"]), "ordem autorada de %s" % pair[1])


func test_queries_have_no_side_effects(t) -> void:
	var rng = F.rng(5)
	var s = F.CareerSession.create(F.reader(), rng, F.CAREER_ID).value
	F.set_draft(s, {"name": "Equipe Q"})
	var state_before := F.state(s)
	var rng_before: Dictionary = rng.capture_state()
	var seq: int = s.last_sequence()
	for i in 3:
		F.options(s)
		F.state(s)
	t.eq(F.state(s), state_before, "estado intacto")
	t.eq(rng.capture_state(), rng_before, "consultas não usam RNG")
	t.eq(s.last_sequence(), seq, "consultas não avançam a sequência")
	t.fails(s.query(F.qry(H.QRY_GET_STATE, {"x": 1})), Result.INVALID_ARGUMENT, "params não vazio em get_state")
	t.fails(s.query(F.qry(H.QRY_GET_CREATION_OPTIONS, {"x": 1})), Result.INVALID_ARGUMENT, "params não vazio em opções")
	t.fails(s.query(F.qry("career:get_saves")), Result.NOT_IMPLEMENTED, "consulta desconhecida")


func test_mutating_returned_dtos_is_isolated(t) -> void:
	var reader = F.reader()
	var s = F.CareerSession.create(reader, F.rng(), F.CAREER_ID).value
	var o := F.options(s)
	o["initialInvestors"][0]["capitalCents"] = 1
	(o["countries"] as Array).clear()
	o["entryCategory"]["id"] = "category:f1"
	var o2 := F.options(s)
	t.eq(o2["initialInvestors"][0]["capitalCents"], 1000000000, "opções não mudam")
	t.eq(o2["countries"].size(), 32, "países intactos")
	t.eq(reader.read_catalog("catalog:countries").value["payload"]["items"].size(), 32, "catálogo intacto")
	var st := F.state(s)
	st["draft"]["name"] = "Hacked"
	st["finance"] = {"cashCents": 1}
	t.eq(F.state(s)["draft"]["name"], null, "estado não muda ao mutar o DTO")
	t.eq(F.state(s)["finance"], null, "finanças continuam null")
	var exec := F.set_draft(s, {"name": "Real"})
	exec.value["state"]["draft"]["name"] = "Mutado"
	t.eq(F.state(s)["draft"]["name"], "Real", "retorno do comando é cópia")
