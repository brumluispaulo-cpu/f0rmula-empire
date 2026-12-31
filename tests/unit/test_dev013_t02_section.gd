extends RefCounted
## DEV-013 T02 — seção `calendar`: forma, faixas, seção inicial e composição de
## produção.

const Result := preload("res://core/contracts/result.gd")
const RivalsSection := preload("res://core/domain/rivals/rivals_section.gd")
const MarketSection := preload("res://core/domain/market/market_section.gd")
const CommercialSection := preload("res://core/domain/commercial/commercial_section.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")
const Production := preload("res://ui/composition/production_modules.gd")
const ModuleRegistry := preload("res://core/application/module_registry.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const VIEW := {"career": {}}


func _check(data: Dictionary) -> Result:
	return CalendarModule.descriptor()["validateSection"].call(data, VIEW)


func test_initial_section(t) -> void:
	var initial: Result = CalendarModule.descriptor()["initialSection"].call(VIEW)
	t.ok_value(initial, {"hour": 0, "phase": ""}, "0h, antes da primeira fase")
	t.ok(_check(initial.value), "e válida")


func test_shape_and_ranges(t) -> void:
	for hour in SimInstant.HOURS_PER_DAY:
		t.ok(_check({"hour": hour, "phase": "notice"}), "hora %d" % hour)
	for phase in SimInstant.PHASES:
		t.ok(_check({"hour": 0, "phase": phase}), "fase %s" % phase)
	# O nome vai para o save, nunca o índice (R4).
	for bad in [{}, {"hour": 0}, {"phase": ""}, {"hour": 0, "phase": "", "turnsCompleted": 0}, {"hour": 24, "phase": ""},
			{"hour": -1, "phase": ""}, {"hour": 1.0, "phase": ""}, {"hour": 0, "phase": 0}, {"hour": 0, "phase": -1},
			{"hour": 0, "phase": null}, {"hour": 0, "phase": "race_weekend"}, {"hour": 0, "phase": "outra"}]:
		t.fails(_check(bad), Result.INVALID_STATE, "recusada: %s" % [bad])


func test_production_composition(t) -> void:
	var descriptors: Array = Production.descriptors(F.reader()).value
	var built := ModuleRegistry.build(descriptors)
	t.ok(built, "lista de produção válida")
	t.eq(built.value.ids(), ["commercial", "economy", "facilities", "people", "market", "academy", "rivals", "calendar"] as Array[String], "o calendário por último")
	t.eq(CalendarModule.DEPENDS_ON, ["commercial", "economy", "facilities", "market", "academy", "rivals"] as Array[String], "módulos com vencimento")
	# §9: módulo que expõe `next_due` e não está no `dependsOn` nunca seria consultado.
	for d: Dictionary in descriptors:
		if (d["queries"] as Dictionary).has(d["moduleId"] + ":next_due"):
			t.is_true(CalendarModule.DEPENDS_ON.has(d["moduleId"]), "%s no dependsOn do calendar" % d["moduleId"])
	var s = Composition.create_new("career:producao", F.SEED).value
	t.eq(s.capture_snapshot().value["payload"]["modules"], {"calendar": {"sectionVersion": 1, "data": {"hour": 0, "phase": ""}},
			"commercial": {"sectionVersion": 1, "data": CommercialSection.empty()},
			"economy": {"sectionVersion": 2, "data": {"obligations": [], "overdueSince": null, "noticeAt": null,
					"loans": [], "nextMilestoneAt": null}},
			"facilities": {"sectionVersion": 1, "data": {"levelCosts": {}, "works": [], "maintenanceFrom": null}},
			"people": {"sectionVersion": 4, "data": {"persons": [], "staff": [], "drivers": [], "youths": [], "contracts": []}},
			"market": {"sectionVersion": 3, "data": MarketSection.empty("career:producao")},
			"academy": {"sectionVersion": 1, "data": {"fundings": [], "lastEvolutionAt": null, "nextEvolutionAt": {"season": 1, "month": 1, "day": 1},
					"filter": {"minimums": []}, "watchlist": []}},
			"rivals": {"sectionVersion": 1, "data": RivalsSection.empty("career:producao")}},
			"carreira nova de produção")
