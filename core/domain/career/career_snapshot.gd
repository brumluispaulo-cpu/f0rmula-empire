extends RefCounted
## Snapshot lógico da carreira em memória (DEV-005 §5; v3 = DEV-011 §5.8; v4 = DEV-015 §4.2;
## v5 = DEV-017 §4.6; v6 = DEV-026A §4.6).
## NÃO é o formato físico de save (DEV-008): sem JSON, arquivo, slot, hash,
## data real ou estado gráfico.
##
## {schemaVersion: 6, payload: {state: <estado corrente>,
##  creation: <prova da criação ou null>,
##  modules: {<moduleId>: {sectionVersion: int, data: Dictionary}},
##  confirmedSequence: int,
##  rng: {schemaVersion: 1, algorithm: "pm48271-v1", state: int}}}
## catalogVersion fica dentro de state (corrente) e de creation (histórica).
##
## Ordem obrigatória de restauração (A3), em `check_header` (1-4) e
## `validate` (1-10; `validated` acrescenta a conferência entre seções):
##   1 dados simples; 2 schemaVersion; 3 raiz e payload exatos; 4 RNG (versão,
##   algoritmo, forma); 5 migração estrutural e modalidade; 6 cabeçalho das seções; 7 versão
##   de catálogo, origem da prova e reassociação (CatalogRebind); 8 prova;
##   9 estado corrente e, depois, seções iniciais; 10 migração e conteúdo das
##   seções.
## A ordem protege os saves: o que é futuro ou desconhecido precisa sair como
## NOT_IMPLEMENTED (slot incompatível, preservado) antes de qualquer exigência
## de forma que o faria parecer corrompido.
##
## Códigos: forma ou tipo do envelope INVALID_ARGUMENT; dado incoerente
## INVALID_STATE; versão, seção ou origem que este build não conhece
## NOT_IMPLEMENTED; defeito de código de módulo INTERNAL_ERROR (nunca culpa do
## save). `validate` devolve uma CÓPIA defensiva, sempre na versão atual.
##
## `modules` nas funções abaixo é {descriptors: Array (ordem canônica),
## baseOwners: Dictionary}, como em ModuleRegistry.restore_context().

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const CatalogRebind := preload("res://core/domain/catalogs/catalog_rebind.gd")
const SnapshotMigrations := preload("res://core/domain/career/snapshot_migrations.gd")
const ValidatedSnapshot := preload("res://core/domain/career/validated_snapshot.gd")
const Shape := preload("res://core/domain/career/career_state_shape.gd")
const SnapshotLimits := preload("res://core/domain/career/snapshot_limits.gd")

const SCHEMA_VERSION := SnapshotMigrations.CURRENT_VERSION
const SUPPORTED_SCHEMA_VERSIONS: Array[int] = [1, 2, 3, 4, 5, 6]
const RNG_SCHEMA_VERSION := 1
const RNG_ALGORITHM := "pm48271-v1"
## Faixa do estado do pm48271-v1 (contrato; espelha simulation/rng_pm48271.gd,
## que o domínio não pode importar — igualdade conferida em teste).
const RNG_STATE_MIN := 1
const RNG_STATE_MAX := 2147483646

const ENVELOPE_KEYS: Array[String] = ["schemaVersion", "payload"]
const PAYLOAD_KEYS_V2: Array[String] = ["state", "confirmedSequence", "rng"]
const PAYLOAD_KEYS: Array[String] = ["state", "creation", "modules", "confirmedSequence", "rng"]
const RNG_KEYS: Array[String] = ["schemaVersion", "algorithm", "state"]
const SECTION_KEYS: Array[String] = ["sectionVersion", "data"]
const MODULES_PATH := "snapshot.payload.modules"
const NO_MODULES := {"descriptors": [], "baseOwners": {}}

## Validações integrais já feitas neste processo: uma por gravação e uma por carga
## (DEV-026A A02). Só para testes e medição; nada no jogo a consulta.
static var validations := 0


## Monta o snapshot a partir da captura verificada da sessão (cópia):
## `composite` = {career, creation, modules}, sem cópia: quem valida copia. Seções em ordem crescente de id.
static func build(composite: Dictionary, confirmed_sequence: int, rng: Dictionary) -> Dictionary:
	return {"schemaVersion": SCHEMA_VERSION, "payload": {
		"state": (composite["career"] as Dictionary).duplicate(true),
		"creation": PlainData.deep_copy(composite["creation"]),
		"modules": sorted_sections(composite["modules"]),
		"confirmedSequence": confirmed_sequence,
		"rng": rng.duplicate(true),
	}}


static func sorted_sections(sections: Dictionary) -> Dictionary:
	var ids := sections.keys()
	ids.sort()
	var out := {}
	for id: String in ids:
		out[id] = {"sectionVersion": sections[id]["sectionVersion"],
				"data": (sections[id]["data"] as Dictionary).duplicate(true)}
	return out


## Passos 1 a 4, sem catálogo. A composição chama antes de criar o RNG.
static func check_header(snapshot: Variant) -> Result:
	if typeof(snapshot) != TYPE_DICTIONARY or not PlainData.validate(snapshot).is_ok:
		return _arg("snapshot_not_plain", "snapshot")
	if not snapshot.has("schemaVersion"):
		return _arg("missing_field", "snapshot.schemaVersion")
	if typeof(snapshot["schemaVersion"]) != TYPE_INT:
		return _arg("wrong_type", "snapshot.schemaVersion")
	if not SUPPORTED_SCHEMA_VERSIONS.has(snapshot["schemaVersion"]):
		return _unsupported("unsupported_schema_version", "snapshot.schemaVersion")
	var shape := _exact(snapshot, ENVELOPE_KEYS, "snapshot")
	if not shape.is_ok:
		return shape
	if typeof(snapshot["payload"]) != TYPE_DICTIONARY:
		return _arg("wrong_type", "snapshot.payload")
	var payload: Dictionary = snapshot["payload"]
	shape = _exact(payload, PAYLOAD_KEYS if snapshot["schemaVersion"] >= 3 else PAYLOAD_KEYS_V2, "snapshot.payload")
	# RNG de versão futura tem precedência sobre outro defeito de forma do payload.
	var rng := check_rng(payload["rng"]) if payload.has("rng") else shape
	if not rng.is_ok and rng.code == Result.NOT_IMPLEMENTED:
		return rng
	return shape if not shape.is_ok else rng


## Única origem de ValidatedSnapshot (DEV-026A §4.1): `validate` e, depois,
## `cross_check`, a conferência entre seções da aplicação
## (ModuleTransaction.first_restore_problem), sobre {career, creation, modules}.
static func validated(snapshot: Variant, index: Dictionary, modules: Dictionary, cross_check: Callable) -> Result:
	var checked := _validate(snapshot, index, modules)
	if not checked.is_ok:
		return checked
	var problem: Dictionary = cross_check.call(composite_of(checked.value))
	if not problem.is_empty():
		return restored_answer(problem["descriptor"], problem["result"], snapshot, modules["descriptors"])
	var category: Dictionary = index["creationOptions"]["entryCategory"]
	if category["id"] != checked.value["payload"]["state"]["categoryId"]:
		category = {"namePtBr": "", "nameEn": ""}
	return Result.success(ValidatedSnapshot.new(checked.value, category))


## Partes do snapshot no formato da sessão, sem cópia.
static func composite_of(snapshot: Dictionary) -> Dictionary:
	var payload: Dictionary = snapshot["payload"]
	return {"career": payload["state"], "creation": payload["creation"], "modules": payload["modules"]}


## O que identifica um snapshot sem o ler por inteiro (DEV-026A §4.3): versões,
## modalidade e carreira. {} se `snapshot` não tem a forma da versão atual.
static func index_of(snapshot: Variant) -> Dictionary:
	if typeof(snapshot) != TYPE_DICTIONARY or typeof(snapshot.get("payload")) != TYPE_DICTIONARY:
		return {}
	var payload: Dictionary = snapshot["payload"]
	for key: String in ["state", "modules", "rng"]:
		if typeof(payload.get(key)) != TYPE_DICTIONARY:
			return {}
	var versions := {}
	for id: Variant in payload["modules"]:
		var section: Variant = payload["modules"][id]
		versions[id] = section.get("sectionVersion") if typeof(section) == TYPE_DICTIONARY else null
	return _index(snapshot.get("schemaVersion"), payload["state"].get("catalogVersion"), rng_version(payload["rng"]),
			payload["state"].get(Shape.MODALITY), versions).merged({"careerId": payload["state"].get("careerId")})


## O índice do que este jogo grava, sem a carreira.
static func current_index(catalog_version: String, descriptors: Array) -> Dictionary:
	var versions := {}
	for d: Dictionary in descriptors:
		versions[d["moduleId"]] = d["sectionVersion"]
	return _index(SCHEMA_VERSION, catalog_version, rng_version({"algorithm": RNG_ALGORITHM, "schemaVersion": RNG_SCHEMA_VERSION}),
			Shape.MODALITY_FORMULA, versions)


static func _index(schema: Variant, catalog: Variant, rng: String, modality: Variant, versions: Dictionary) -> Dictionary:
	return {"schemaVersion": schema, "catalogVersion": catalog, "rngVersion": rng, Shape.MODALITY: modality, "sectionVersions": versions}


static func rng_version(rng: Dictionary) -> String:
	return "%s/%s" % [rng.get("algorithm"), rng.get("schemaVersion")]


## `validated` sem a conferência entre seções, em cópia que se pode alterar.
static func validate(snapshot: Variant, index: Dictionary, modules: Dictionary = NO_MODULES) -> Result:
	var checked := _validate(snapshot, index, modules)
	return checked if not checked.is_ok else Result.success(PlainData.deep_copy(checked.value))


## Passos 1 a 10. O resultado é cópia, travada.
static func _validate(snapshot: Variant, index: Dictionary, modules: Dictionary) -> Result:
	validations += 1
	var header := check_header(snapshot)
	if not header.is_ok:
		return header
	if typeof(snapshot["payload"]["confirmedSequence"]) != TYPE_INT or snapshot["payload"]["confirmedSequence"] < 0:
		return _arg("invalid_sequence", "snapshot.payload.confirmedSequence")
	var migrated := SnapshotMigrations.migrate(snapshot)
	if not migrated.is_ok:
		return migrated
	var payload: Dictionary = migrated.value["payload"]
	# Modalidade futura é outro jogo, não save estragado: antes dos tetos e das seções.
	for part: String in ["state", "creation"]:
		if typeof(payload[part]) == TYPE_DICTIONARY and typeof(payload[part].get(Shape.MODALITY)) == TYPE_STRING \
				and payload[part][Shape.MODALITY] != Shape.MODALITY_FORMULA:
			return _unsupported("modality_unknown", "snapshot.payload.%s.modality" % part)
	var missing := _check_section_headers(payload["modules"], modules["descriptors"])
	if not missing.is_ok:
		return missing
	# Depois do que é futuro ou desconhecido, antes de percorrer o conteúdo (SEC-020-A).
	var limits := SnapshotLimits.check(payload)
	if not limits.is_ok:
		return limits
	# Passo 7 (R1): reassociação de catálogo, também para um save que já é v3.
	var catalog := CatalogRebind.resolve(payload["state"], payload["creation"], index["catalogVersion"])
	if not catalog.is_ok:
		return catalog
	payload = payload.duplicate()
	payload["state"] = PlainData.deep_copy(catalog.value["state"])
	payload["creation"] = PlainData.deep_copy(payload["creation"])
	for part: String in ["state", "creation"]:
		PlainData.seal(payload[part])  # travado, os validadores o leem sem outra cópia do razão
	var base := _check_base(payload["state"], payload["creation"], payload["modules"], index, modules)
	if not base.is_ok:
		return CatalogRebind.mismatch(base) if catalog.value["rebound"] else base
	var sections := _load_sections(payload, missing.value, modules["descriptors"])
	if not sections.is_ok:
		return CatalogRebind.mismatch(sections) if catalog.value["rebound"] else sections
	var ids: Array = sections.value.keys()
	ids.sort()
	var ordered := {}
	for id: String in ids:
		ordered[id] = sections.value[id]
	var out := {"schemaVersion": SCHEMA_VERSION, "payload": {"state": payload["state"], "creation": payload["creation"], "modules": ordered,
			"confirmedSequence": payload["confirmedSequence"], "rng": payload["rng"].duplicate(true)}}
	return Result.success(out) if PlainData.seal(out) else _arg("snapshot_not_plain", "snapshot")


## Validador composto da sessão viva, sobre {career, creation, modules}: aqui
## toda seção registrada tem de existir na versão atual.
static func validate_composite(composite: Dictionary, index: Dictionary, modules: Dictionary) -> Result:
	var sections: Dictionary = composite["modules"]
	if sections.size() != (modules["descriptors"] as Array).size():
		return _state("section_set_mismatch", "modules")
	for d: Dictionary in modules["descriptors"]:
		if not sections.has(d["moduleId"]) or sections[d["moduleId"]]["sectionVersion"] != d["sectionVersion"]:
			return _state("section_set_mismatch", "modules")
	var base := _check_base(composite["career"], composite["creation"], sections, index, modules)
	if not base.is_ok:
		return base
	for d: Dictionary in modules["descriptors"]:
		var checked := check_section(d, sections[d["moduleId"]]["data"], composite["career"])
		if not checked.is_ok:
			return checked
	return Result.success(null)


## PERF-011: true só se `composite` passaria em `validate_composite`, dado que
## `confirmed` já passou. Parte que é a MESMA referência da confirmada não mudou,
## porque o estado confirmado é travado (PlainData.seal), e não é conferida de
## novo; não há lista declarada do que mudou em que confiar. Seções são
## conferidas de novo também quando muda o estado-base, que o validador recebe.
## false não é recusa: quem chama roda a validação integral, que dá o erro.
## `validateSection` recebe então também o estado confirmado (`approved`).
## Trava `composite`.
static func proves_change(composite: Dictionary, confirmed: Dictionary, index: Dictionary, modules: Dictionary) -> bool:
	if not PlainData.seal(composite) or not is_same(composite["creation"], confirmed["creation"]):
		return false
	var sections: Dictionary = composite["modules"]
	var career: Dictionary = composite["career"]
	var same_career := is_same(career, confirmed["career"])
	if not same_career and not CareerState.proves_current(career, confirmed["career"], composite["creation"], index,
			evolvable_groups(sections, modules)):
		return false
	if is_same(sections, confirmed["modules"]) and same_career:
		return true
	if sections.size() != (modules["descriptors"] as Array).size():
		return false
	for d: Dictionary in modules["descriptors"]:
		var id: String = d["moduleId"]
		if not sections.has(id) or sections[id]["sectionVersion"] != d["sectionVersion"]:
			return false
		if same_career and is_same(sections[id]["data"], confirmed["modules"][id]["data"]):
			continue
		if not _run_section_validator(d, sections[id]["data"], career,
				{"section": confirmed["modules"][id]["data"], "career": confirmed["career"]}).is_ok:
			return false
	return true


## Estado-base que um módulo ou o resultado público recebe (PERF-014): cópia
## livre, menos os lançamentos do razão, que são os mesmos objetos, somente
## leitura. A lista do razão é cópia. Lista travada só tem lançamento travado
## (PlainData.seal, CareerHandlers.lock_ledger); aberta, tudo é copiado.
static func career_view(career: Dictionary) -> Dictionary:
	var finance: Variant = career.get("finance")
	if typeof(finance) != TYPE_DICTIONARY or typeof(finance.get("ledger")) != TYPE_ARRAY \
			or not (finance["ledger"] as Array).is_read_only():
		return career.duplicate(true)
	var out := career.duplicate()
	for key: Variant in out:
		if key != "finance":
			out[key] = PlainData.deep_copy(out[key])
	var own_finance: Dictionary = finance.duplicate()
	for key: Variant in own_finance:
		if key != "ledger":
			own_finance[key] = PlainData.deep_copy(own_finance[key])
	own_finance["ledger"] = (finance["ledger"] as Array).duplicate()
	out["finance"] = own_finance
	return out


## Passos 8 e 9: prova e, contra ela, o estado corrente.
static func _check_base(state: Variant, creation: Variant, sections: Dictionary, index: Dictionary, modules: Dictionary) -> Result:
	if typeof(state) == TYPE_DICTIONARY and CareerState.is_phase(state.get("phase"), CareerState.PHASE_TEAM_CREATED):
		var proof := CareerState.validate_creation(creation, index)
		if not proof.is_ok:
			return proof
	return CareerState.validate_current(state, creation, index, evolvable_groups(sections, modules))


## Evidência persistida (B3): um grupo de campos só pode ter evoluído se o
## módulo responsável está registrado E tem seção presente; o contador, se
## algum módulo com `allocatesIds` está nessas condições.
static func evolvable_groups(sections: Dictionary, modules: Dictionary) -> Array[String]:
	var present := {}
	var out: Array[String] = []
	for d: Dictionary in modules["descriptors"]:
		if sections.has(d["moduleId"]):
			present[d["moduleId"]] = true
			if d["allocatesIds"] and not out.has(CareerState.ENTITY_SEQUENCE):
				out.append(CareerState.ENTITY_SEQUENCE)
	for group: String in modules["baseOwners"]:
		if present.has(modules["baseOwners"][group]):
			out.append(group)
	return out


## Passo 6. Primeiro o que este build não conhece (NOT_IMPLEMENTED), depois a
## forma. Sucesso: ids ausentes que têm seção inicial — só marcados aqui (R4).
static func _check_section_headers(sections: Variant, descriptors: Array) -> Result:
	if typeof(sections) != TYPE_DICTIONARY:
		return _arg("wrong_type", MODULES_PATH)
	var current := {}
	for d: Dictionary in descriptors:
		current[d["moduleId"]] = d["sectionVersion"]
	for id: Variant in sections:
		if typeof(id) == TYPE_STRING and not current.has(id):
			return _unsupported("unknown_module_section", MODULES_PATH)
	for id: String in current:
		var section: Variant = sections.get(id)
		if typeof(section) == TYPE_DICTIONARY and typeof(section.get("sectionVersion")) == TYPE_INT \
				and section["sectionVersion"] > current[id]:
			return _unsupported("future_section_version", "%s.%s.sectionVersion" % [MODULES_PATH, id])
	var missing: Array[String] = []
	for d: Dictionary in descriptors:
		if sections.has(d["moduleId"]):
			continue
		if (d["initialSection"] as Callable).is_null():
			return _unsupported("module_section_missing", "%s.%s" % [MODULES_PATH, d["moduleId"]])
		missing.append(d["moduleId"])
	for id: Variant in sections:
		var shape := _check_section_shape(id, sections[id])
		if not shape.is_ok:
			return shape
	return Result.success(missing)


static func _check_section_shape(id: Variant, section: Variant) -> Result:
	if typeof(id) != TYPE_STRING:
		return _arg("key_not_string", MODULES_PATH)
	var path := "%s.%s" % [MODULES_PATH, id]
	if typeof(section) != TYPE_DICTIONARY:
		return _arg("wrong_type", path)
	var shape := _exact(section, SECTION_KEYS, path)
	if not shape.is_ok:
		return shape
	if typeof(section["sectionVersion"]) != TYPE_INT or section["sectionVersion"] < 1:
		return _arg("invalid_section_version", path + ".sectionVersion")
	if typeof(section["data"]) != TYPE_DICTIONARY:
		return _arg("wrong_type", path + ".data")
	return Result.success(null)


## Fim do passo 9 (seções iniciais dos ausentes) e passo 10, na ordem canônica.
static func _load_sections(payload: Dictionary, missing: Array, descriptors: Array) -> Result:
	var out := {}
	for d: Dictionary in descriptors:
		var id: String = d["moduleId"]
		var from: int = d["sectionVersion"] if missing.has(id) else payload["modules"][id]["sectionVersion"]
		var data := initial_section(d, payload["state"]) if missing.has(id) else migrate_section(d, payload["modules"][id], payload["state"])
		if not data.is_ok:
			return data
		PlainData.seal(data.value)  # cópia daqui: o validador a lê sem outra cópia; se não der para travar, check_section recusa
		var checked := check_section(d, data.value, payload["state"])
		if not checked.is_ok:
			# Seção gerada ou convertida por código deste build: não há prova de que o save esteja errado.
			if missing.has(id) or from < d["sectionVersion"]:
				return _module_fault("section_conversion_invalid", d, checked)
			return checked
		out[id] = {"sectionVersion": d["sectionVersion"], "data": data.value}
	return Result.success(out)


## Seção inicial pura de um módulo, a partir da base já validada.
static func initial_section(d: Dictionary, career: Dictionary) -> Result:
	var r: Variant = (d["initialSection"] as Callable).call({"career": career.duplicate(true)})
	if not Result.is_wellformed(r) or not r.is_ok or not is_storable_section(r.value):
		return _module_fault("initial_section_failed", d, r)
	return Result.success((r.value as Dictionary).duplicate(true))


## Aplica os passos k -> k+1 do descritor até a versão atual. O passo que declara um
## segundo parâmetro recebe também uma cópia da base, já validada: é o que precisa da
## data para marcar o próximo vencimento (DEV-025B §4.13).
static func migrate_section(d: Dictionary, section: Dictionary, career: Dictionary) -> Result:
	var data: Dictionary = (section["data"] as Dictionary).duplicate(true)
	for k in range(section["sectionVersion"], d["sectionVersion"]):
		var step: Callable = d["sectionMigrations"][k]
		var r: Variant = step.call(data.duplicate(true)) if step.get_argument_count() < 2 else step.call(data.duplicate(true), career.duplicate(true))
		if not Result.is_wellformed(r) or not r.is_ok or not is_storable_section(r.value):
			return _module_fault("section_migration_failed", d, r)
		data = (r.value as Dictionary).duplicate(true)
	return Result.success(data)


## Conteúdo de uma seção na versão atual. Recusa do módulo por dado inválido
## vira INVALID_STATE com o caminho; outro código ou Result malformado é
## defeito do módulo.
static func check_section(d: Dictionary, data: Dictionary, career: Dictionary) -> Result:
	var path := "%s.%s.data" % [MODULES_PATH, d["moduleId"]]
	if not is_storable_section(data):
		return _state("section_not_storable", path)
	return _run_section_validator(d, data, career)


## O validador lê a seção travada (PERF-025): a da sessão já é; a que chega solta
## é copiada. `approved` = {section, career} do estado confirmado, já aprovados por
## este validador, ou null quando nada foi provado (carga, criação, captura): ele
## só serve para não conferir de novo o que é o mesmo objeto.
static func _run_section_validator(d: Dictionary, data: Dictionary, career: Dictionary, approved: Variant = null) -> Result:
	if not data.is_read_only():
		data = data.duplicate(true)
		PlainData.seal(data)
	return section_answer(d, (d["validateSection"] as Callable).call(data, {"career": career_view(career), "approved": approved}))


## Resposta de um validador de módulo, no código que os slots entendem.
static func section_answer(d: Dictionary, r: Variant) -> Result:
	var path := "%s.%s.data" % [MODULES_PATH, d["moduleId"]]
	if Result.is_wellformed(r) and r.is_ok:
		return Result.success(null)
	if Result.is_wellformed(r) and r.code in [Result.INVALID_ARGUMENT, Result.INVALID_STATE, Result.NOT_FOUND]:
		return _state(str(r.context.get("reason", "section_invalid")), path)
	return _module_fault("section_validator_failed", d, r)


## Recusa da conferência entre seções (`validateRestored`). `original` é o save
## como veio: se alguma seção foi gerada ou convertida por este build, não há
## prova de que o save esteja errado, como em `_load_sections`.
static func restored_answer(d: Dictionary, r: Variant, original: Dictionary, descriptors: Array) -> Result:
	var answer := section_answer(d, r)
	var saved: Dictionary = original["payload"].get("modules", {})
	var converted := descriptors.any(func(other: Dictionary) -> bool:
		return not saved.has(other["moduleId"]) or saved[other["moduleId"]]["sectionVersion"] < other["sectionVersion"])
	return _module_fault("section_conversion_invalid", d, answer) if converted and answer.code == Result.INVALID_STATE else answer


## O que o PlainCodec sabe gravar: dados simples, só chaves e textos String.
static func is_storable_section(v: Variant) -> bool:
	return typeof(v) == TYPE_DICTIONARY and PlainData.is_storable(v)


static func _module_fault(reason: String, d: Dictionary, r: Variant) -> Result:
	var cause := "malformed_result"
	if Result.is_wellformed(r):
		cause = str(r.context.get("reason", r.code)) if not r.is_ok else "invalid_value"
	return Result.failure(Result.INTERNAL_ERROR, {"reason": reason, "field": "%s.%s" % [MODULES_PATH, d["moduleId"]],
			"cause": cause})


## Forma do snapshot de RNG (também usada para aceitar a fonte na criação).
## Versão e algoritmo antes de chaves, tipo e faixa (B1): um RNG futuro nunca
## pode parecer corrompido.
static func check_rng(rng: Variant) -> Result:
	var path := "snapshot.payload.rng"
	if typeof(rng) != TYPE_DICTIONARY:
		return _arg("wrong_type", path)
	for pair in [["schemaVersion", TYPE_INT, RNG_SCHEMA_VERSION, "unsupported_rng_schema_version"],
			["algorithm", TYPE_STRING, RNG_ALGORITHM, "unsupported_rng_algorithm"]]:
		var field := "%s.%s" % [path, pair[0]]
		if not rng.has(pair[0]):
			return _arg("missing_field", field)
		if typeof(rng[pair[0]]) != pair[1]:
			return _arg("wrong_type", field)
		if rng[pair[0]] != pair[2]:
			return _unsupported(pair[3], field)
	var shape := _exact(rng, RNG_KEYS, path)
	if not shape.is_ok:
		return shape
	if typeof(rng["state"]) != TYPE_INT:
		return _arg("wrong_type", path + ".state")
	if rng["state"] < RNG_STATE_MIN or rng["state"] > RNG_STATE_MAX:
		return _arg("rng_state_out_of_range", path + ".state")
	return Result.success(null)


static func _exact(d: Dictionary, keys: Array[String], path: String) -> Result:
	for k in d.keys():
		if typeof(k) != TYPE_STRING:
			return _arg("key_not_string", path)
		if not keys.has(k):
			return _arg("unexpected_field", path)  # sem ecoar a chave recebida (C02)
	for k in keys:
		if not d.has(k):
			return _arg("missing_field", "%s.%s" % [path, k])
	return Result.success(null)


static func _arg(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})


static func _state(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})


static func _unsupported(reason: String, field: String) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"reason": reason, "field": field})
