extends RefCounted
## Saves SINTÉTICOS para medir salvar e carregar (DEV-026A §4.10 e §4.11). Não são
## regra nem dado de jogo e não entram no aplicativo: tools/ fica fora do pacote.
## O tamanho é o do mundo de 42 equipes da PERF-025 com a folha agregada (3,8 MB):
##   light  11.600 pessoas das 42 equipes em quatro seções, quase sem validação
##   heavy  5.000 obrigações e 13.000 lançamentos, com a validação real do `economy`
## Cada seção cabe no teto de 100.000 valores (SnapshotLimits). A carreira fica na
## véspera do nascimento das rivais (DEV-025A): as 41 reais, somadas a este mundo,
## contariam as mesmas equipes duas vezes. O mundo real é medido no T12 da DEV-025A.

const CareerComposition := preload("res://ui/composition/career_composition.gd")
const CatalogFileReader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Command := preload("res://core/contracts/command.gd")
const ModuleRegistry := preload("res://core/application/module_registry.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const ProductionModules := preload("res://ui/composition/production_modules.gd")
const Query := preload("res://core/contracts/query.gd")
const RivalsSection := preload("res://core/domain/rivals/rivals_section.gd")
const Result := preload("res://core/contracts/result.gd")

const TEAMS := 42
const PEOPLE := 11600
const SECTIONS: Array[String] = ["world_a", "world_b", "world_c", "world_d"]
const LEDGER := 13000
const OBLIGATIONS := 5000
const GIVEN: Array[String] = ["Ana", "Bruno", "Clara", "Diego", "Elisa", "Fábio", "Helena"]
const FAMILY: Array[String] = ["Almeida", "Barros", "Cardoso", "Duarte", "Esteves"]


## Os módulos do jogo e os quatro sintéticos.
static func registry() -> ModuleRegistry:
	var descriptors: Array = ProductionModules.descriptors(CatalogFileReader.open_default().value).value
	for id in SECTIONS:
		descriptors.append({"moduleId": id, "sectionVersion": 1, "sectionMigrations": {}, "validateSection": _check_section,
				"initialSection": func(_view: Dictionary) -> Result: return Result.success({"people": []}),
				"commands": {}, "queries": {}, "publishes": [], "subscribes": {}, "dependsOn": []})
	return ModuleRegistry.build(descriptors).value


## Snapshot de uma equipe criada, com o conteúdo de `kind` (light | heavy).
static func snapshot(kind: String, modules: ModuleRegistry) -> Dictionary:
	var out: Dictionary = _created(modules).capture_snapshot().value.duplicate(true)
	before_rivals(out["payload"]["state"], out["payload"]["modules"])
	if kind == "light":
		for i in SECTIONS.size():
			out["payload"]["modules"][SECTIONS[i]]["data"]["people"] = _people(i)
	else:
		_fill_books(out["payload"]["state"], out["payload"]["modules"]["economy"]["data"])
	return out


## A carreira como a de um save anterior às rivais, que nascem no dia seguinte.
static func before_rivals(state: Dictionary, modules: Dictionary) -> void:
	var people: Dictionary = modules["people"]["data"]
	var hired := {}
	for c: Dictionary in people["contracts"]:
		hired[c["personId"]] = true
	people["contracts"] = []
	people["persons"] = people["persons"].filter(func(p: Dictionary) -> bool: return not hired.has(p["id"]))
	for part: String in ["staff", "drivers"]:
		people[part] = people[part].filter(func(p: Dictionary) -> bool: return not hired.has(p["personId"]))
	modules["rivals"]["data"] = RivalsSection.for_existing(state)


static func _check_section(data: Dictionary, _view: Dictionary) -> Result:
	var ok: bool = data.size() == 1 and data.get("people") is Array and data["people"].all(func(p: Variant) -> bool:
		return p is Dictionary and p.get("id") is String and p.get("monthlyCents") is int)
	return Result.success(null) if ok else Result.failure(Result.INVALID_STATE, {"reason": "world_section_shape"})


static func _created(modules: ModuleRegistry) -> RefCounted:
	var s: RefCounted = CareerComposition.create_new("career:diagnostico-d04", 20261226, modules).value
	var o: Dictionary = s.query(Query.create("career:get_creation_options").value).value
	s.execute(Command.create("career:set_draft", {"name": "Equipe Sintética", "countryId": o["countries"][0]["id"], "primaryColor": "#1A2B3C",
			"secondaryColor": "#FFFFFF", "symbolId": o["symbols"][0]["id"], "liveryId": o["liveries"][0]["id"],
			"investorId": o["initialInvestors"][0]["id"], "researchCenterIds": []}).value)
	s.execute(Command.create("career:confirm_creation").value)
	return s


static func _people(section: int) -> Array:
	var out: Array = []
	for i in PEOPLE / SECTIONS.size():
		var n := section * PEOPLE + i
		out.append({"id": "person:%d" % (1000000 + n), "team": n % TEAMS + 1, "given": GIVEN[n % GIVEN.size()], "family": FAMILY[n % FAMILY.size()],
				"countryId": "country:br", "bornDay": -7000 - n % 9000, "monthlyCents": 400000 + n * 137 % 900000,
				"contract": {"role": "engineer", "start": 1, "end": 1 + n % 5}})
	return out


## Lançamentos de marketing de 1 centavo e folhas a vencer pedidas por um módulo sintético.
static func _fill_books(state: Dictionary, economy: Dictionary) -> void:
	var finance: Dictionary = state["finance"]
	for i in LEDGER:
		finance["ledger"].append({"entry": finance["ledger"].size() + 1, "kind": "marketing", "referenceId": state["team"]["id"], "amountCents": -1,
				"season": state["season"], "month": state["month"], "day": state["day"]})
	finance["cashCents"] -= LEDGER
	var first: int = state["nextEntitySequence"]
	state["nextEntitySequence"] += OBLIGATIONS
	for i in OBLIGATIONS:
		economy["obligations"].append({"id": "obligation:%d" % (first + i), "key": "folha:%d" % (i / 11), "installment": 1 + i % 11, "requester": SECTIONS[0],
				"kind": "salary_other", "voluntary": false, "amountCents": 400000 + i, "dueAt": {"season": 1, "month": 2 + i % 11, "day": 1, "hour": 0},
				"phase": "payroll", "stopsTurn": false, "status": Obligations.PENDING})
