extends RefCounted
## Evento de domínio (DEV-011 §5.4):
## {type: String, source: String, ordinal: int, at: SimDate, payload: Dictionary}.
##
## O emissor devolve só o rascunho {type, payload}. `source`, `ordinal` e `at`
## são impostos pela transação: um rascunho que traga qualquer outra chave é
## recusado. Evento não é persistido nem é fonte de verdade.

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")

const DRAFT_KEYS: Array[String] = ["type", "payload"]
const MAX_TYPE_LENGTH := 128

static var _type_pattern: RegEx = RegEx.create_from_string("\\A([a-z0-9][a-z0-9_]*)\\.([a-z0-9][a-z0-9_]*)\\z")


static func is_valid_type(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and (v as String).length() <= MAX_TYPE_LENGTH and _type_pattern.search(v) != null


## Emissor declarado no tipo ("economy.debited" -> "economy"); "" se inválido.
static func source_of(type: Variant) -> String:
	if not is_valid_type(type):
		return ""
	return _type_pattern.search(type).get_string(1)


## Confere o rascunho contra os tipos que o emissor declarou em `publishes`.
static func check_draft(draft: Variant, declared: Array) -> Result:
	if typeof(draft) != TYPE_DICTIONARY:
		return _bad("event_not_dictionary")
	var d: Dictionary = draft
	if d.size() != DRAFT_KEYS.size() or not d.has("type") or not d.has("payload"):
		return _bad("event_shape_invalid")
	if not is_valid_type(d["type"]):
		return _bad("event_type_invalid")
	if not declared.has(d["type"]):
		return _bad("event_not_declared")
	if typeof(d["payload"]) != TYPE_DICTIONARY or not PlainData.validate(d["payload"]).is_ok:
		return _bad("event_payload_not_plain")
	return Result.success(null)


## Monta o evento a partir de um rascunho já conferido (cópia do payload).
static func build(draft: Dictionary, source: String, ordinal: int, at: Dictionary) -> Result:
	if source.is_empty() or source_of(draft["type"]) != source:
		return _bad("event_source_mismatch")
	if ordinal < 1:
		return _bad("event_ordinal_invalid")
	var date := SimDate.validate(at)
	if not date.is_ok:
		return _bad("event_date_invalid")
	return Result.success({"type": draft["type"], "source": source, "ordinal": ordinal, "at": date.value,
			"payload": (draft["payload"] as Dictionary).duplicate(true)})


static func _bad(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": "event"})
