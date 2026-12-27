extends RefCounted
## Estado corrente: a carreira depois da criação, conferida contra a prova, com
## um responsável por campo que evolui (DEV-011 §5.2.1). Puro.

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const InvestorAccess := preload("res://core/domain/career/investor_access.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const Shape := preload("res://core/domain/career/career_state_shape.gd")
const Opening := preload("res://core/domain/career/career_opening.gd")
const Ledger := preload("res://core/domain/career/career_ledger.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")


## Campo citado no erro quando o grupo tem outro nome.
const _FIELD_OF := {Shape.DATE: "day", Shape.CAREER_END: "endedAt"}


## Estado corrente contra a prova já validada. `evolvable` lista os grupos de
## campos que têm responsável registrado COM seção presente (evidência, B3);
## fora dela, o valor tem de ser igual ao da prova. No rascunho não há prova.
static func validate_current(state: Variant, creation: Variant, index: Dictionary, evolvable: Array) -> Result:
	if typeof(state) != TYPE_DICTIONARY or not Shape.is_phase((state as Dictionary).get("phase"), Shape.PHASE_TEAM_CREATED):
		if creation != null and typeof(state) == TYPE_DICTIONARY and Shape.is_phase(state.get("phase"), Shape.PHASE_SETUP_PENDING):
			return Shape.bad("setup_has_creation", "creation")
		return Opening.validate(state, index)
	if typeof(creation) != TYPE_DICTIONARY:
		return Shape.bad("creation_missing", "creation")
	if not PlainData.validate(state).is_ok:
		return Shape.bad("state_not_plain", "state")
	var s: Dictionary = state
	var shape := Shape.exact_keys(s, Shape.STATE_KEYS, "state")
	if not shape.is_ok:
		return shape
	for check: Callable in _current_checks(creation, index, evolvable, Ledger.check_current.bind(creation, index)):
		var checked: Result = check.call(s)
		if not checked.is_ok:
			return checked
	return Result.success(state)


static func _current_checks(creation: Dictionary, index: Dictionary, evolvable: Array, finance_check: Callable) -> Array[Callable]:
	return [Shape.check_scalars.bind(index), _check_identity_kept.bind(creation), _check_evidence.bind(creation, evolvable),
			_check_current_scalars.bind(creation, index), finance_check, _check_current_facilities.bind(creation, index)]


## PERF-011: true só se `state` passaria em `validate_current`, dado que
## `previous` já passou com a mesma prova. Tudo é conferido de novo, menos os
## lançamentos do razão que são os mesmos objetos de `previous`. Os dois já
## passaram por PlainData.seal.
static func proves_current(state: Dictionary, previous: Dictionary, creation: Variant, index: Dictionary, evolvable: Array) -> bool:
	if typeof(creation) != TYPE_DICTIONARY or previous["phase"] != Shape.PHASE_TEAM_CREATED \
			or not Shape.is_phase(state.get("phase"), Shape.PHASE_TEAM_CREATED) or not Shape.exact_keys(state, Shape.STATE_KEYS, "state").is_ok:
		return false
	return _current_checks(creation, index, evolvable, Ledger.check_growth.bind(previous, index)).all(
			func(check: Callable) -> bool: return check.call(state).is_ok)


## Fatos da abertura: nunca mudam (§5.2.1).
static func _check_identity_kept(s: Dictionary, creation: Dictionary) -> Result:
	if s["draft"] != null:
		return Shape.bad("created_has_draft", "state.draft")
	var shape := Shape.check_created_shapes(s)
	if not shape.is_ok:
		return shape
	for k in ["careerId", Shape.MODALITY, "team"]:
		if not ExactCompare.equals(s[k], creation[k]):
			return Shape.bad("opening_changed", "state." + k)
	for k in ["capitalReceivedCents", "infrastructureCostCents"]:
		if not ExactCompare.equals(s["finance"][k], creation["finance"][k]):
			return Shape.bad("opening_changed", "state.finance." + k)
	return Result.success(null)


## Todo campo diferente da prova precisa de um responsável com evidência.
static func _check_evidence(s: Dictionary, creation: Dictionary, evolvable: Array) -> Result:
	for group in changed_groups(s, creation):
		if not evolvable.has(group):
			return Shape.bad("change_without_owner", "state." + _FIELD_OF.get(group, group))
	return Result.success(null)


static func changed_groups(s: Dictionary, creation: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in SimDate.KEYS:
		if not ExactCompare.equals(s[k], creation[k]) and not out.has(Shape.DATE):
			out.append(Shape.DATE)
	for k in [Shape.CATEGORY, Shape.REPUTATION, Shape.FINANCE, Shape.FACILITIES, Shape.ENTITY_SEQUENCE]:
		if not ExactCompare.equals(s[k], creation[k]):
			out.append(k)
	if not ExactCompare.equals(s["endedAt"], creation["endedAt"]):
		out.append(Shape.CAREER_END)
	return out


static func _check_current_scalars(s: Dictionary, creation: Dictionary, index: Dictionary) -> Result:
	var now := SimDate.of(s)
	if not now.is_ok:
		return Shape.bad("invalid_date", "state.day")
	if SimDate.is_before(now.value, SimDate.of(creation).value):
		return Shape.bad("date_before_creation", "state.day")
	if not (index["categoryIds"] as Array).has(s["categoryId"]):
		return Shape.bad("unknown_reference", "state.categoryId")
	if s["reputation"] < 0 or s["reputation"] > InvestorAccess.MAX_REPUTATION:
		return Shape.bad("reputation_out_of_range", "state.reputation")
	if s["nextEntitySequence"] < creation["nextEntitySequence"]:
		return Shape.bad("entity_sequence_regressed", "state.nextEntitySequence")
	# O tempo para no fim da carreira: a data dele é sempre a atual.
	var ended: Variant = s["endedAt"]
	if ended != null and (not SimInstant.validate(ended).is_ok or not SimDate.equals(ended, now.value)):
		return Shape.bad("ended_at_invalid", "state.endedAt")
	return Result.success(null)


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
			return Shape.bad("duplicate_facility", path)
		ids[f["id"]] = true
		kinds[f["facilityId"]] = true
	for id: String in index["mandatoryFacilityIds"]:
		if not kinds.has(id):
			return Shape.bad("mandatory_facility_missing", "state.facilities")
	return Result.success(null)


static func _check_facility(f: Dictionary, opening: Dictionary, s: Dictionary, creation: Dictionary, index: Dictionary,
		path: String) -> Result:
	var known: Variant = (index["facilities"] as Dictionary).get(f["facilityId"])
	if known == null:
		return Shape.bad("unknown_reference", path + ".facilityId")
	if typeof(f["level"]) != TYPE_INT or f["level"] < 1 or f["level"] > known["maxLevel"]:
		return Shape.bad("facility_level_out_of_range", path + ".level")
	if opening.has(f["id"]):
		var original: Dictionary = (opening[f["id"]] as Dictionary).duplicate()
		original["level"] = f["level"]  # só o nível de uma instalação da abertura pode mudar
		return Result.success(null) if ExactCompare.equals(f, original) else Shape.bad("opening_changed", path)
	var number := Allocator.entity_number(f["id"], "facility_instance")
	if number < creation["nextEntitySequence"] or number >= s["nextEntitySequence"]:
		return Shape.bad("entity_id_not_allocated", path + ".id")
	if typeof(f["costCents"]) != TYPE_INT or f["costCents"] < 0:
		return Shape.bad("invalid_cost", path + ".costCents")
	# A obra é paga no pedido e entra na base com custo zero: só a abertura, que
	# vem da prova, tem custo (PEND-SEC020-06). Vale também na sessão viva.
	if f["costCents"] > 0:
		return Shape.bad("facility_cost_outside_opening", path + ".costCents")
	var acquired := SimDate.validate({"season": f["acquiredSeason"], "month": f["acquiredMonth"], "day": f["acquiredDay"]})
	if not acquired.is_ok or SimDate.is_before(acquired.value, SimDate.of(creation).value) \
			or SimDate.is_before(SimDate.of(s).value, acquired.value):
		return Shape.bad("invalid_date", path)
	return Result.success(null)
