extends RefCounted
## Forma dos pedidos ao núcleo econômico (DEV-014 §4.4 e §4.5): chaves exatas,
## tipos e valores positivos. A regra de negócio fica em team_economy.gd. Pedido
## malformado é defeito de quem pede e sempre falha, mesmo com `ifAffordable`.

const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

const CHARGE := {"kind": TYPE_STRING, "amountCents": TYPE_INT, "referenceId": TYPE_STRING, "key": TYPE_STRING}
const INCOME := CHARGE
const COMMITMENT := {"kind": TYPE_STRING, "key": TYPE_STRING, "voluntary": TYPE_BOOL, "installments": TYPE_ARRAY}
const INSTALLMENT := {"amountCents": TYPE_INT, "dueAt": TYPE_DICTIONARY, "phase": TYPE_STRING, "stopsTurn": TYPE_BOOL}
const CANCELLATION := {"key": TYPE_STRING}
const PREVIEW := {"kind": TYPE_STRING, "amountCents": TYPE_INT}
const IF_AFFORDABLE := {"ifAffordable": TYPE_BOOL}
const COMMITMENT_TOTAL := {"totalUntilSeasonEndCents": TYPE_INT}


static func check_charge(request: Variant) -> Result:
	return _check(request, CHARGE, IF_AFFORDABLE)


static func check_income(request: Variant) -> Result:
	return _check(request, INCOME)


static func check_cancellation(request: Variant) -> Result:
	return _check(request, CANCELLATION)


static func check_commitment(request: Variant) -> Result:
	var shape := _check(request, COMMITMENT, IF_AFFORDABLE)
	if not shape.is_ok:
		return shape
	if (request["installments"] as Array).is_empty():
		return _bad("installments_empty", "installments")
	for installment: Variant in request["installments"]:
		var checked := _check(installment, INSTALLMENT)
		if not checked.is_ok:
			return checked
	return Result.success(null)


## `totalUntilSeasonEndCents` pode ser zero: compromisso que só vence depois.
static func check_preview(request: Variant) -> Result:
	var shape := _check(request, PREVIEW, COMMITMENT_TOTAL)
	if shape.is_ok and request.get("totalUntilSeasonEndCents", 0) < 0:
		return _bad("amount_not_positive", "totalUntilSeasonEndCents")
	return shape


static func _check(request: Variant, required: Dictionary, optional: Dictionary = {}) -> Result:
	if typeof(request) != TYPE_DICTIONARY:
		return _bad("request_not_dictionary", "request")
	for key: Variant in request:
		if not required.has(key) and not optional.has(key):
			return _bad("unexpected_field", "request")
		if typeof(request[key]) != required.get(key, optional.get(key)):
			return _bad("wrong_type", str(key))
	for key: String in required:
		if not request.has(key):
			return _bad("missing_field", key)
	if request.has("amountCents") and request["amountCents"] <= 0:
		return _bad("amount_not_positive", "amountCents")
	if request.has("key") and not StableId.is_valid(request["key"]):
		return _bad("invalid_key", "key")
	return Result.success(null)


static func _bad(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
