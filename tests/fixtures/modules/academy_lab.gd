extends RefCounted
## FIXTURE DE TESTE (DEV-023+024) — a carreira do people_lab.gd com o centro de
## treinamento pronto, no nível 1. As vagas do nível 4 podem ser dadas ao nível 1
## para testar com quatro financiados sem esperar três obras.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const PeopleSection := preload("res://core/domain/people/people_section.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const FEE := 1500000

static var _ready: Dictionary = {}


static func registry(places: int = 4, others: Array = []) -> RefCounted:
	var slice: Dictionary = P.academy_slice().duplicate(true)
	slice["capacity"]["byLevel"][0]["youths"] = places
	return P.registry(others, true, P.Production.random_source, slice)


## 16/1, 1h, com dinheiro de sobra e o centro no nível 1. Montada uma vez por execução.
static func career(places: int = 4, others: Array = []) -> RefCounted:
	if _ready.is_empty():
		var s := P.career()
		C.go_to(s, D.at(1, 1, 1))
		E.emit(s, [["income_requested", E.charge("sponsor_income", 10000000000, "aporte")]])
		L.build(s, L.TRAINING)
		C.go_to(s, D.at(1, 16, 1))
		_ready = s.capture_snapshot().value
	return open(_ready, places, others)


static func open(snapshot: Dictionary, places: int = 4, others: Array = []) -> RefCounted:
	return M.restore(snapshot, registry(places, others)).value


static func snapshot(s: RefCounted) -> Dictionary:
	return s.capture_snapshot().value


static func section(s: RefCounted) -> Dictionary:
	return D.section(s, "academy")


static func run(s: RefCounted, name: String, payload: Dictionary) -> Result:
	return s.execute(F.cmd("academy:" + name, payload))


static func ask(s: RefCounted, name: String, params: Dictionary = {}) -> Result:
	return s.query(F.qry("academy:" + name, params))


## `priorities` são posições do catálogo.
static func fund(s: RefCounted, person_id: String, priorities: Array = [0, 1, 2]) -> Result:
	return run(s, "fund", {"personId": person_id, "priorities": ids(priorities)})


static func ids(positions: Array) -> Array:
	return positions.map(func(i: int) -> String: return P.academy_slice()["attributeIds"][i])


static func youth_ids(s: RefCounted) -> Array:
	return P.people(s)["youths"].map(func(y: Dictionary) -> String: return y["personId"])


static func youth(s: RefCounted, person_id: String) -> Dictionary:
	return PeopleSection.find(P.people(s)["youths"], "personId", person_id)


## A linha de `academy:list`, {} se a pessoa não está nela.
static func row(s: RefCounted, person_id: String) -> Dictionary:
	return PeopleSection.find(ask(s, "list").value, "personId", person_id)


## Meses das mensalidades em aberto do financiamento; `status` "" = todas.
static func fees(s: RefCounted, funding_id: String, status: String = "") -> Array:
	return s.query(F.qry("economy:obligations")).value.filter(func(o: Dictionary) -> bool:
		return o["requester"] == "academy" and o["key"] == funding_id and status in ["", o["status"]]).map(func(o: Dictionary) -> int: return o["dueAt"]["month"])


## [personId, data em que faz 18], do mais velho para o mais novo, só nesta temporada.
static func birthdays(s: RefCounted) -> Array:
	var out: Array = []
	for id: String in youth_ids(s):
		var day: int = 18 * SimDate.DAYS_PER_SEASON + PeopleSection.find(P.people(s)["persons"], "id", id)["bornDay"]
		if day < SimDate.DAYS_PER_SEASON:
			out.append([day, id])
	out.sort()
	return out.map(func(x: Array) -> Array: return [x[1], SimDate.from_day_of_season(1, x[0])])


static func day(date: Dictionary, hour: int = 1) -> Dictionary:
	return D.at(date["month"], date["day"], hour)
