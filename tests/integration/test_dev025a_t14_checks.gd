extends RefCounted
## DEV-025A T14 — a separação das conferências (REFAC-025-01, §6.2): nas seções do
## jogador, a mesma resposta das cópias congeladas da `main`, campo a campo; e a
## conciliação da rival, mês a mês. Alvos das M30 e M31.

const Result := preload("res://core/contracts/result.gd")
const Commercial := preload("res://core/domain/commercial/commercial_section.gd")
const Facilities := preload("res://core/domain/facilities/facilities_section.gd")
const OldCommercial := preload("res://tests/fixtures/core_dev025a/commercial_section.gd")
const OldFacilities := preload("res://tests/fixtures/core_dev025a/facilities_section.gd")
const Section := preload("res://core/domain/rivals/rivals_section.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")


## Jogador em 20/3: três patrocínios com parcelas recebidas, uma obra entregue, uma
## em andamento, uma cancelada e um nível vendido.
func _player() -> RefCounted:
	var s := P.career([L.AERO, "facility:research_power"])
	C.go_to(s, D.at(1, 1, 1))
	for slot in ["sponsor_slot:main", "sponsor_slot:front_wing", "sponsor_slot:rear_wing"]:
		C.accept(s, C.offer(s, slot)["id"])
	L.upgrade(s, L.AERO)
	C.go_to(s, D.at(3, 1, 1))
	L.sell(s, "facility:research_power")
	L.upgrade(s, L.AERO)
	L.cancel(s, L.section(s)["works"][0]["id"])
	L.upgrade(s, L.AERO)
	C.go_to(s, D.at(3, 20))
	return s


## Cada alteração de um campo só: [[caminho, valor trocado, seção]].
func _variants(section: Variant, path: String = "") -> Array:
	var out: Array = []
	if section is Dictionary:
		for key: Variant in section:
			for v: Array in _variants(section[key], "%s/%s" % [path, key]):
				out.append([v[0], _with(section, key, v[1])])
			var without: Dictionary = section.duplicate()
			without.erase(key)
			out.append([path + "/-" + str(key), without])
		out.append([path + "/+", section.merged({"extra": 1})])
	elif section is Array:
		for i in section.size():
			for v: Array in _variants(section[i], "%s/%d" % [path, i]):
				out.append([v[0], _with(section, i, v[1])])
			var without: Array = section.duplicate()
			without.remove_at(i)
			out.append(["%s/-%d" % [path, i], without])
		if not section.is_empty():
			out.append([path + "/x2", section + [section[-1]]])
			var turned: Array = section.duplicate()
			turned.reverse()
			out.append([path + "/rev", turned])
	elif section is int:
		out.append_array([section + 1, section - 1, 0, -section, float(section), 9223372036854775807].map(func(v: Variant) -> Array: return [path, v]))
	else:
		out.append_array([[path, null], [path, "x"], [path, D.at(4, 1)], [path, 1]])
	return out


static func _with(box: Variant, key: Variant, value: Variant) -> Variant:
	var copy: Variant = box.duplicate()
	copy[key] = value
	return copy


func test_player_sections_answer_as_before(t) -> void:
	var s := _player()
	var e: Dictionary = s.capture_snapshot().value
	var state := T.state(e)
	var today: Dictionary = SimDate.of(state).value
	var ledger: Array = state["finance"]["ledger"]
	var slots: Array = R.slice()["rules"]["commercial"]["slots"].map(func(x: Dictionary) -> String: return x["id"])
	var works: Array = T.section(e, "facilities")["works"]
	t.eq([T.section(e, "commercial")["contracts"].size(), works.size(), L.entries(s, "facility_sale").size()], [3, 1, 1], "cenário")
	var seen := {}
	var differs: Array = []
	var cases := 0
	for v: Array in [["", T.section(e, "commercial")]] + _variants(T.section(e, "commercial")):
		cases += 1
		var before: Array = _said(OldCommercial.check(v[1], today, state["nextEntitySequence"], ledger, slots))
		var after: Array = _said(Commercial.check(v[1], today, state["nextEntitySequence"], ledger, slots))
		seen[before[1]] = true
		if before != after:
			differs.append([v[0], before, after])
		elif before[0] == "ok" and _said(OldCommercial.check_income(v[1], ledger)) != _said(Commercial.check_income(v[1], ledger)):
			differs.append([v[0], "check_income"])
	for v: Array in [["", T.section(e, "facilities")]] + _variants(T.section(e, "facilities")):
		cases += 1
		var before: Array = _said(OldFacilities.check(v[1], state, L.slice()))
		var after: Array = _said(Facilities.check(v[1], state, L.slice()))
		seen[before[1]] = true
		if before != after:
			differs.append([v[0], before, after])
	t.eq(differs, [], "a mesma resposta em %d adulterações" % cases)
	t.is_true(cases > 500 and seen.size() >= 8, "%d casos, %d respostas distintas" % [cases, seen.size()])


static func _said(r: Result) -> Array:
	return ["ok" if r.is_ok else r.code, r.context]


## Nascidas em meses diferentes, a conta fecha em cada dia 1 e no dia seguinte até
## dezembro; e o preço do catálogo mudado depois não recusa o save.
func test_rivals_reconcile_month_by_month(t) -> void:
	var old := M.created(R.without_rivals())
	for born: Dictionary in [D.at(1, 1), D.at(5, 17), D.at(12, 1)]:
		var s := R.career()
		if not SimDate.equals(born, D.at(1, 1)):
			C.go_to(old, D.at(born["month"], born["day"]) if born["day"] > 1 else D.at(born["month"] - 1, 30))
			s = M.restore(R.before_rivals(old.capture_snapshot().value), R.registry()).value
			D.turn(s)
		var first: int = F.state(s)["month"]
		for month in range(first + 1, 13):
			for day in [1, 2]:
				C.go_to(s, D.at(month, day, 1))
				var state := F.state(s)
				var r := Section.check(R.section(s), state, R.slice())
				if not r.is_ok:
					t.ok(r, "nascida em %s, %d/%d" % [born, day, month])
		t.eq(R.section(s)["teams"].size(), 41, "nascida no mês %d, conferida até dezembro" % born["month"])
		var dearer := R.slice_with(func(_p: Dictionary, rules: Dictionary) -> void:
			for type: Dictionary in rules["facilities"]["types"].values():
				type["buildCents"] *= 2)
		t.ok(Section.check(R.section(s), F.state(s), dearer), "preço novo de instalação: o save continua válido")
