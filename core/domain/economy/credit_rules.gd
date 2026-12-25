extends RefCounted
## Recorte de `catalog:credit` que o módulo `economy` recebe (DEV-017 §4.5 e
## §4.6): juros, prazos, limite, principal mínimo, máximo de
## empréstimos ativos e marcos do atraso. Puro.

const Result := preload("res://core/contracts/result.gd")
const PlainData := preload("res://core/domain/values/plain_data.gd")

const KEYS: Array[String] = ["monthlyInterestBp", "termsMonths", "debtLimitBp", "minimumPrincipalCents", "maxActiveLoans",
		"crisisDays", "insolvencyDays"]
## Única política implementada (029A.20 a 029A.24).
const SUPPORTED_POLICY := {"multipleLoans": true, "earlyRepaymentReducesFutureInterest": true, "status": "active"}


## Recorte a partir do payload lógico do catálogo, já validado pelo leitor.
static func slice_from(credit: Dictionary) -> Result:
	var item: Dictionary = credit["items"][0]
	for key: String in SUPPORTED_POLICY:
		if item[key] != SUPPORTED_POLICY[key]:
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "credit_policy_unsupported", "field": key})
	if item["monthlyInterestBp"] < 1:  # a fórmula da parcela divide pela taxa
		return Result.failure(Result.INVALID_STATE, {"reason": "credit_interest_not_positive", "field": "monthlyInterestBp"})
	var rules := {}
	for key in KEYS:
		rules[key] = item[key]
	PlainData.seal(rules)
	return Result.success(rules)
