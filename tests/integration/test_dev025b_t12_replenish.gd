extends RefCounted
## DEV-025B T12 — a reposição do dia 1: quanto entra em cada faixa, uma vez só, depois
## da revisão e das respostas. Alvos das M19, M43 e M44.

const Replenish := preload("res://core/domain/market/market_replenish.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")


static func _full() -> Dictionary:
	var out := {"": {}}
	for id: String in P.FUNCTIONS:
		out[id] = {1: 3, 2: 3, 3: 3, 4: 3, 5: 3}
	for b: Dictionary in P.market_slice()["drivers"]["bands"]:
		out[""][b["bandId"]] = 6
	return out


static func _entered(free: Dictionary) -> Array:
	var made: Dictionary = Replenish.generate(P.market_slice(), free, D.at(2, 1), P.stream()).value
	return [made["people"].map(func(p: Dictionary) -> Array: return [p["functionId"], p["band"]]), made["drivers"].map(func(p: Dictionary) -> String: return p["band"])]


## Nada a repor; faixa vazia; faixa cheia por rescisões com o total no limite (M43).
func test_bands(t) -> void:
	t.eq(_entered(_full()), [[], []], "nada a repor")
	var free := _full()
	free[P.MECHANIC][2] = 0
	free[""]["driver_salary_band:elite"] = 4
	t.eq(_entered(free), [[[P.MECHANIC, 2], [P.MECHANIC, 2], [P.MECHANIC, 2]], ["driver_salary_band:elite", "driver_salary_band:elite"]], "completa as faixas")
	free[P.MECHANIC][5] = 5
	free[""]["driver_salary_band:rookie"] = 7
	t.eq(_entered(free), [[[P.MECHANIC, 2]], ["driver_salary_band:elite"]], "até 15 por função e 30 pilotos")
	free[P.MECHANIC][5] = 6
	t.eq(_entered(free)[0], [], "no total, ninguém entra, mesmo com uma faixa vazia")
	t.eq([_entered({})[0].size(), _entered({})[1].size()], [105, 30], "mercado vazio: o tamanho inicial")
	t.eq(Replenish.count_free([V.staff(1, P.MECHANIC, 2, 1), V.staff(2, P.MECHANIC, 2, 1)], [], {"person:2": true}), {P.MECHANIC: {2: 1}}, "quem acabou de aceitar não conta")


## Uma vez por mês, também salvando antes e depois dela (M44), e com uma resposta no
## mesmo instante.
func test_once_a_month(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 31, 5))
	P.propose(s, P.MECHANIC)
	for hour in 2:
		s = M.restore(s.capture_snapshot().value, P.registry()).value
		C.go_to(s, D.at(2, 1, hour))
	t.eq([P.ask(s, "market:list").value.size(), P.people(s)["persons"].size()], [105, 148], "quem aceitou às 0h já foi reposto")
	t.eq(P.market(s)["nextReplenishAt"], D.at(3, 1), "a próxima")
	s = M.restore(s.capture_snapshot().value, P.registry()).value
	C.go_to(s, D.at(2, 28, 23))
	t.eq(P.people(s)["persons"].size(), 148, "uma vez só no mês")
	C.go_to(s, D.at(3, 1, 1))
	P.hire_driver(s, P.TITULAR)
	C.go_to(s, D.at(3, 31, 23))
	t.eq([P.drivers(s).size(), P.ask(s, "market:list").value.size()], [29, 105], "contratado em 2/3, depois da reposição: entra em abril")
	C.go_to(s, D.at(4, 1, 1))
	t.eq([P.drivers(s).size(), P.market(s)["nextReplenishAt"]], [30, D.at(5, 1)], "em abril")


func test_until_december(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(12, 1, 1))
	t.eq([P.market(s)["nextReplenishAt"], P.ask(s, "market:next_due").value], [null, null], "depois de 1/12 não há próxima")
	t.ok(M.restore(s.capture_snapshot().value, P.registry()), "e o save abre")


## Em 1/3 a revisão vem antes: quem entra no dia 1 só é disputado no mês seguinte (M19).
func test_after_the_review(t) -> void:
	var log: Array = []
	var s: RefCounted = M.restore(R.created(), V.spying(log)).value
	C.go_to(s, D.at(2, 2))
	var wanted: Dictionary = P.available(s, P.MECHANIC)[0]
	t.ok(P.offer(s, wanted["personId"], wanted["askingMonthlyCents"] * 2), "abre uma vaga na lista")
	C.go_to(s, D.at(2, 28, 5))
	var known: int = P.people(s)["persons"].size()
	log.clear()
	C.go_to(s, D.at(3, 1, 1))
	t.eq(log.map(func(l: Array) -> String: return l[1]).filter(func(type: String) -> bool: return type in ["rivals.offers_requested", "market.people_replenished"]),
			["rivals.offers_requested", "market.people_replenished"], "propostas antes da reposição")
	var born: Array = P.people(s)["persons"].slice(known).map(func(p: Dictionary) -> String: return p["id"])
	t.is_true(not born.is_empty(), "controle: gente nova em 1/3")
	t.is_false(P.market(s)["offers"].any(func(o: Dictionary) -> bool: return born.has(o["personId"])), "nenhuma proposta a quem entrou agora")
