extends RefCounted
## DEV-020 T04 — mercado inicial (H6 a H8, B1 a B3, O-01). Alvos das M10 e M13.

const Result := preload("res://core/contracts/result.gd")
const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")
const PersonNames := preload("res://core/domain/people/person_names.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")
const Stream := preload("res://core/domain/market/market_stream.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const TeamMarket := preload("res://core/domain/market/team_market.gd")
const TeamPeople := preload("res://core/domain/people/team_people.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func test_market_of_a_new_career(t) -> void:
	var s := P.career()
	var list: Array = P.ask(s, "market:list").value
	t.eq(list.size(), 105, "105 livres")
	for function_id in P.FUNCTIONS:
		t.eq(P.available(s, function_id).map(func(p: Dictionary) -> int: return p["band"]), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5], "%s: 3 por faixa" % function_id)
	t.eq([P.staff_count(s), P.ask(s, "people:payroll").value["monthlyCents"], P.ask(s, "market:offers").value], [0, 0, {"pending": [], "answers": []}],
			"a equipe começa sem funcionários (H6)")
	var ids := {}
	for p: Dictionary in P.people(s)["persons"]:
		ids[p["id"]] = true
		t.is_true(p["bornDay"] < 0 and p["history"].is_empty(), "nasceu antes da temporada 1 (B1), sem histórico")
	t.eq(ids.size(), 147, "105 funcionários, 30 pilotos e 12 jovens, ninguém repetido (GP-04)")
	for p: Dictionary in list:
		t.is_true(p["age"] >= 22 and p["age"] <= 60, "idade de 22 a 60 (C-01)")
		t.is_true(not p.has("attributes") and p["askingMonthlyCents"] > 0, "nenhum atributo exposto (A09)")
	t.eq([P.market(s)["generatedAt"], P.market(s)["generatesAt"], P.ask(s, "market:next_due").value], [D.at(1, 1), null, {"at": D.at(2, 1), "phase": "notice", "items": [{"key": "market_replenish", "mandatory": false}]}],
			"gerado na criação; agendada, só a reposição do dia 1 (DEV-025B)")


## Golden do fluxo próprio: estado inicial por carreira e propósito, primeiras
## pessoas e estado depois das 105, dos 30 pilotos e dos 12 jovens. Valores conferidos por uma conta separada,
## fora do Godot (relatório §6).
func test_golden(t) -> void:
	t.eq([Stream.initial("career:fixture"), Stream.initial("career:fixture", "drivers")["state"], Stream.initial("career:a")["state"]],
			[{"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 785254918}, 1505858895, 636580422], "estado inicial")
	var s := P.career()
	t.eq(P.people(s)["persons"].slice(0, 3).map(func(p: Dictionary) -> Array: return [p["name"]["given"], p["name"]["family"], p["countryId"], p["bornDay"]]),
			[["Tereza", "Benešová", "country:cz", -13855], ["Florian", "Hofmann", "country:de", -14721], ["Thijs", "Bakker", "country:nl", -8591]], "três primeiros")
	t.eq(P.market(s)["rng"]["state"], 1856193677, "estado depois da geração")


## Reprodutível pela carreira: a semente comum não entra, o `careerId` sim.
func test_reproducible_by_career(t) -> void:
	var one := P.career()
	var other_seed := P.career([], [], true, 77)
	t.eq([P.people(one), P.market(one)], [P.people(other_seed), P.market(other_seed)], "outra semente, o mesmo mercado")
	t.is_true(C.section(one)["offers"] != C.section(other_seed)["offers"], "controle: as ofertas comerciais mudam com a semente")
	var other: RefCounted = CareerSession.create(F.reader(), F.rng(F.SEED), "career:outra", P.registry()).value
	F.set_draft(other, F.ready_patch(F.options(other), 1))
	F.confirm(other)
	t.is_true(P.people(one)["persons"] != P.people(other)["persons"], "outra carreira, outro mercado")


## M10: nenhum sorteio do mercado sai do fluxo comum.
func test_common_stream_untouched(t) -> void:
	var before := P.career([], [], false)
	var after := P.career()
	for s: RefCounted in [before, after]:
		P.E.emit(s, [["income_requested", P.E.charge("sponsor_income", 1, "x")]])
	P.hire(after, P.MECHANIC)
	C.go_to(after, D.at(3, 2))
	C.go_to(before, D.at(3, 2))
	t.eq(after.capture_snapshot().value["payload"]["rng"], before.capture_snapshot().value["payload"]["rng"], "RNG da carreira igual ao do app da DEV-018")
	var brief := func(o: Dictionary) -> Array: return [o["slotId"], o["sponsorId"], o["durationSeasons"], o["annualValueCents"], o["createdAt"]]
	t.eq(C.section(after)["offers"].map(brief), C.section(before)["offers"].map(brief), "as mesmas ofertas comerciais")
	t.eq(P.staff_count(after), 1, "com o mercado em uso")


## CONT-002 §2: nenhuma combinação proibida, em 20 carreiras (2.100 pessoas).
func test_no_forbidden_name(t) -> void:
	var forbidden := {}
	var restricted := {}
	for i: Dictionary in P.payload(Schema.PERSON_NAMES)["items"]:
		for pair: Dictionary in i["forbiddenCombinations"]:
			forbidden["%s|%s|%s" % [i["countryId"], pair["given"], pair["family"]]] = true
			restricted["%s|%s" % [i["countryId"], pair["given"]]] = true
	var bad: Array = []
	var exposed := 0
	for n in 20:
		var draws: RefCounted = P.stream("career:%d" % n)
		for p: Dictionary in Generation.generate(P.market_slice(), D.at(1, 1), draws).value:
			var given := "%s|%s" % [p["countryId"], p["name"]["given"]]
			exposed += 1 if restricted.has(given) else 0
			if forbidden.has("%s|%s" % [given, p["name"]["family"]]):
				bad.append(p["name"])
	t.eq(bad, [], "nenhuma proibida")
	t.is_true(exposed > 1000, "controle: %d pessoas com prenome que tem proibição" % exposed)


## Ordem dos sorteios e extremos da idade (C-01), com valores roteirizados.
func test_draw_order_and_age_limits(t) -> void:
	var slice := P.market_slice()
	var values: Array = []
	for i in 105:
		values.append_array([31, 29, 0, 39 * 365 - 1] if i % 2 == 0 else [0, 0, 11, 0])
	var draws := C.ScriptedDraws.new(values)
	var people: Array = Generation.generate(slice, D.at(3, 1, 0, 2), draws).value
	var first: Array = PersonNames.allowed_families(slice["countries"][0], slice["countries"][0]["given"][0])
	var last: Array = PersonNames.allowed_families(slice["countries"][31], slice["countries"][31]["given"][29])
	t.eq(draws.bounds.slice(0, 8), [32, 30, last.size(), 39 * 365, 32, 30, first.size(), 39 * 365], "país, prenome, sobrenome, idade")
	t.eq(draws.bounds.size(), 420, "quatro sorteios por pessoa")
	var today := {"season": 2, "month": 3, "day": 1}
	t.eq([PeopleSection.age(people[0], today), PeopleSection.age(people[1], today)], [60, 22], "os extremos")
	t.eq([PeopleSection.age(people[0], {"season": 2, "month": 3, "day": 2}), people[0]["countryId"], people[1]["countryId"]], [61, "country:za", "country:ae"], "véspera do aniversário de 61")
	t.eq([people[1]["bornDay"], people[1]["name"]], [365 + 59 - 22 * 365, {"given": slice["countries"][0]["given"][0], "family": first[11]}], "bornDay em dias desde 1/1 da temporada 1")


## M13: uma vez por carreira, nos dois lados do evento.
func test_generated_once(t) -> void:
	var s := P.career()
	t.eq(L.why(TeamMarket.open(P.market(s), P.market_slice(), D.at(1, 2), P.stream())), [Result.INVALID_STATE, "market_already_generated"], "mercado")
	var team := {"teamId": "team:1", "facilities": [], "nextEntityId": 999, "section": P.people(s)}
	t.eq(L.why(TeamPeople.receive(team, P.people_slice(), [{}], [])), [Result.INVALID_STATE, "people_already_generated"], "pessoas")
	t.eq(L.why(TeamPeople.receive(team, P.people_slice(), [], [{}])), [Result.INVALID_STATE, "people_already_generated"], "pilotos")
	t.eq(L.why(TeamPeople.receive(team, P.people_slice(), [], [], [{}])), [Result.INVALID_STATE, "people_already_generated"], "jovens")
	C.go_to(s, D.at(12, 31))
	t.eq(P.people(s)["persons"].size(), 147, "o mercado não se repõe na 0.2.0")


## Sem gerador, a criação da equipe falha inteira e pode ser repetida.
func test_factory_failure(t) -> void:
	for broken: Callable in [func(_s: Dictionary) -> Result: return Result.failure(Result.INTERNAL_ERROR, {"reason": "x"}), func(_s: Dictionary) -> Variant: return null,
			func(_s: Dictionary) -> Result: return Result.success(7)]:
		var s := M.session(P.registry([], true, broken))
		F.set_draft(s, F.ready_patch(F.options(s), 1))
		var before := M.fingerprint(s)
		var r: Result = s.execute(F.cmd("career:confirm_creation"))
		t.eq([r.is_ok, M.fingerprint(s) == before], [false, true], "nada mudou")
