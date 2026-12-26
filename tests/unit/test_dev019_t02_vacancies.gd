extends RefCounted
## DEV-019 T02 — vagas por função e nível, compartilhadas (§4.3). Alvo da M2.

const Int64 := preload("res://core/domain/values/int64.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const Vacancies := preload("res://core/domain/people/staff_vacancies.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")


func _seats(levels: Dictionary, employed: Dictionary = {}) -> Dictionary:
	var out := {}
	var facilities: Array = levels.keys().map(func(id: String) -> Dictionary: return {"id": "x", "facilityId": id, "level": levels[id], "costCents": 0})
	for g: Dictionary in Vacancies.summary(P.people_slice(), facilities, employed):
		out[g["groupId"]] = [g["capacity"], g["occupied"], g["free"]]
	return out


func test_every_group_and_level(t) -> void:
	for level in range(1, 11):
		var got := _seats({L.HEADQUARTERS: level, P.FACTORY: level, P.GARAGE: level, L.TRAINING: level, L.AERO: level, "facility:warehouse": 5})
		t.eq(got.values().map(func(g: Array) -> int: return g[0]), [5 * level, 3 * level, 6 * level, 4 * level, mini(2 * level, 8)], "nível %d" % level)
	t.eq(_seats({}).values(), [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]], "sem instalação, sem vaga")


func test_research_centers_add_up(t) -> void:
	t.eq(_seats({L.RESEARCH[0]: 1, L.RESEARCH[1]: 2, L.RESEARCH[6]: 10}, {P.ENGINEER: 7})[Vacancies.RESEARCH], [65, 7, 58], "soma dos centros, em qualquer nível")
	t.eq(_seats({"facility:wind_tunnel": 3, "facility:supercomputer": 3})[Vacancies.RESEARCH], [0, 0, 0], "só centros de pesquisa")


## M2: as duas funções ocupam as mesmas vagas.
func test_shared_seats(t) -> void:
	var got := _seats({P.GARAGE: 1, L.HEADQUARTERS: 1}, {P.MECHANIC: 4, P.RACE_ENGINEER: 1, P.ADMINISTRATIVE: 3, P.COMMERCIAL: 1})
	t.eq([got[P.GARAGE], got[L.HEADQUARTERS]], [[6, 5, 1], [4, 4, 0]], "garagem e sede")
	var over := Vacancies.summary(P.people_slice(), [{"facilityId": P.GARAGE, "level": 1}], {P.MECHANIC: 4, P.RACE_ENGINEER: 3})
	t.eq([Vacancies.fits(over), over[2]["free"]], [false, 0], "quatro mais três não cabem em seis")
	t.is_true(Vacancies.fits(Vacancies.summary(P.people_slice(), [{"facilityId": P.GARAGE, "level": 1}], {P.MECHANIC: 3, P.RACE_ENGINEER: 3})), "seis cabem")


## A mesma regra de `facilities:capacity` (R3), na carreira.
func test_same_rule_as_the_facilities_query(t) -> void:
	var s := P.career([L.AERO, L.RESEARCH[1]])
	var by_facility := {}
	for f: Dictionary in L.ask(s, "capacity").value:
		by_facility[f["facilityId"]] = f
	for g: Dictionary in P.ask(s, "people:capacity").value:
		var expected: int = by_facility[L.AERO]["engineers"] + by_facility[L.RESEARCH[1]]["engineers"] if g["groupId"] == Vacancies.RESEARCH \
				else by_facility.get(g["groupId"], {"staff": 0})["staff"]
		t.eq([g["capacity"], g["occupied"], g["free"]], [expected, 0, expected], g["groupId"])


## O caminho curto da leitura de IDs dá o mesmo que a leitura canônica.
func test_entity_number(t) -> void:
	for digits: String in ["1", "105", "0", "01", "-1", "+1", "", " 1", "1 ", "1a", "a", "1.0", "1e3", "999999999999999999", "1000000000000000000", "9223372036854775807",
			"9223372036854775808", "99999999999999999999999", "٣"]:
		var parsed := Int64.parse_canonical_string(digits)
		t.eq(Allocator.entity_number("person:" + digits, "person"), parsed.value if parsed.is_ok and parsed.value > 0 else 0, "person:" + digits)
	t.eq([Allocator.entity_number("driver:5", "person"), Allocator.entity_number("person:5", "driver"), Allocator.entity_number(5, "person")], [0, 0, 0], "outro namespace ou tipo")
