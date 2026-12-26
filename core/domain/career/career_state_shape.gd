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
## {careerId: String, modality: "formula", catalogVersion: String, phase: "setup_pending",
##  season: int, month: int, day: int, categoryId: String, reputation: int,
##  nextEntitySequence: int, draft: Dictionary, team: null, finance: null,
##  facilities: [], endedAt: null}
## `modality` (DEV-026A §4.6): modalidade da carreira, fixada na criação.
## `endedAt` (DEV-017 §4.6): instante em que a insolvência encerrou a carreira;
## null enquanto ela segue. Encerrada, só consultas e save funcionam.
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
const TeamNamePolicy := preload("res://core/domain/career/team_name_policy.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")

const STATE_VERSION := 2
const PHASE_SETUP_PENDING := "setup_pending"
const PHASE_TEAM_CREATED := "team_created"
const CAREER_NAMESPACE := "career"
const INITIAL_ENTITY_SEQUENCE := 1
## Única modalidade conhecida (GDD-CONSOLIDADO §13B.1). O nome exibido vem da localização.
const MODALITY := "modality"
const MODALITY_FORMULA := "formula"
## Teto técnico provisório (não é a regra final de nome do DEV-006).
const NAME_MAX_LENGTH := TeamNamePolicy.MAX_LENGTH
const DAYS_IN_MONTH := SimDate.DAYS_IN_MONTH  # fonte única: SimDate (DEV-011)

const STATE_KEYS: Array[String] = ["careerId", MODALITY, "catalogVersion", "phase", "season", "month", "day", "categoryId",
		"reputation", "nextEntitySequence", "draft", "team", "finance", "facilities", "endedAt"]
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
const CAREER_END := "careerEnd"
const BASE_OWNERS := {DATE: "calendar", CATEGORY: "", REPUTATION: "commercial", FINANCE: "economy",
		FACILITIES: "facilities", CAREER_END: "economy"}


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
		MODALITY: MODALITY_FORMULA,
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
		"endedAt": null,
	}


static func validate_career_id(v: Variant) -> Result:
	if typeof(v) != TYPE_STRING or not StableId.is_valid(v) or StableId.namespace_of(v) != CAREER_NAMESPACE:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_career_id", "field": "careerId"})
	return Result.success(v)


## Identidade, versão, fase, tipos exatos dos escalares, data e contador.
static func check_scalars(s: Dictionary, index: Dictionary) -> Result:
	if not validate_career_id(s["careerId"]).is_ok:
		return bad("invalid_career_id", "state.careerId")
	if typeof(s[MODALITY]) != TYPE_STRING:
		return bad("wrong_type", "state.modality")
	if s[MODALITY] != MODALITY_FORMULA:
		return bad("modality_unknown", "state.modality")  # num save, CareerSnapshot já o recusou como incompatível
	if typeof(s["catalogVersion"]) != TYPE_STRING:
		return bad("wrong_type", "state.catalogVersion")
	if s["catalogVersion"] != index["catalogVersion"]:
		return bad("catalog_version_mismatch", "state.catalogVersion")
	if typeof(s["phase"]) != TYPE_STRING:
		return bad("wrong_type", "state.phase")
	if s["phase"] != PHASE_SETUP_PENDING and s["phase"] != PHASE_TEAM_CREATED:
		return bad("unsupported_phase", "state.phase")
	for k in ["season", "month", "day", "reputation", "nextEntitySequence"]:
		if typeof(s[k]) != TYPE_INT:
			return bad("wrong_type", "state." + k)
	if typeof(s["categoryId"]) != TYPE_STRING:
		return bad("wrong_type", "state.categoryId")
	if s["month"] < 1 or s["month"] > 12 or s["day"] < 1 or s["day"] > DAYS_IN_MONTH[s["month"] - 1]:
		return bad("invalid_date", "state.day")
	if s["nextEntitySequence"] < INITIAL_ENTITY_SEQUENCE:
		return bad("invalid_entity_sequence", "state.nextEntitySequence")
	return Result.success(null)


## Compara a fase conferindo antes o tipo: comparar outro tipo com texto é erro
## de script, e um save adulterado pode trazer qualquer valor aqui.
static func is_phase(v: Variant, phase: String) -> bool:
	return typeof(v) == TYPE_STRING and v == phase


static func check_created_shapes(s: Dictionary) -> Result:
	for pair in [["team", TEAM_KEYS], ["finance", FINANCE_KEYS]]:
		if typeof(s[pair[0]]) != TYPE_DICTIONARY:
			return bad("wrong_type", "state." + pair[0])
		var r := exact_keys(s[pair[0]], pair[1], "state." + pair[0])
		if not r.is_ok:
			return r
	var inv: Variant = s["team"]["initialInvestor"]
	if typeof(inv) != TYPE_DICTIONARY:
		return bad("wrong_type", "state.team.initialInvestor")
	var inv_shape := exact_keys(inv, INVESTOR_KEYS, "state.team.initialInvestor")
	if not inv_shape.is_ok:
		return inv_shape
	if typeof(s["facilities"]) != TYPE_ARRAY:
		return bad("wrong_type", "state.facilities")
	for i in (s["facilities"] as Array).size():
		var f: Variant = s["facilities"][i]
		if typeof(f) != TYPE_DICTIONARY:
			return bad("wrong_type", "state.facilities[%d]" % i)
		var fs := exact_keys(f, FACILITY_KEYS, "state.facilities[%d]" % i)
		if not fs.is_ok:
			return fs
		if typeof(f["facilityId"]) != TYPE_STRING:
			return bad("wrong_type", "state.facilities[%d].facilityId" % i)
	return Result.success(null)


static func exact_keys(d: Dictionary, keys: Array[String], path: String) -> Result:
	for k in d.keys():
		if typeof(k) != TYPE_STRING:
			return bad("key_not_string", path)
		if not keys.has(k):
			return bad("unexpected_field", path)  # sem ecoar a chave recebida (C02)
	for k in keys:
		if not d.has(k):
			return bad("missing_field", "%s.%s" % [path, k])
	return Result.success(null)


static func bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": field})
