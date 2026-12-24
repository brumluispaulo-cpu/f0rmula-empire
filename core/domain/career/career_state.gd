extends RefCounted
## Estado lógico da carreira, versão 2 (DEV-006; v1 = DEV-005). Puro: sem IO.
##
## DEV-011: a forma do estado não muda. O que muda é a validação depois da
## criação: a abertura é conferida na prova (`validate_creation`) e o estado
## corrente, contra a prova (`validate_current`), com um responsável por campo.
##
## v2 acrescenta ao rascunho `researchCenterIds` (array canônico de IDs únicos
## de centros de pesquisa selecionáveis, na ordem autorada do catálogo; [] =
## nenhum) e a fase `team_created`. Snapshots v1 (rascunho sem o campo) são
## convertidos explicitamente em memória por CareerSnapshot (upgrade_v1_state).
##
## Forma normativa (chaves String, tipos exatos, nada além disto):
## {careerId: String, catalogVersion: String, phase: "setup_pending",
##  season: int, month: int, day: int, categoryId: String, reputation: int,
##  nextEntitySequence: int, draft: Dictionary, team: null, finance: null,
##  facilities: []}
## draft = {name, countryId, primaryColor, secondaryColor, symbolId, liveryId,
##          investorId}, cada um null (escolha ainda não feita) ou valor válido.
##
## Fases: `setup_pending` (rascunho; team/finance null, facilities []) e
## `team_created` (DEV-006: draft null; team, finance e facilities preenchidos
## atomicamente pela confirmação). No rascunho, season/month/day/categoryId/
## reputation são os defaults do catálogo; depois, só o responsável os altera.
## O índice de catálogo (CareerCatalog) é recebido, nunca copiado no estado.
##
## Erros: Result {reason, field} — field é o caminho ("state.draft.name").
## Estado incoerente: INVALID_STATE. Entrada de rascunho inválida:
## INVALID_ARGUMENT; referência inexistente: NOT_FOUND.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const TeamNamePolicy := preload("res://core/domain/career/team_name_policy.gd")
const CareerCreation := preload("res://core/domain/career/career_creation.gd")
const InvestorAccess := preload("res://core/domain/career/investor_access.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

const STATE_VERSION := 2
const PHASE_SETUP_PENDING := "setup_pending"
const PHASE_TEAM_CREATED := "team_created"
const CAREER_NAMESPACE := "career"
const INITIAL_ENTITY_SEQUENCE := 1
## Teto técnico provisório (não é a regra final de nome do DEV-006).
const NAME_MAX_LENGTH := TeamNamePolicy.MAX_LENGTH
const DAYS_IN_MONTH := SimDate.DAYS_IN_MONTH  # fonte única: SimDate (DEV-011)

const STATE_KEYS: Array[String] = ["careerId", "catalogVersion", "phase", "season", "month", "day", "categoryId",
		"reputation", "nextEntitySequence", "draft", "team", "finance", "facilities"]
const DRAFT_KEYS: Array[String] = ["name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId",
		"investorId", "researchCenterIds"]
const DRAFT_KEYS_V1: Array[String] = ["name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId",
		"investorId"]
const TEAM_KEYS: Array[String] = ["id", "name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId",
		"categoryId", "initialInvestor"]
const INVESTOR_KEYS: Array[String] = ["investorId", "profileId", "capitalCents", "targetConstructorsPosition",
		"acceptedSeason", "acceptedMonth", "acceptedDay"]
const FACILITY_KEYS: Array[String] = ["id", "facilityId", "level", "costCents", "acquiredSeason", "acquiredMonth",
		"acquiredDay"]
const FINANCE_KEYS: Array[String] = ["capitalReceivedCents", "infrastructureCostCents", "cashCents", "ledger"]
const LEDGER_KEYS: Array[String] = ["entry", "kind", "referenceId", "amountCents", "season", "month", "day"]

## DEV-011 §5.2.1 — grupos de campos correntes que podem evoluir depois da
## criação e o módulo responsável por cada um. "" = sem responsável: ninguém
## altera. A categoria fica assim até uma entrega aprovar a transição (R2).
## A associação é dado injetável no registro de módulos; esta é a de produção.
const DATE := "date"
const CATEGORY := "categoryId"
const REPUTATION := "reputation"
const FINANCE := "finance"
const FACILITIES := "facilities"
const ENTITY_SEQUENCE := "nextEntitySequence"
const BASE_OWNERS := {DATE: "calendar", CATEGORY: "", REPUTATION: "commercial", FINANCE: "economy",
		FACILITIES: "facilities"}

static var _kind_pattern: RegEx = RegEx.create_from_string("\\A[a-z][a-z0-9_]*\\z")
static var _color_pattern: RegEx = RegEx.create_from_string("\\A#[0-9A-F]{6}\\z")


static func empty_draft() -> Dictionary:
	var d: Dictionary = {}
	for k in DRAFT_KEYS:
		d[k] = null
	d["researchCenterIds"] = []
	return d


## Estado inicial a partir dos defaults do índice. career_id já validado pelo chamador.
static func initial_state(career_id: String, index: Dictionary) -> Dictionary:
	var defaults: Dictionary = index["defaults"]
	return {
		"careerId": career_id,
		"catalogVersion": index["catalogVersion"],
		"phase": PHASE_SETUP_PENDING,
		"season": defaults["season"],
		"month": defaults["month"],
		"day": defaults["day"],
		"categoryId": defaults["categoryId"],
		"reputation": defaults["reputation"],
		"nextEntitySequence": INITIAL_ENTITY_SEQUENCE,
		"draft": empty_draft(),
		"team": null,
		"finance": null,
		"facilities": [],
	}


static func validate_career_id(v: Variant) -> Result:
	if typeof(v) != TYPE_STRING or not StableId.is_valid(v) or StableId.namespace_of(v) != CAREER_NAMESPACE:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_career_id", "field": "careerId"})
	return Result.success(v)


## Validação integral do estado de ABERTURA contra o índice de catálogo:
## rascunho, ou equipe no instante da confirmação. O estado que já evoluiu
## passa por `validate_current`, com esta validação aplicada à prova.
static func validate(state: Variant, index: Dictionary) -> Result:
	if typeof(state) != TYPE_DICTIONARY:
		return _bad("state_not_dictionary", "state")
	var plain := PlainData.validate(state)
	if not plain.is_ok:
		return _bad("state_not_plain", "state")
	var shape := _exact_keys(state, STATE_KEYS, "state")
	if not shape.is_ok:
		return shape
	var s: Dictionary = state
	var scalars := _check_scalars(s, index)
	if not scalars.is_ok:
		return scalars
	var defaults := _check_defaults(s, index["defaults"])
	if not defaults.is_ok:
		return defaults
	if s["phase"] == PHASE_TEAM_CREATED:
		return _check_team_created(s, index)
	var setup := _check_setup(s)
	if not setup.is_ok:
		return setup
	var draft := _check_draft(s["draft"], index, "state.draft")
	if not draft.is_ok:
		return draft
	return Result.success(state)


## DEV-011 §5.2.1 — prova da criação: a cópia integral do estado no instante
## da confirmação, conferida pela mesma reconstrução estrita do DEV-006. A
## versão de catálogo da prova é histórica (o reconhecimento da origem é do
## CareerSnapshot): aqui só o conteúdo é conferido, contra o índice ativo.
static func validate_creation(creation: Variant, index: Dictionary) -> Result:
	if typeof(creation) != TYPE_DICTIONARY:
		return _bad("creation_missing", "creation")
	if (creation as Dictionary).get("phase") != PHASE_TEAM_CREATED \
			or typeof((creation as Dictionary).get("catalogVersion")) != TYPE_STRING:
		return _bad("creation_invalid", "creation")
	var proof: Dictionary = (creation as Dictionary).duplicate(true)
	proof["catalogVersion"] = index["catalogVersion"]
	var checked := validate(proof, index)
	if checked.is_ok:
		return Result.success(null)
	var context := checked.context.duplicate(true)
	context["field"] = "creation" + str(context.get("field", "state")).trim_prefix("state")
	return Result.failure(checked.code, context)


## Estado corrente contra a prova já validada. `evolvable` lista os grupos de
## campos que têm responsável registrado COM seção presente (evidência, B3);
## fora dela, o valor tem de ser igual ao da prova. No rascunho não há prova.
static func validate_current(state: Variant, creation: Variant, index: Dictionary, evolvable: Array) -> Result:
	if typeof(state) != TYPE_DICTIONARY or (state as Dictionary).get("phase") != PHASE_TEAM_CREATED:
		if creation != null and typeof(state) == TYPE_DICTIONARY and state.get("phase") == PHASE_SETUP_PENDING:
			return _bad("setup_has_creation", "creation")
		return validate(state, index)
	if typeof(creation) != TYPE_DICTIONARY:
		return _bad("creation_missing", "creation")
	if not PlainData.validate(state).is_ok:
		return _bad("state_not_plain", "state")
	var s: Dictionary = state
	var shape := _exact_keys(s, STATE_KEYS, "state")
	if not shape.is_ok:
		return shape
	for check: Callable in _current_checks(creation, index, evolvable, _check_current_finance.bind(creation, index)):
		var checked: Result = check.call(s)
		if not checked.is_ok:
			return checked
	return Result.success(state)


static func _current_checks(creation: Dictionary, index: Dictionary, evolvable: Array, finance_check: Callable) -> Array[Callable]:
	return [_check_scalars.bind(index), _check_identity_kept.bind(creation), _check_evidence.bind(creation, evolvable),
			_check_current_scalars.bind(creation, index), finance_check, _check_current_facilities.bind(creation, index)]


## PERF-011: true só se `state` passaria em `validate_current`, dado que
## `previous` já passou com a mesma prova. Tudo é conferido de novo, menos os
## lançamentos do razão que são os mesmos objetos de `previous`. Os dois já
## passaram por PlainData.seal.
static func proves_current(state: Dictionary, previous: Dictionary, creation: Variant, index: Dictionary, evolvable: Array) -> bool:
	if typeof(creation) != TYPE_DICTIONARY or previous["phase"] != PHASE_TEAM_CREATED \
			or state.get("phase") != PHASE_TEAM_CREATED or not _exact_keys(state, STATE_KEYS, "state").is_ok:
		return false
	return _current_checks(creation, index, evolvable, _check_ledger_growth.bind(previous, index)).all(
			func(check: Callable) -> bool: return check.call(state).is_ok)


## O razão de `previous` seguido só de lançamentos novos.
static func _check_ledger_growth(s: Dictionary, previous: Dictionary, index: Dictionary) -> Result:
	var ledger: Variant = s["finance"]["ledger"]
	var known: Array = previous["finance"]["ledger"]
	if typeof(ledger) != TYPE_ARRAY or known.is_empty() or ledger.size() < known.size() \
			or s["nextEntitySequence"] < previous["nextEntitySequence"]:
		return _bad("ledger_not_grown", "state.finance.ledger")
	if not is_same(ledger, known):
		for i in known.size():
			if not is_same(ledger[i], known[i]):
				return _bad("ledger_not_grown", "state.finance.ledger")
	var last: Dictionary = SimDate.of(known[-1]).value
	if SimDate.is_before(SimDate.of(s).value, last):
		return _bad("ledger_date_out_of_order", "state.finance.ledger")
	return _check_ledger_from(known.size(), last, previous["finance"]["cashCents"], s, 0, index)


## Fatos da abertura: nunca mudam (§5.2.1).
static func _check_identity_kept(s: Dictionary, creation: Dictionary) -> Result:
	if s["draft"] != null:
		return _bad("created_has_draft", "state.draft")
	var shape := _check_created_shapes(s)
	if not shape.is_ok:
		return shape
	for k in ["careerId", "team"]:
		if not ExactCompare.equals(s[k], creation[k]):
			return _bad("opening_changed", "state." + k)
	for k in ["capitalReceivedCents", "infrastructureCostCents"]:
		if not ExactCompare.equals(s["finance"][k], creation["finance"][k]):
			return _bad("opening_changed", "state.finance." + k)
	return Result.success(null)


## Todo campo diferente da prova precisa de um responsável com evidência.
static func _check_evidence(s: Dictionary, creation: Dictionary, evolvable: Array) -> Result:
	for group in changed_groups(s, creation):
		if not evolvable.has(group):
			return _bad("change_without_owner", "state." + ("day" if group == DATE else group))
	return Result.success(null)


static func changed_groups(s: Dictionary, creation: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in SimDate.KEYS:
		if not ExactCompare.equals(s[k], creation[k]) and not out.has(DATE):
			out.append(DATE)
	for k in [CATEGORY, REPUTATION, FINANCE, FACILITIES, ENTITY_SEQUENCE]:
		if not ExactCompare.equals(s[k], creation[k]):
			out.append(k)
	return out


static func _check_current_scalars(s: Dictionary, creation: Dictionary, index: Dictionary) -> Result:
	var now := SimDate.of(s)
	if not now.is_ok:
		return _bad("invalid_date", "state.day")
	if SimDate.is_before(now.value, SimDate.of(creation).value):
		return _bad("date_before_creation", "state.day")
	if not (index["categoryIds"] as Array).has(s["categoryId"]):
		return _bad("unknown_reference", "state.categoryId")
	if s["reputation"] < 0 or s["reputation"] > InvestorAccess.MAX_REPUTATION:
		return _bad("reputation_out_of_range", "state.reputation")
	if s["nextEntitySequence"] < creation["nextEntitySequence"]:
		return _bad("entity_sequence_regressed", "state.nextEntitySequence")
	return Result.success(null)


## Razão: prefixo da abertura intacto, `entry` sequencial, datas em ordem e
## nunca futuras, referências válidas e saldo igual à soma (Int64).
static func _check_current_finance(s: Dictionary, creation: Dictionary, index: Dictionary) -> Result:
	var finance: Dictionary = s["finance"]
	if typeof(finance["ledger"]) != TYPE_ARRAY or typeof(finance["cashCents"]) != TYPE_INT:
		return _bad("wrong_type", "state.finance")
	var ledger: Array = finance["ledger"]
	var opening: Array = creation["finance"]["ledger"]
	if ledger.size() < opening.size() or not ExactCompare.equals(ledger.slice(0, opening.size()), opening):
		return _bad("ledger_opening_changed", "state.finance.ledger")
	return _check_ledger_from(0, SimDate.of(creation).value, 0, s, opening.size(), index)


## Lançamentos a partir de `first`; `last` e `cash` são a data e o saldo antes
## dele. Os da abertura (antes de `opening_size`) têm referência já provada.
static func _check_ledger_from(first: int, last: Dictionary, cash: int, s: Dictionary, opening_size: int,
		index: Dictionary) -> Result:
	var finance: Dictionary = s["finance"]
	if typeof(finance["cashCents"]) != TYPE_INT:
		return _bad("wrong_type", "state.finance")
	var ledger: Array = finance["ledger"]
	var now: Dictionary = SimDate.of(s).value
	for i in range(first, ledger.size()):
		var path := "state.finance.ledger[%d]" % i
		var entry := _check_ledger_entry(ledger[i], i + 1, path)
		if not entry.is_ok:
			return entry
		var date: Dictionary = SimDate.of(ledger[i]).value
		if SimDate.is_before(date, last) or SimDate.is_before(now, date):
			return _bad("ledger_date_out_of_order", path)
		last = date
		if i >= opening_size and not is_ledger_reference(ledger[i]["referenceId"], s, index):
			return _bad("unknown_reference", path + ".referenceId")
		var sum := Int64.add(cash, ledger[i]["amountCents"])
		if not sum.is_ok:
			return _bad("ledger_overflow", path)
		cash = sum.value
	if cash != finance["cashCents"]:
		return _bad("cash_not_reconciled", "state.finance.cashCents")
	return Result.success(null)


static func _check_ledger_entry(entry: Variant, expected: int, path: String) -> Result:
	if typeof(entry) != TYPE_DICTIONARY:
		return _bad("wrong_type", path)
	var shape := _exact_keys(entry, LEDGER_KEYS, path)
	if not shape.is_ok:
		return shape
	if typeof(entry["entry"]) != TYPE_INT or entry["entry"] != expected:
		return _bad("ledger_entry_not_sequential", path + ".entry")
	if not is_ledger_kind(entry["kind"]):
		return _bad("invalid_ledger_kind", path + ".kind")
	if typeof(entry["amountCents"]) != TYPE_INT:
		return _bad("wrong_type", path + ".amountCents")
	if not SimDate.of(entry).is_ok:
		return _bad("invalid_date", path)
	return Result.success(null)


static func is_ledger_kind(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and (v as String).length() <= StableId.MAX_LENGTH and _kind_pattern.search(v) != null


## Referência de lançamento novo: investidor do catálogo, a própria equipe ou
## uma instalação cujo ID já foi alocado (pode ter sido vendida depois).
static func is_ledger_reference(v: Variant, s: Dictionary, index: Dictionary) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	if (index["investorIds"] as Array).has(v) or v == s["team"]["id"]:
		return true
	var number := entity_number(v, "facility_instance")
	return number > 0 and number < s["nextEntitySequence"]


## Número alocado em "<namespace>:<decimal canônico>"; 0 se não for esse formato.
static func entity_number(id: Variant, id_namespace: String) -> int:
	if typeof(id) != TYPE_STRING or not (id as String).begins_with(id_namespace + ":"):
		return 0
	var number := Int64.parse_canonical_string((id as String).trim_prefix(id_namespace + ":"))
	return number.value if number.is_ok and number.value > 0 else 0


## Instalações atuais: IDs e tipos únicos, já alocados, nível até o máximo do
## catálogo e obrigatórias presentes. Opcional pode ter sido vendida.
static func _check_current_facilities(s: Dictionary, creation: Dictionary, index: Dictionary) -> Result:
	var opening := {}
	for f: Dictionary in creation["facilities"]:
		opening[f["id"]] = f
	var ids := {}
	var kinds := {}
	for i in (s["facilities"] as Array).size():
		var f: Dictionary = s["facilities"][i]
		var path := "state.facilities[%d]" % i
		var checked := _check_facility(f, opening, s, creation, index, path)
		if not checked.is_ok:
			return checked
		if ids.has(f["id"]) or kinds.has(f["facilityId"]):
			return _bad("duplicate_facility", path)
		ids[f["id"]] = true
		kinds[f["facilityId"]] = true
	for id: String in index["mandatoryFacilityIds"]:
		if not kinds.has(id):
			return _bad("mandatory_facility_missing", "state.facilities")
	return Result.success(null)


static func _check_facility(f: Dictionary, opening: Dictionary, s: Dictionary, creation: Dictionary, index: Dictionary,
		path: String) -> Result:
	var known: Variant = (index["facilities"] as Dictionary).get(f["facilityId"])
	if known == null:
		return _bad("unknown_reference", path + ".facilityId")
	if typeof(f["level"]) != TYPE_INT or f["level"] < 1 or f["level"] > known["maxLevel"]:
		return _bad("facility_level_out_of_range", path + ".level")
	if opening.has(f["id"]):
		var original: Dictionary = (opening[f["id"]] as Dictionary).duplicate()
		original["level"] = f["level"]  # só o nível de uma instalação da abertura pode mudar
		return Result.success(null) if ExactCompare.equals(f, original) else _bad("opening_changed", path)
	var number := entity_number(f["id"], "facility_instance")
	if number < creation["nextEntitySequence"] or number >= s["nextEntitySequence"]:
		return _bad("entity_id_not_allocated", path + ".id")
	if typeof(f["costCents"]) != TYPE_INT or f["costCents"] < 0:
		return _bad("invalid_cost", path + ".costCents")
	var acquired := SimDate.validate({"season": f["acquiredSeason"], "month": f["acquiredMonth"], "day": f["acquiredDay"]})
	if not acquired.is_ok or SimDate.is_before(acquired.value, SimDate.of(creation).value) \
			or SimDate.is_before(SimDate.of(s).value, acquired.value):
		return _bad("invalid_date", path)
	return Result.success(null)


static func _check_draft(draft: Variant, index: Dictionary, path: String) -> Result:
	if typeof(draft) != TYPE_DICTIONARY:
		return _bad("wrong_type", path)
	var shape := _exact_keys(draft, DRAFT_KEYS, path)
	if not shape.is_ok:
		return shape
	for k: String in DRAFT_KEYS:
		var field := validate_draft_value(k, draft[k], index)
		if not field.is_ok:
			return Result.failure(Result.INVALID_STATE, {"reason": field.context["reason"], "field": path + "." + k})
	return Result.success(null)


## Identidade, versão, fase, tipos exatos dos escalares, data e contador.
static func _check_scalars(s: Dictionary, index: Dictionary) -> Result:
	if not validate_career_id(s["careerId"]).is_ok:
		return _bad("invalid_career_id", "state.careerId")
	if typeof(s["catalogVersion"]) != TYPE_STRING:
		return _bad("wrong_type", "state.catalogVersion")
	if s["catalogVersion"] != index["catalogVersion"]:
		return _bad("catalog_version_mismatch", "state.catalogVersion")
	if typeof(s["phase"]) != TYPE_STRING:
		return _bad("wrong_type", "state.phase")
	if s["phase"] != PHASE_SETUP_PENDING and s["phase"] != PHASE_TEAM_CREATED:
		return _bad("unsupported_phase", "state.phase")
	for k in ["season", "month", "day", "reputation", "nextEntitySequence"]:
		if typeof(s[k]) != TYPE_INT:
			return _bad("wrong_type", "state." + k)
	if typeof(s["categoryId"]) != TYPE_STRING:
		return _bad("wrong_type", "state.categoryId")
	if s["month"] < 1 or s["month"] > 12 or s["day"] < 1 or s["day"] > DAYS_IN_MONTH[s["month"] - 1]:
		return _bad("invalid_date", "state.day")
	if s["nextEntitySequence"] < INITIAL_ENTITY_SEQUENCE:
		return _bad("invalid_entity_sequence", "state.nextEntitySequence")
	return Result.success(null)


## Na abertura (rascunho e instante da confirmação), data, categoria e
## reputação são os defaults do catálogo.
static func _check_defaults(s: Dictionary, defaults: Dictionary) -> Result:
	for k in ["season", "month", "day", "categoryId", "reputation"]:
		if s[k] != defaults[k]:
			return _bad("setup_defaults_mismatch", "state." + k)
	return Result.success(null)


## Na fase de rascunho: sem alocações de ID, sem equipe, finanças nem
## instalações (DEV-005 §2).
static func _check_setup(s: Dictionary) -> Result:
	if s["nextEntitySequence"] != INITIAL_ENTITY_SEQUENCE:
		return _bad("setup_has_allocations", "state.nextEntitySequence")
	if s["team"] != null:
		return _bad("setup_has_team", "state.team")
	if s["finance"] != null:
		return _bad("setup_has_finance", "state.finance")
	if typeof(s["facilities"]) != TYPE_ARRAY or not (s["facilities"] as Array).is_empty():
		return _bad("setup_has_facilities", "state.facilities")
	return Result.success(null)


## Fase team_created (DEV-006 §2): formas exatas e, depois, revalidação por
## RECONSTRUÇÃO — a seleção é extraída do próprio estado (identidade,
## investidor, centros), validada como rascunho e passada pelo mesmo
## construtor da confirmação; o resultado tem de ser exatamente igual
## (ExactCompare). Assim preço, saldo, meta, IDs, níveis, sede, contador e
## livro-caixa falsificados não passam.
static func _check_team_created(s: Dictionary, index: Dictionary) -> Result:
	if s["draft"] != null:
		return _bad("created_has_draft", "state.draft")
	var shape := _check_created_shapes(s)
	if not shape.is_ok:
		return shape
	var selection := CareerCreation.selection_of(s, index)
	var draft := _check_draft(selection, index, "state.team")
	if not draft.is_ok:
		return draft
	var base: Dictionary = s.duplicate(true)
	base["phase"] = PHASE_SETUP_PENDING
	base["draft"] = selection
	base["team"] = null
	base["finance"] = null
	base["facilities"] = []
	base["nextEntitySequence"] = INITIAL_ENTITY_SEQUENCE
	var rebuilt := CareerCreation.build_team_state(base, index, false)  # UX-INV-01: exigência só na criação
	if not rebuilt.is_ok:
		return Result.failure(Result.INVALID_STATE, {"reason": "team_state_unbuildable", "field": "state.team",
				"cause": rebuilt.context.get("reason", "")})
	var diff := ExactCompare.first_difference(rebuilt.value, s, "state")
	if not diff.is_empty():
		return _bad("team_state_mismatch", diff)
	return Result.success(s)


static func _check_created_shapes(s: Dictionary) -> Result:
	for pair in [["team", TEAM_KEYS], ["finance", FINANCE_KEYS]]:
		if typeof(s[pair[0]]) != TYPE_DICTIONARY:
			return _bad("wrong_type", "state." + pair[0])
		var r := _exact_keys(s[pair[0]], pair[1], "state." + pair[0])
		if not r.is_ok:
			return r
	var inv: Variant = s["team"]["initialInvestor"]
	if typeof(inv) != TYPE_DICTIONARY:
		return _bad("wrong_type", "state.team.initialInvestor")
	var inv_shape := _exact_keys(inv, INVESTOR_KEYS, "state.team.initialInvestor")
	if not inv_shape.is_ok:
		return inv_shape
	if typeof(s["facilities"]) != TYPE_ARRAY:
		return _bad("wrong_type", "state.facilities")
	for i in (s["facilities"] as Array).size():
		var f: Variant = s["facilities"][i]
		if typeof(f) != TYPE_DICTIONARY:
			return _bad("wrong_type", "state.facilities[%d]" % i)
		var fs := _exact_keys(f, FACILITY_KEYS, "state.facilities[%d]" % i)
		if not fs.is_ok:
			return fs
		if typeof(f["facilityId"]) != TYPE_STRING:
			return _bad("wrong_type", "state.facilities[%d].facilityId" % i)
	return Result.success(null)


## Valida um valor de rascunho (null limpa). Códigos: INVALID_ARGUMENT para
## formato, NOT_FOUND para referência inexistente.
static func validate_draft_value(key: String, v: Variant, index: Dictionary) -> Result:
	if key == "researchCenterIds":
		return _check_selection(v, index)  # Array obrigatório; [] = nenhum (null não limpa)
	if v == null:
		return Result.success(null)
	match key:
		"name":
			return TeamNamePolicy.check(v)
		"researchCenterIds":
			return _check_selection(v, index)
		"primaryColor", "secondaryColor":
			if typeof(v) != TYPE_STRING or _color_pattern.search(v) == null:
				return _arg("invalid_color")
			return Result.success(v)
		"countryId":
			return _check_ref(v, index["countryIds"])
		"symbolId":
			return _check_ref(v, index["symbolIds"])
		"liveryId":
			return _check_ref(v, index["liveryIds"])
		"investorId":
			var r := _check_ref(v, index["investorIds"])
			if not r.is_ok:
				return r
			if not (index["initialInvestorIds"] as Array).has(v):
				return _arg("investor_not_initial_offer")
			return r
	return _arg("unknown_draft_field")


## Seleção de centros: Array de IDs String únicos, todos selecionáveis na
## criação (recorte DEV-006), na ordem canônica do catálogo. Obrigatórias
## (já incluídas) e indisponíveis são recusadas. Sem reordenação silenciosa.
static func _check_selection(v: Variant, index: Dictionary) -> Result:
	if typeof(v) != TYPE_ARRAY:
		return _arg("selection_not_array")
	var selectable: Array = index["selectableFacilityIds"]
	var last := -1
	var seen := {}
	for id in v:
		if typeof(id) != TYPE_STRING:
			return _arg("invalid_reference")
		if seen.has(id):
			return _arg("duplicate_selection")
		seen[id] = true
		if (index["mandatoryFacilityIds"] as Array).has(id):
			return _arg("mandatory_facility_not_selectable")
		if (index["unavailableFacilityIds"] as Array).has(id):
			return _arg("facility_unavailable_in_creation")
		var pos := selectable.find(id)
		if pos < 0:
			return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference"})
		if pos < last:
			return _arg("selection_not_canonical")
		last = pos
	return Result.success(v)


static func _check_ref(v: Variant, ids: Array) -> Result:
	if typeof(v) != TYPE_STRING or not StableId.is_valid(v):
		return _arg("invalid_reference")
	if not ids.has(v):
		return Result.failure(Result.NOT_FOUND, {"reason": "unknown_reference"})
	return Result.success(v)


static func _exact_keys(d: Dictionary, keys: Array[String], path: String) -> Result:
	for k in d.keys():
		if typeof(k) != TYPE_STRING:
			return _bad("key_not_string", path)
		if not keys.has(k):
			return _bad("unexpected_field", path)  # sem ecoar a chave recebida (C02)
	for k in keys:
		if not d.has(k):
			return _bad("missing_field", "%s.%s" % [path, k])
	return Result.success(null)


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})


static func _arg(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})


## Conversão explícita v1 -> v2 (snapshot do DEV-005). Valida o FORMATO
## ANTIGO antes de converter: fase setup_pending e rascunho com exatamente as
## sete chaves v1. Só acrescenta `researchCenterIds: []` (nenhuma seleção);
## não inventa capital nem escolhas. O resultado passa depois pela validação
## v2 completa.
##
## Incompatibilidade explícita (C02): um nome aceito pela regra do DEV-005
## mas recusado pela política atual (TeamNamePolicy) NÃO é limpo nem
## normalizado. A restauração falha com INVALID_STATE
## {reason: "v1_name_incompatible", field: "state.draft.name",
##  cause: <motivo da política>, action: "keep_snapshot_start_new_career"};
## o snapshot recebido não é alterado e a sessão atual segue intacta.
static func upgrade_v1_state(state: Variant) -> Result:
	if typeof(state) != TYPE_DICTIONARY or not PlainData.validate(state).is_ok:
		return _bad("state_not_plain", "state")
	var shape := _exact_keys(state, STATE_KEYS, "state")
	if not shape.is_ok:
		return shape
	if state["phase"] != PHASE_SETUP_PENDING:
		return _bad("unsupported_phase", "state.phase")
	if typeof(state["draft"]) != TYPE_DICTIONARY:
		return _bad("wrong_type", "state.draft")
	var draft_shape := _exact_keys(state["draft"], DRAFT_KEYS_V1, "state.draft")
	if not draft_shape.is_ok:
		return draft_shape
	var name_check := _v1_name_compatibility(state["draft"]["name"])
	if not name_check.is_ok:
		return name_check
	var out: Dictionary = (state as Dictionary).duplicate(true)
	out["draft"]["researchCenterIds"] = []
	return Result.success(out)



## Regra de nome do DEV-005 (v1), reproduzida só para distinguir "nome que
## v1 aceitava e a política atual recusa" de "nome que já era inválido".
static func _dev005_name_ok(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	var s: String = v
	if s.is_empty() or s.length() > NAME_MAX_LENGTH or s.strip_edges() != s:
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x20 or (c >= 0x7F and c <= 0x9F) or c == 0x2028 or c == 0x2029:
			return false
	return true


static func _v1_name_compatibility(v: Variant) -> Result:
	if v == null:
		return Result.success(null)
	var policy := TeamNamePolicy.check(v)
	if policy.is_ok or not _dev005_name_ok(v):
		return Result.success(null)  # válido, ou já inválido em v1 (validação v2 informa)
	return Result.failure(Result.INVALID_STATE, {"reason": "v1_name_incompatible", "field": "state.draft.name",
			"cause": policy.context["reason"], "action": "keep_snapshot_start_new_career"})
