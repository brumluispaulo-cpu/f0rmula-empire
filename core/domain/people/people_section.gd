extends RefCounted
## Seção `people` do save (DEV-019 §4.1, DEV-022 §4.1, DEV-023 §4.1, DEV-025A §4.3, DEV-025B §4.13): forma, ordem e coerência. Puro.
##
## {persons: [...], staff: [...], drivers: [...], youths: [...], contracts: [...]}.
## Toda pessoa existe uma vez só, livre ou contratada, e é funcionário, piloto ou
## jovem, nunca dois deles (C5, B1); livre = sem contrato (B2). Listas em ordem
## crescente do número do ID (as dos papéis, do número da pessoa).
##   person    {id, name: {given, family}, bornDay, countryId, history: [{at, kind, data}]}
##   staff     {personId, functionId, departmentId, band: 1-5, attributes}
##   driver    {personId, band: ID da faixa salarial, values, potentials, valueOffsets,
##             potentialOffsets, progress, gainsThisSeason, reserved}; listas na ordem de
##             `driver_attributes`; `progress` em unidades de evolution.gd
##   youth     o mesmo, sem `band` nem `reserved`, e com `rivalFunderId`: a rival que o
##             financia, null até o segundo PR da DEV-025B; nunca tem contrato nem histórico
##   contract  {id, teamId, personId, functionId, role, monthlyCents, startDate, endSeason};
##             funcionário tem `functionId` e `role` "", piloto o contrário; `teamId` é a
##             equipe do jogador ou uma rival do catálogo
## Valor interno, potencial e desvios nunca saem daqui: ver driver_estimate.gd.

const Result := preload("res://core/contracts/result.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const PeopleSlice := preload("res://core/domain/people/people_slice.gd")
const DriverEstimate := preload("res://core/domain/people/driver_estimate.gd")
const Roster := preload("res://core/domain/people/driver_roster.gd")
const StaffVacancies := preload("res://core/domain/people/staff_vacancies.gd")
const Evolution := preload("res://core/domain/drivers/evolution.gd")

const PERSON := "person"
const CONTRACT := "staff_contract"
const SALARY_KINDS: Array[String] = ["salary_capped", "salary_driver", "salary_other"]
const HIRED := "hired"
const TERMINATED := "terminated"
const TRANSFERRED := "transferred"
const DAYS_PER_YEAR := 365
## H1: reservados e bloqueados até a 0.3.0. Nenhuma consulta mostra valor.
const BLOCKED_ATTRIBUTES := {"status": "blocked", "blockedBy": ["V2-B09"]}
## Estados do piloto ainda sem regra (DEV-022 §2): vazios até a entrega que os usar.
const RESERVED := {"circuitExperience": {}, "adaptation": null, "setupKnowledge": null, "fatigue": null}
const PERSON_KEYS := {"id": TYPE_STRING, "name": TYPE_DICTIONARY, "bornDay": TYPE_INT, "countryId": TYPE_STRING, "history": TYPE_ARRAY}
const NAME_KEYS := {"given": TYPE_STRING, "family": TYPE_STRING}
const STAFF_KEYS := {"personId": TYPE_STRING, "functionId": TYPE_STRING, "departmentId": TYPE_STRING, "band": TYPE_INT,
		"attributes": TYPE_DICTIONARY}
const YOUTH_KEYS := {"personId": TYPE_STRING, "values": TYPE_ARRAY, "potentials": TYPE_ARRAY, "valueOffsets": TYPE_ARRAY,
		"potentialOffsets": TYPE_ARRAY, "progress": TYPE_ARRAY, "gainsThisSeason": TYPE_ARRAY}
const DRIVER_KEYS := {"personId": TYPE_STRING, "band": TYPE_STRING, "values": TYPE_ARRAY, "potentials": TYPE_ARRAY,
		"valueOffsets": TYPE_ARRAY, "potentialOffsets": TYPE_ARRAY, "progress": TYPE_ARRAY, "gainsThisSeason": TYPE_ARRAY, "reserved": TYPE_DICTIONARY}
const CONTRACT_KEYS := {"id": TYPE_STRING, "teamId": TYPE_STRING, "personId": TYPE_STRING, "functionId": TYPE_STRING, "role": TYPE_STRING, "monthlyCents": TYPE_INT,
		"startDate": TYPE_DICTIONARY, "endSeason": TYPE_INT}
const KEYS := {"persons": TYPE_ARRAY, "staff": TYPE_ARRAY, "drivers": TYPE_ARRAY, "youths": TYPE_ARRAY,
		"contracts": TYPE_ARRAY}
const _ENTRY_KEYS := {"at": TYPE_DICTIONARY, "kind": TYPE_STRING, "data": TYPE_DICTIONARY}
const _HIRED_KEYS := {"teamId": TYPE_STRING, "contractId": TYPE_STRING, "monthlyCents": TYPE_INT, "endSeason": TYPE_INT}
const _TERMINATED_KEYS := {"teamId": TYPE_STRING, "contractId": TYPE_STRING, "penaltyCents": TYPE_INT}
const _TRANSFERRED_KEYS := {"teamId": TYPE_STRING, "toTeamId": TYPE_STRING, "contractId": TYPE_STRING, "feeCents": TYPE_INT}
## Só do jovem: sai quando ele assina.
const FUNDER := "rivalFunderId"


static func empty() -> Dictionary:
	return {"persons": [], "staff": [], "drivers": [], "youths": [], "contracts": []}


## Seção da DEV-019, sem pilotos: os contratos ganham `role` vazio (S1). Dado
## malformado segue adiante e é recusado na validação.
static func migrate_v1(data: Dictionary) -> Dictionary:
	var next := data.merged({"drivers": []})
	if typeof(data.get("contracts")) == TYPE_ARRAY:
		next["contracts"] = data["contracts"].map(func(c: Variant) -> Variant: return c.merged({"role": ""}) if typeof(c) == TYPE_DICTIONARY else c)
	return next


## Seção da DEV-021+022, sem jovens nem evolução: os pilotos começam do zero (C9).
## Os jovens chegam depois, pelo `market`.
static func migrate_v2(data: Dictionary) -> Dictionary:
	var next := data.merged({"youths": []})
	if typeof(data.get("drivers")) == TYPE_ARRAY:
		next["drivers"] = data["drivers"].map(func(d: Variant) -> Variant: return d.merged(no_evolution(d["values"].size())) \
				if typeof(d) == TYPE_DICTIONARY and typeof(d.get("values")) == TYPE_ARRAY else d)
	return next


## Seção da DEV-023+024, de uma equipe só: o contrato ganha a equipe que o
## histórico da pessoa diz ter contratado (DEV-025A §4.3).
static func migrate_v3(data: Dictionary) -> Dictionary:
	if typeof(data.get("contracts")) != TYPE_ARRAY or typeof(data.get("persons")) != TYPE_ARRAY:
		return data
	var team_of := {}
	for p: Variant in data["persons"]:
		if typeof(p) == TYPE_DICTIONARY and typeof(p.get("history")) == TYPE_ARRAY:
			for entry: Variant in p["history"]:
				if typeof(entry) == TYPE_DICTIONARY and entry.get("kind") is String and entry["kind"] == HIRED \
						and typeof(entry.get("data")) == TYPE_DICTIONARY and entry["data"].has("teamId"):
					team_of[p.get("id")] = entry["data"]["teamId"]
	return data.merged({"contracts": data["contracts"].map(func(c: Variant) -> Variant:
		return c.merged({"teamId": team_of[c.get("personId")]}) if typeof(c) == TYPE_DICTIONARY and team_of.has(c.get("personId")) else c)}, true)


## Seção da DEV-025A: nenhum jovem é financiado por rival (DEV-025B §4.13).
static func migrate_v4(data: Dictionary) -> Dictionary:
	if typeof(data.get("youths")) != TYPE_ARRAY:
		return data
	return data.merged({"youths": data["youths"].map(func(y: Variant) -> Variant:
		return y.merged({FUNDER: null}) if typeof(y) == TYPE_DICTIONARY else y)}, true)


## `progress` e `gainsThisSeason` de quem nunca treinou.
static func no_evolution(attributes: int) -> Dictionary:
	var zeros: Array = []
	zeros.resize(attributes)
	zeros.fill(0)
	return {"progress": zeros, "gainsThisSeason": zeros.duplicate()}


## Anos completos em 1/1 da temporada de `today`: a idade do limite anual (LAC-10).
static func age_on_jan_1(person: Dictionary, today: Dictionary) -> int:
	return age(person, {"season": today["season"], "month": 1, "day": 1})


## Anos completos em `today`.
static func age(person: Dictionary, today: Dictionary) -> int:
	return (SimDate.days_from_origin(today) - person["bornDay"]) / DAYS_PER_YEAR


## Os contratos da equipe, na ordem da seção.
static func contracts_of(section: Dictionary, team_id: String) -> Array:
	return section["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == team_id)


## {functionId: quantos funcionários} entre os `contracts` de uma equipe.
static func employed(contracts: Array) -> Dictionary:
	var out := {}
	for c: Dictionary in contracts:
		if c["role"] == "":
			out[c["functionId"]] = out.get(c["functionId"], 0) + 1
	return out


## Item da lista com `id_field` = `id`; {} se não há.
static func find(items: Array, id_field: String, id: String) -> Dictionary:
	for item: Dictionary in items:
		if item[id_field] == id:
			return item
	return {}


## Registro do histórico de uma contratação.
static func hired_entry(at: Dictionary, team_id: String, contract: Dictionary) -> Dictionary:
	var data := {"teamId": team_id, "contractId": contract["id"], "monthlyCents": contract["monthlyCents"], "endSeason": contract["endSeason"]}
	data.merge({"role": contract["role"]} if contract["role"] != "" else {"functionId": contract["functionId"]})
	return {"at": at.duplicate(), "kind": HIRED, "data": data}


static func terminated_entry(at: Dictionary, team_id: String, contract_id: String, penalty: int) -> Dictionary:
	return {"at": at.duplicate(), "kind": TERMINATED, "data": {"teamId": team_id, "contractId": contract_id, "penaltyCents": penalty}}


static func transferred_entry(at: Dictionary, from_id: String, to_id: String, contract_id: String, fee: int) -> Dictionary:
	return {"at": at.duplicate(), "kind": TRANSFERRED, "data": {"teamId": from_id, "toTeamId": to_id, "contractId": contract_id, "feeCents": fee}}


## `career` é o estado-base, com a equipe criada. As vagas das rivais são conferidas
## por `rivals`, que tem as instalações delas.
static func check(data: Dictionary, career: Dictionary, slice: Dictionary) -> Result:
	if not _has_types(data, KEYS):
		return _bad("people_section_shape")
	var today: Dictionary = SimDate.of(career).value
	var next: int = career["nextEntitySequence"]
	var reason := _persons_problem(data["persons"], today, next, slice)
	if reason.is_empty():
		reason = _roles_problem(data, today, slice)
	if reason.is_empty():
		reason = _contracts_problem(data, today, next, slice)
	var category_of: Dictionary = slice["rivalCategories"].merged({career["team"]["id"]: career["categoryId"]}, true)
	if reason.is_empty():
		reason = _history_problem(data, category_of, today, next, slice)
	if reason.is_empty():
		reason = _teams_problem(data["contracts"], career, category_of, slice)
	return Result.success(null) if reason.is_empty() else _bad(reason)


## A mesma seção já aprovada (`approved`, PERF-025) continua válida com a base de
## hoje? Só quando nada do que ela lê da base mudou para pior: a mesma equipe, com as
## mesmas instalações, na mesma temporada, sem voltar no tempo nem nos números de ID, e
## ninguém passou da idade máxima. false = conferir tudo.
static func still_valid(data: Dictionary, career: Dictionary, approved: Variant) -> bool:
	if approved == null or not is_same(approved["section"], data):
		return false
	var before: Dictionary = approved["career"]
	if before["team"] == null or before["team"]["id"] != career["team"]["id"] or before["categoryId"] != career["categoryId"] \
			or before["season"] != career["season"] or before["nextEntitySequence"] > career["nextEntitySequence"] or before["facilities"] != career["facilities"]:
		return false
	var today: Dictionary = SimDate.of(career).value
	if SimDate.is_before(today, SimDate.of(before).value):
		return false
	var oldest := SimDate.days_from_origin(today) - CatalogSchema.MAX_AGE * DAYS_PER_YEAR
	return data["persons"].all(func(p: Dictionary) -> bool: return p["bornDay"] >= oldest)


## Vagas da equipe do jogador e elenco de cada equipe, na categoria dela.
static func _teams_problem(contracts: Array, career: Dictionary, category_of: Dictionary, slice: Dictionary) -> String:
	var by_team := {}
	for c: Dictionary in contracts:
		by_team.get_or_add(c["teamId"], []).append(c)
	if not StaffVacancies.fits(StaffVacancies.summary(slice, career["facilities"], employed(by_team.get(career["team"]["id"], [])))):
		return "staff_above_capacity"
	for id: String in by_team:
		if not Roster.fits(slice, category_of[id], by_team[id]):
			return "drivers_above_roster"
	return ""


## Todo contrato da equipe do jogador tem salário lançado no razão ou obrigação
## pedida por `requester`. As rivais pagam por classe: a conta é de `rivals`.
static func check_salaries(data: Dictionary, team_id: String, ledger: Array, obligations: Array, requester: String) -> Result:
	var paid := {}
	for entry: Dictionary in ledger:
		if SALARY_KINDS.has(entry["kind"]):
			paid[entry["referenceId"]] = true
	for o: Dictionary in obligations:
		if o["requester"] == requester and SALARY_KINDS.has(o["kind"]):
			paid[o["key"]] = true
	for c: Dictionary in contracts_of(data, team_id):
		if not paid.has(c["id"]):
			return _bad("contract_without_salary")
	return Result.success(null)


static func _persons_problem(persons: Array, today: Dictionary, next_entity: int, slice: Dictionary) -> String:
	var last := 0
	var now := SimDate.days_from_origin(today)
	for p: Variant in persons:
		if not _has_types(p, PERSON_KEYS) or not _has_types(p["name"], NAME_KEYS):
			return "person_shape"
		var number := Allocator.entity_number(p["id"], PERSON)
		if number <= last or number >= next_entity:
			return "person_id_invalid"  # repetida, fora de ordem ou nunca alocada
		last = number
		if CatalogSchema.check_name(p["name"]["given"]) != "" or CatalogSchema.check_name(p["name"]["family"]) != "":
			return "person_name_invalid"
		if p["bornDay"] > now or p["bornDay"] < now - CatalogSchema.MAX_AGE * DAYS_PER_YEAR:
			return "person_birth_invalid"
		if not slice["countryIds"].has(p["countryId"]):
			return "person_country_unknown"
	return ""


## Toda pessoa tem um registro, em `staff`, `drivers` ou `youths`, na mesma ordem.
static func _roles_problem(data: Dictionary, today: Dictionary, slice: Dictionary) -> String:
	var staff: Array = data["staff"]
	var drivers: Array = data["drivers"]
	var youths: Array = data["youths"]
	if staff.size() + drivers.size() + youths.size() != data["persons"].size():
		return "staff_person_mismatch"
	var s := 0
	var d := 0
	var y := 0
	for p: Dictionary in data["persons"]:
		if s < staff.size() and _is_of(staff[s], p):
			var reason := _staff_problem(staff[s], slice)
			if not reason.is_empty():
				return reason
			s += 1
		elif d < drivers.size() and _is_of(drivers[d], p):
			var reason := _driver_problem(drivers[d], age_on_jan_1(p, today), slice["drivers"])
			if not reason.is_empty():
				return reason
			d += 1
		elif y < youths.size() and _is_of(youths[y], p):
			var reason := _youth_problem(youths[y], p, today, slice["drivers"])
			if not reason.is_empty():
				return reason
			y += 1
		else:
			return "staff_person_mismatch"  # sem registro, com dois ou fora de ordem
	return ""


static func _is_of(record: Variant, person: Dictionary) -> bool:
	return typeof(record) == TYPE_DICTIONARY and typeof(record.get("personId")) == TYPE_STRING and record["personId"] == person["id"]


static func _staff_problem(s: Dictionary, slice: Dictionary) -> String:
	if not _has_types(s, STAFF_KEYS):
		return "staff_shape"
	if not slice["functions"].has(s["functionId"]) or s["departmentId"] != slice["functions"][s["functionId"]]["departmentId"]:
		return "staff_function_invalid"
	if s["band"] < 1 or s["band"] > PeopleSlice.BANDS:
		return "staff_band_invalid"
	return "" if s["attributes"] == BLOCKED_ATTRIBUTES else "staff_attributes_blocked"


## `rules` é o `drivers` do recorte.
static func _driver_problem(d: Dictionary, age_then: int, rules: Dictionary) -> String:
	if not _has_types(d, DRIVER_KEYS):
		return "driver_shape"
	if not rules["asking"].has(d["band"]):
		return "driver_band_invalid"
	var problem := _attributes_problem(d, age_then, rules)
	if not problem.is_empty():
		return problem
	return "" if d["reserved"] == RESERVED else "driver_reserved_state"


## O jovem deixa a academia na virada em que chega a 24 anos (LAC-16): dentro da
## temporada vale a idade de 1/1.
static func _youth_problem(youth: Dictionary, person: Dictionary, today: Dictionary, rules: Dictionary) -> String:
	if not youth.has(FUNDER) or not _has_types(_without_funder(youth), YOUTH_KEYS):
		return "driver_shape"
	if youth[FUNDER] != null:
		return "youth_funder_not_supported"
	if age(person, today) < rules["youth"]["minAge"] or age_on_jan_1(person, today) > rules["youth"]["maxAge"]:
		return "youth_age_invalid"
	if not person["history"].is_empty():
		return "person_history_invalid"
	return _attributes_problem(youth, age_on_jan_1(person, today), rules)


static func _without_funder(youth: Dictionary) -> Dictionary:
	var out := youth.duplicate()
	out.erase(FUNDER)
	return out


## `progress` nunca chega a um ponto, e é zero em quem já não pode subir.
static func _attributes_problem(d: Dictionary, age_then: int, rules: Dictionary) -> String:
	for key: String in ["values", "potentials", "valueOffsets", "potentialOffsets", "progress", "gainsThisSeason"]:
		var list: Array = d[key]
		if list.size() != rules["attributeIds"].size() or list.any(func(v: Variant) -> bool: return typeof(v) != TYPE_INT):
			return "driver_shape"
	for i in d["values"].size():
		if d["values"][i] < DriverEstimate.LOWEST or d["values"][i] > d["potentials"][i] or d["potentials"][i] > DriverEstimate.HIGHEST:
			return "driver_attribute_invalid"
		if absi(d["valueOffsets"][i]) > rules["uncertainty"] or absi(d["potentialOffsets"][i]) > rules["uncertainty"]:
			return "driver_offset_invalid"
	var limit := Evolution.annual_limit(rules["development"], age_then)
	for i in d["values"].size():
		var gained: int = d["gainsThisSeason"][i]
		var stopped: bool = gained == limit or d["values"][i] == d["potentials"][i]
		if gained < 0 or gained > limit or d["progress"][i] < 0 or d["progress"][i] >= (1 if stopped else Evolution.UNIT):
			return "driver_progress_invalid"
	return ""


static func _contracts_problem(data: Dictionary, today: Dictionary, next_entity: int, slice: Dictionary) -> String:
	var function_of := {}  # "" = piloto
	for s: Dictionary in data["staff"]:
		function_of[s["personId"]] = s["functionId"]
	for d: Dictionary in data["drivers"]:
		function_of[d["personId"]] = ""
	var last := 0
	var taken := {}
	for c: Variant in data["contracts"]:
		if not _has_types(c, CONTRACT_KEYS):
			return "staff_contract_shape"
		var number := Allocator.entity_number(c["id"], CONTRACT)
		if number <= last or number >= next_entity:
			return "staff_contract_id_invalid"
		last = number
		if not function_of.has(c["personId"]):
			return "staff_contract_without_person"
		if taken.has(c["personId"]):
			return "person_with_two_contracts"  # GP-04
		taken[c["personId"]] = true
		if c["functionId"] != function_of[c["personId"]]:
			return "staff_contract_function_invalid"
		if (c["role"] != "") != (c["functionId"] == "") or (c["role"] != "" and not Roster.is_role(c["role"])):
			return "staff_contract_role_invalid"
		if c["monthlyCents"] <= 0:
			return "staff_contract_amount_invalid"
		var start := SimDate.validate(c["startDate"])
		if not start.is_ok or SimDate.is_before(today, start.value):
			return "staff_contract_start_invalid"
		if not _is_duration(start.value["season"], c["endSeason"], slice):
			return "staff_contract_duration_invalid"
	return ""


static func _is_duration(first_season: int, last_season: int, slice: Dictionary) -> bool:
	var seasons := last_season - first_season + 1
	return seasons >= slice["minSeasons"] and seasons <= slice["maxSeasons"]


## O histórico alterna contratação e saída, esta sempre da equipe que contratou: uma
## rescisão ou uma transferência, e a contratação seguinte a ela é a da equipe de
## destino, no mesmo instante (DEV-025B §4.7). Quem tem contrato termina na contratação dele; quem está livre, numa rescisão
## ou sem nada. A rescisão não prova o vencido que ficou: isso é do `economy` (C4).
static func _history_problem(data: Dictionary, teams: Dictionary, today: Dictionary, next_entity: int, slice: Dictionary) -> String:
	var contract_of := {}
	for c: Dictionary in data["contracts"]:
		contract_of[c["personId"]] = c
	var function_of := {}
	for s: Dictionary in data["staff"]:
		function_of[s["personId"]] = s["functionId"]
	for p: Dictionary in data["persons"]:
		var history: Array = p["history"]
		var contract: Dictionary = contract_of.get(p["id"], {})
		if history.is_empty() and contract.is_empty():
			continue
		if (history.size() % 2 == 1) == contract.is_empty():
			return "person_history_invalid"
		var last := {}
		for i in history.size():
			var entry: Variant = history[i]
			if not _is_entry(entry, teams, today, last):
				return "person_history_invalid"
			if i % 2 == 0 and not _is_past_hire(entry, last, function_of.get(p["id"], ""), next_entity, slice):
				return "person_history_invalid"
			if i % 2 == 1 and not (_is_termination_of(entry, last) or _is_transfer_of(entry, last, teams)):
				return "person_history_invalid"
			if last.get("kind") == TRANSFERRED and not _continues(entry, last):
				return "person_history_invalid"
			last = entry
		if contract.is_empty() and last["kind"] != TERMINATED:
			return "person_history_invalid"  # transferida para ninguém
		if not contract.is_empty() and (not SimDate.equals(last["at"], contract["startDate"]) or last != hired_entry(last["at"], contract["teamId"], contract)):
			return "person_history_invalid"
	return ""


## Forma comum: equipe conhecida, instante válido, não depois de hoje nem antes do registro anterior.
static func _is_entry(entry: Variant, teams: Dictionary, today: Dictionary, previous: Dictionary) -> bool:
	if not _has_types(entry, _ENTRY_KEYS) or not SimInstant.validate(entry["at"]).is_ok or typeof(entry["data"].get("teamId")) != TYPE_STRING:
		return false
	return teams.has(entry["data"]["teamId"]) and not SimDate.is_before(today, entry["at"]) \
			and (previous.is_empty() or not SimInstant.is_before(entry["at"], previous["at"]))


## `function_id` "" = piloto. Contrato novo tem número maior que o do anterior.
static func _is_past_hire(entry: Dictionary, previous: Dictionary, function_id: String, next_entity: int, slice: Dictionary) -> bool:
	var data: Dictionary = entry["data"]
	var place := "role" if function_id == "" else "functionId"
	if entry["kind"] != HIRED or not _has_types(data, _HIRED_KEYS.merged({place: TYPE_STRING})):
		return false
	var number := Allocator.entity_number(data["contractId"], CONTRACT)
	var least := 0 if previous.is_empty() else Allocator.entity_number(previous["data"]["contractId"], CONTRACT)
	return number > least and number < next_entity and data["monthlyCents"] > 0 and _is_duration(entry["at"]["season"], data["endSeason"], slice) \
			and (Roster.is_role(data["role"]) if function_id == "" else data["functionId"] == function_id)


static func _is_termination_of(entry: Dictionary, hire: Dictionary) -> bool:
	return entry["kind"] == TERMINATED and _has_types(entry["data"], _TERMINATED_KEYS) \
			and entry["data"]["teamId"] == hire["data"]["teamId"] \
			and entry["data"]["contractId"] == hire["data"]["contractId"] and entry["data"]["penaltyCents"] >= 0


static func _is_transfer_of(entry: Dictionary, hire: Dictionary, teams: Dictionary) -> bool:
	var data: Dictionary = entry["data"]
	return entry["kind"] == TRANSFERRED and _has_types(data, _TRANSFERRED_KEYS) and data["teamId"] == hire["data"]["teamId"] \
			and data["contractId"] == hire["data"]["contractId"] and data["feeCents"] >= 0 \
			and teams.has(data["toTeamId"]) and data["toTeamId"] != data["teamId"]


## A contratação logo depois de uma transferência é a dela.
static func _continues(hire: Dictionary, transfer: Dictionary) -> bool:
	return hire["data"]["teamId"] == transfer["data"]["toTeamId"] and SimInstant.equals(hire["at"], transfer["at"])


static func _has_types(value: Variant, keys: Dictionary) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != keys.size():
		return false
	for k: String in keys:
		if not value.has(k) or typeof(value[k]) != keys[k]:
			return false
	return true


static func _bad(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "people"})
