extends RefCounted
## DEV-025A T02 — geração: quadro por perfil, arredondamento por instalação,
## repartição entre funções, faixas nos limites do sorteio, reserva com piso, contratos
## e dinheiro. Alvos das M1, M2, M12, M13 e M21.

const Result := preload("res://core/contracts/result.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const RivalsSection := preload("res://core/domain/rivals/rivals_section.gd")
const Generation := preload("res://core/domain/rivals/rival_generation.gd")
const RivalLedger := preload("res://core/domain/rivals/rival_ledger.gd")
const CommercialSection := preload("res://core/domain/commercial/commercial_section.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")

## Funcionários de cada equipe por perfil: Bronze, Silver e Gold (§4.4).
const STAFF := {"conservative": [13, 36, 59], "balanced": [19, 51, 82], "commercial": [19, 51, 82], "developer": [21, 56, 88],
		"innovative": [20, 57, 92], "aggressive": [23, 69, 115]}
const CATEGORIES := [R.BRONZE, R.SILVER, R.GOLD]


## Gerador que devolve os números dados, repetindo o último.
class Fixed extends RefCounted:
	var values: Array
	func _init(list: Array) -> void:
		values = list
	func next_int(_bound: int) -> Result:
		return Result.success(values[0] if values.size() == 1 else values.pop_front())


func _profile(team: Dictionary) -> String:
	return team["managementProfileId"].get_slice(":", 1)


func test_headcount_per_profile(t) -> void:
	var world := R.world()
	var staff := {}
	for p: Dictionary in world["people"]:
		staff[p["teamId"]] = staff.get(p["teamId"], 0) + 1
	var by_category := {}
	for team: Dictionary in world["teams"]:
		var at: int = CATEGORIES.find(team["categoryId"])
		t.eq(staff[team["teamId"]], STAFF[_profile(team)][at], "%s: funcionários" % team["teamId"])
		by_category[at] = by_category.get(at, 0) + staff[team["teamId"]]
	t.eq([by_category, world["people"].size(), world["drivers"].size()], [{0: 289, 1: 747, 2: 1036}, 2072, 164], "totais da §4.4")
	t.eq(world["teams"].map(func(i: Dictionary) -> String: return i["teamId"]), R.slice()["teams"].map(func(i: Dictionary) -> String: return i["id"]),
			"na ordem do catálogo")


## O arredondamento é de cada instalação (M1), e a sobra vai à primeira função.
func test_rounding_and_split(t) -> void:
	var people := P.people_slice()
	for case: Array in [["facility:research_aero", 5000], ["facility:headquarters", 5000], ["facility:garage", 7000], ["facility:factory", 8000],
			["facility:training_center", 7000], ["facility:headquarters", 10000]]:
		var seats: Dictionary = Generation.FacilityCapacity.of(people["capacity"], case[0], 3)
		var got := Generation.hired_in({"facilityId": case[0], "level": 3}, case[1], people)
		var total: int = got.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		t.eq(total, ceili((seats["staff"] + seats["engineers"]) * case[1] / 10000.0), "%s a %d: para cima" % case)
		var rest: Array = got.values().slice(1)
		t.is_true(rest.all(func(n: int) -> bool: return n == total / got.size()) and got.values()[0] == total - rest.size() * (total / got.size()),
				"%s: partes iguais, sobra na primeira" % case[0])
	t.eq(Generation.hired_in({"facilityId": "facility:warehouse", "level": 1}, 10000, people), {}, "instalação sem vagas")


func test_band_limits(t) -> void:
	var weights := [4000, 3000, 2000, 800, 200]
	for case: Array in [[0, 0], [3999, 0], [4000, 1], [6999, 1], [7000, 2], [8999, 2], [9000, 3], [9799, 3], [9800, 4], [9999, 4]]:
		t.eq(Generation.draw_weighted(weights, Fixed.new([case[0]])).value, case[1], "sorteio %d" % case[0])
	t.eq(Generation.draw_weighted([0, 3000, 7000], Fixed.new([0])).value, 1, "peso zero nunca sai")
	t.fails(Generation.draw_weighted([1], Fixed.new([9999])), Result.INVALID_STATE, "pesos que não somam 100%")


## O reserva é de uma faixa abaixo do que sorteou, com piso em iniciante (M2).
func test_reserves_are_one_band_below(t) -> void:
	var slice := R.slice()
	var asking: Dictionary = P.people_slice()["drivers"]["asking"]
	for case: Array in [[R.BRONZE, 0, "rookie", "rookie"], [R.BRONZE, 9999, "experienced", "prospect"], [R.GOLD, 9999, "exceptional", "elite"]]:
		var team := R.team(0, {"categoryId": case[0]})
		var titular := {}
		var reserve := {}
		for attempt in 3:
			var draws := RollThen.new(case[1], R.draws("reserva%d" % attempt))
			for d: Dictionary in Generation._drivers(team, slice, D.at(1, 1), draws).value:
				(titular if d["role"] == "titular" else reserve)[d["monthlyCents"]] = true
		t.eq([titular.keys(), reserve.keys()], [[asking["driver_salary_band:" + case[2]]["titular"]], [asking["driver_salary_band:" + case[3]]["reserve"]]],
				"%s, sorteio %d" % [case[0], case[1]])


## Devolve sempre `value` ao sorteio de faixa; o resto vem do gerador real.
class RollThen extends RefCounted:
	var value: int
	var inner: RefCounted
	func _init(first: int, other: RefCounted) -> void:
		value = first
		inner = other
	func next_int(bound: int) -> Result:
		return Result.success(value) if bound == 10000 else inner.next_int(bound)


func test_people_and_contracts(t) -> void:
	var world := R.world()
	var people := P.people_slice()
	var seasons := {}
	for p: Dictionary in world["people"]:
		seasons[p["endSeason"]] = seasons.get(p["endSeason"], 0) + 1
		if p["monthlyCents"] != R.PeopleSlice.reference_cents(people, p["functionId"], p["band"]) or p["role"] != "":
			t.is_true(false, "salário de referência")
	var ends := seasons.keys()
	ends.sort()
	t.eq(ends, [1, 2, 3, 4, 5], "de uma a cinco temporadas, contando a atual")
	t.is_true(seasons.values().all(func(n: int) -> bool: return n > 330 and n < 500), "espalhadas por igual: %s" % seasons)
	var roles := {}
	for d: Dictionary in world["drivers"]:
		roles.get_or_add(d["teamId"], []).append(d["role"])
	t.eq([roles.size(), roles.values().all(func(r: Array) -> bool: return r == ["titular", "titular", "reserve", "reserve"])], [41, true], "dois e dois por equipe")


## Todo centavo tem origem, a transmissão entra uma vez (M13) e nada fica agendado
## para quem não processa (M21).
func test_money(t) -> void:
	for team: Dictionary in R.world()["teams"]:
		var id: String = team["teamId"]
		t.eq(RivalLedger.total(team["ledger"]).value, team["cashCents"], "%s: caixa = razão" % id)
		var capital := RivalLedger.of_kind(team["ledger"], "investor_capital")
		t.eq([capital.size(), capital[0]["amountCents"]], [1, team["investor"]["capitalCents"]], "%s: capital no razão (M12)" % id)
		t.eq(RivalLedger.of_kind(team["ledger"], CommercialSection.BROADCAST_KIND).map(func(l: Dictionary) -> int: return l["amountCents"]),
				[R.slice()["rules"]["commercial"]["references"][team["categoryId"]]["broadcastCents"]], "%s: transmissão uma vez" % id)
		t.eq([team["commercial"]["contracts"].size(), team["commercial"]["offers"], team["commercial"]["nextBroadcastAt"], team["commercial"]["nextOffersAt"]],
				[7, [], null, null], "%s: sete espaços assinados, sem agenda" % id)
		var level: int = [1, 3, 5][CATEGORIES.find(team["categoryId"])]
		t.is_true(team["facilities"].all(func(f: Dictionary) -> bool: return f["level"] == level and team["facilityState"]["levelCosts"][f["id"]].size() == level),
				"%s: nível mínimo da categoria, um custo por nível" % id)
		t.eq(team["facilities"].size(), 7 if _profile(team) == "developer" else 6, "%s: instalações" % id)


func test_same_seed_same_world(t) -> void:
	var again: Dictionary = Generation.generate(R.slice(), R.now(D.at(1, 1)), 2, R.draws()).value
	t.eq(hash(var_to_bytes(again)), hash(var_to_bytes(R.world())), "mesma semente")
	t.is_false(Generation.generate(R.slice(), R.now(D.at(1, 1)), 2, R.draws("outra")).value["people"] == again["people"], "outra semente, outro mundo")
	var exhausted := Generation.generate(R.slice(), R.now(D.at(1, 1)), 9223372036854775000, R.draws())
	t.is_false(exhausted.is_ok, "sem IDs, nenhuma equipe")


## Sorteio próprio: com o do mercado, as rivais repetiriam os números dele (M3).
func test_own_stream(t) -> void:
	var rivals: Dictionary = RivalsSection.empty("career:lab")["rng"]
	t.eq(rivals, R.draws().capture_state(), "propósito `rivals`")
	t.is_true(rivals != MarketSection.empty("career:lab")["rng"], "outro que não o do mercado")
