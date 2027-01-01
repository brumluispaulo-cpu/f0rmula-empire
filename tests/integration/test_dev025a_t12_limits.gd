extends RefCounted
## DEV-025A T12 e T13 — tetos por seção (D04), o mundo no máximo da política das
## rivais e as metas da §4.10 com a composição de produção. Alvo da M17.

const Result := preload("res://core/contracts/result.gd")
const Limits := preload("res://core/domain/career/snapshot_limits.gd")
const FacilityCapacity := preload("res://core/domain/facilities/facility_capacity.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const T := preload("res://tests/fixtures/saves/tampered_lab.gd")

## Dia 1: 1,5 s desde que as rivais decidem nele (DEV-025B §4.14); sem decisões, era 1 s.
const LIMITS_MS := {"criar": 3000, "dia 1": 1500, "salvar": 2000, "carregar": 3000, "adulterado": 5000}
const MEMORY_MB := 600


static func _count(v: Variant) -> int:
	var total := 1
	if v is Dictionary:
		for x: Variant in v.values():
			total += _count(x)
	elif v is Array:
		for x: Variant in v:
			total += _count(x)
	return total


func test_ceiling_per_section(t) -> void:
	for case: Array in [["people", 300000], ["rivals", 300000], ["economy", 100000], ["market", 100000], ["unknown", 100000]]:
		var payload := {"state": {}, "creation": null, "modules": {case[0]: {"data": {"a": []}}}, "confirmedSequence": 0}
		var list: Array = payload["modules"][case[0]]["data"]["a"]
		list.resize(case[1] - 1)
		t.ok(Limits.check(payload), "%s: no teto" % case[0])
		list.append(null)
		t.eq(Limits.check(payload).context, {"reason": "too_many_values", "field": "snapshot.payload.modules.%s.data" % case[0]}, "%s: um acima (M17)" % case[0])


## O máximo da política (E-07), no recorte das rivais.
func maximum(payloads: Dictionary, rules: Dictionary) -> void:
	var world: Dictionary = payloads[S.RIVAL_WORLD_RULES]["items"][0]
	world["initialFacilityIds"] = ["facility:research_aero", "facility:research_body", "facility:research_power", "facility:research_hybrid"]
	world["trainingCenterProfileIds"] = world["occupancyByProfile"].map(func(o: Dictionary) -> String: return o["managementProfileId"])
	for p: Dictionary in payloads[S.INVESTOR_PROFILES]["items"]:
		for ref: Dictionary in p["categoryReferences"]:
			ref["capitalCents"] *= 100
	for category: String in rules["facilities"]["minimumLevel"]:
		rules["facilities"]["minimumLevel"][category] += 2
	rules["facilities"]["types"]["facility:warehouse"]["maxLevel"] = 10  # não tem vagas; na Gold, só vai até o 5


## Todas as rivais dois níveis acima do mínimo, com quatro centros de pesquisa e o de
## treinamento, com a ocupação de cada perfil (E-07): o mundo ainda é salvo.
func test_world_at_the_policy_maximum(t) -> void:
	var slice := R.slice_with(maximum)
	var registry := R.registry_with(slice)
	var s := M.created(registry)
	var captured: Result = s.capture_snapshot()
	t.ok(captured, "salva")
	var e: Dictionary = captured.value
	var staff: int = P.people(s)["staff"].size() - 105
	var values := [_count(T.section(e, "people")), _count(T.section(e, "rivals"))]
	print("[dev025a] mundo no máximo: %d funcionários, %d valores em people, %d em rivals" % [staff, values[0], values[1]])
	t.eq(staff, 5122, "a conta da §4.8")
	t.is_true(values[0] > 200000 and values[0] < 300000 and values[1] < 300000, "abaixo dos tetos: %s" % [values])
	t.ok(M.restore(e, registry), "e reabre")


# --- Metas da §4.10 -------------------------------------------------------------

## O melhor de três: a medida é do código, não da carga da máquina.
func _best(run: Callable) -> int:
	var best := 1 << 40
	for i in 3:
		var from := Time.get_ticks_usec()
		run.call()
		best = mini(best, (Time.get_ticks_usec() - from) / 1000)
	return best


func test_goals(t) -> void:
	var ms := {}
	var drafts := range(3).map(func(_i: int) -> RefCounted:
		var draft := M.session(R.registry())
		F.set_draft(draft, F.ready_patch(F.options(draft), 1))
		return draft)
	ms["criar"] = _best(func() -> void: F.confirm(drafts.pop_back()))
	var before := R.career()
	C.go_to(before, D.at(1, 31, 23))
	var snap: Dictionary = before.capture_snapshot().value
	var ready := range(3).map(func(_i: int) -> RefCounted: return M.restore(snap, R.registry()).value)
	ms["dia 1"] = _best(func() -> void: C.go_to(ready.pop_back(), D.at(2, 1, 1)))
	var lab := Lab.open(R.registry())
	var coordinator := Coordinator.new(lab.store)  # o caminho do jogador: captura já conferida (DEV-026A)
	coordinator.bind_new("slot:1")
	ms["salvar"] = _best(func() -> void: coordinator.save(before))
	ms["carregar"] = _best(func() -> void: lab.store.load_slot("slot:1"))
	t.ok(lab.store.load_slot("slot:1"), "gravado")
	print("[dev025a] save com 41 rivais: %.2f MB" % (FileAccess.get_file_as_bytes(lab.path(1)).size() / 1048576.0))
	lab.close()
	var full := Lab.open(R.registry())
	full.plant(1, "a", 1, _padded())
	var answers: Array = []
	ms["adulterado"] = _best(func() -> void: answers.append(full.store.load_slot("slot:1")))
	t.is_true(not answers[0].is_ok and JSON.stringify(full.store.list_slots()).contains("rival_cash_not_reconciled"), "recusado só no fim da última rival")
	full.close()
	var memory := OS.get_static_memory_peak_usage() / 1048576
	print("[dev025a] metas (ms): %s; pico de memória do processo de teste: %d MB" % [ms, memory])
	for id: String in ms:
		t.is_true(ms[id] <= LIMITS_MS[id], "%s: %d ms (meta %d)" % [id, ms[id], LIMITS_MS[id]])


## Save adulterado no limite das duas seções: histórico longo em `people`, obrigações
## em `rivals` e o caixa da última equipe errado por um centavo.
func _padded() -> Dictionary:
	var e := R.created()
	var people: Dictionary = T.section(e, "people")
	var person := P.PeopleSection.find(people["persons"], "id", people["contracts"][0]["personId"])
	var hire := P.PeopleSection.hired_entry(D.at(1, 1), R.TEAM, people["contracts"][0])
	var current: Dictionary = hire["data"]
	var history: Array = []
	for i in (299900 - _count(people)) / _count([hire, hire]):  # contratos antigos, com números crescentes, antes do atual
		var id := "staff_contract:%d" % (i + 1)
		history.append_array([hire.merged({"data": current.merged({"contractId": id}, true)}, true),
				P.PeopleSection.terminated_entry(D.at(1, 1), R.TEAM, id, 5)])
	person["history"] = history + [hire]
	var rivals: Dictionary = T.section(e, "rivals")
	var obligations: Array = rivals["teams"][40]["economy"]["obligations"]
	var model: Dictionary = obligations[-1]
	for i in (299900 - _count(rivals)) / _count(model):
		obligations.append(model.merged({"id": T.new_id(e, "obligation"), "installment": 100 + i}, true).duplicate(true))
	rivals["teams"][40]["cashCents"] += 1
	return e
