extends RefCounted
## DEV-023+024 T01 — geração dos jovens (A02), e a idade do limite anual. Alvo da M11.

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const Generation := preload("res://core/domain/market/market_generation.gd")
const Drivers := preload("res://core/domain/market/driver_generation.gd")
const Youths := preload("res://core/domain/market/youth_generation.gd")
const Evolution := preload("res://core/domain/drivers/evolution.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")


func test_twelve_youths(t) -> void:
	var s := P.career()
	var section := P.people(s)
	t.eq([section["youths"].size(), section["staff"].size(), section["drivers"].size()], [12, 105, 30], "12 jovens")
	t.eq(section["persons"].slice(135).map(func(p: Dictionary) -> String: return p["id"]), section["youths"].map(func(y: Dictionary) -> String: return y["personId"]),
			"com os últimos IDs")
	for i in 12:
		var y: Dictionary = section["youths"][i]
		t.is_true(PeopleSection.age(section["persons"][135 + i], {"season": 1, "month": 1, "day": 1}) in [16, 17], "16 ou 17 anos")
		t.eq([y["progress"], y["gainsThisSeason"]], [PeopleSection.no_evolution(16)["progress"], PeopleSection.no_evolution(16)["gainsThisSeason"]], "sem treino")
		for a in 16:
			t.is_true(y["values"][a] >= 25 and y["values"][a] <= 45, "atributo de 25 a 45")
			t.is_true(y["potentials"][a] - y["values"][a] >= 10 and y["potentials"][a] - y["values"][a] <= 40, "potencial de +10 a +40")
	t.eq(P.ask(s, "market:list").value.size(), 105, "fora do mercado de funcionários")
	t.eq(P.drivers(s).size(), 30, "e do de pilotos")


## Primeiro e último, conferidos por uma conta separada, fora do Godot (relatório §6).
func test_golden(t) -> void:
	var section := P.people(P.career())
	var brief := func(i: int) -> Array:
		var p: Dictionary = section["persons"][135 + i]
		return [p["name"]["given"], p["name"]["family"], p["countryId"], p["bornDay"]]
	t.eq([brief.call(0), brief.call(11)], [["So-yeon", "Yoo", "country:kr", -6354], ["Manon", "Moreau", "country:fr", -6160]], "nome, país e nascimento")
	var y: Dictionary = section["youths"][0]
	t.eq([y["values"], y["potentials"], y["valueOffsets"], y["potentialOffsets"]], [
			[32, 33, 38, 25, 34, 30, 40, 45, 30, 28, 40, 43, 32, 29, 39, 35], [45, 64, 63, 52, 57, 64, 68, 55, 50, 51, 79, 62, 65, 63, 73, 54],
			[5, -2, -4, 3, 4, -1, 5, 0, -5, -3, -2, -5, -4, 3, -5, 4], [1, 0, -3, 5, 0, 0, -5, 3, -1, 5, -1, 5, 3, 5, 2, -3]], "atributos")


## Ordem, limites e extremos dos sorteios, com valores roteirizados.
func test_draws(t) -> void:
	for case: Array in [[[0, 0, 0, 2 * 365 - 1], [0, 0, 0, 0], [25, 35, -5, -5], [17, 18]], [[0, 0, 0, 0], [20, 30, 10, 10], [45, 85, 5, 5], [16, 16]]]:
		var values: Array = []
		for i in 12:
			values.append_array(case[0])
			for a in 16:
				values.append_array(case[1])
		var draws := C.ScriptedDraws.new(values)
		var out: Array = Youths.generate(P.market_slice(), D.at(1, 1), draws).value
		t.eq([out.size(), draws.bounds.size(), draws.bounds[3], draws.bounds.slice(4, 8)], [12, 12 * 68, 2 * 365, [21, 31, 11, 11]], "sorteios")
		t.eq([out[0]["values"][0], out[0]["potentials"][0], out[0]["valueOffsets"][0], out[0]["potentialOffsets"][15]], case[2], "extremo")
		t.is_true(not out[0].has("band"), "jovem não tem faixa")
		t.eq([1, 2].map(func(day: int) -> int: return PeopleSection.age(out[0], {"season": 1, "month": 1, "day": day})), case[3], "de 16 × 365 a 18 × 365 − 1 dias")


## Os sorteios de antes não mudam, e nada sai do fluxo comum (M11).
func test_earlier_draws_untouched(t) -> void:
	var s := P.career()
	var source: RefCounted = P.Production.random_source(P.Stream.initial(F.CAREER_ID)).value
	var staff: Array = Generation.generate(P.market_slice(), D.at(1, 1), source).value
	var drivers: Array = Drivers.generate(P.market_slice(), D.at(1, 1), source).value
	t.eq(source.capture_state()["state"], 58791026, "o estado depois dos pilotos, o da DEV-021+022")
	t.eq(P.people(s)["drivers"].map(func(d: Dictionary) -> Array: return d["values"]), drivers.map(func(d: Dictionary) -> Array: return d["values"]), "os mesmos pilotos")
	t.eq(staff.size(), 105, "e funcionários")
	var without := P.career([], [], false)
	t.eq(s.capture_snapshot().value["payload"]["rng"], without.capture_snapshot().value["payload"]["rng"], "o fluxo comum não anda")


## §4.2: gerado no meio do ano, o jovem pode ter 15 em 1/1; vale a primeira faixa.
func test_below_the_first_limit(t) -> void:
	var rules: Dictionary = P.people_slice()["drivers"]["development"]
	t.eq([15, 16, 20, 21, 25, 26, 30, 31, 35, 36, 60].map(func(a: int) -> int: return Evolution.annual_limit(rules, a)), [6, 6, 6, 4, 4, 3, 3, 2, 2, 1, 1], "029D.09")
	var old := P.career([], [], false)
	C.go_to(old, D.at(11, 29))
	var s: RefCounted = M.restore(old.capture_snapshot().value, P.registry()).value
	C.go_to(s, D.at(11, 30, 1))
	var section := P.people(s)
	var young: Array = section["youths"].filter(func(y: Dictionary) -> bool:
		return PeopleSection.age_on_jan_1(PeopleSection.find(section["persons"], "id", y["personId"]), D.now(s)) == 15)
	t.is_true(section["youths"].size() == 12 and not young.is_empty(), "controle: %d de 12 com 15 anos em 1/1" % young.size())
	t.ok(M.restore(s.capture_snapshot().value, P.registry()), "o save abre")
