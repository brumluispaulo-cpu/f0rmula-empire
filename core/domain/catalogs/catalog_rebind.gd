extends RefCounted
## Reassociação de catálogo (DEV-012 §7, K1): um save gravado com uma versão
## anterior admitida passa a usar o conjunto vigente. Pura: sem IO e sem
## alterar a entrada; quem chama decide o que fazer com a cópia devolvida.
##
## 1. A versão corrente do estado precisa ser a vigente ou estar em
##    `compatibleFrom`; senão INVALID_STATE `catalog_version_mismatch`, que o
##    armazenamento já trata como slot incompatível.
## 2. A origem gravada na prova precisa estar em `recognizedOrigins`; senão
##    NOT_IMPLEMENTED `unknown_creation_origin`. A prova nunca é reescrita.
## 3. Na cópia, só `state.catalogVersion` muda.
## As conferências de prova, estado e seções vêm depois, em CareerSnapshot; uma
## divergência encontrada após a reassociação passa por `mismatch`.

const Result := preload("res://core/contracts/result.gd")
const CatalogContentRules := preload("res://core/domain/catalogs/catalog_content_rules.gd")

const VERSION_KEY := "catalogVersion"


## {state: estado a validar (cópia, se reassociado), rebound: bool}.
## Forma inválida de `state` ou `creation` segue adiante sem mudança: quem
## valida a forma é o passo seguinte, com o motivo próprio.
static func resolve(state: Variant, creation: Variant, current_version: String) -> Result:
	if typeof(state) != TYPE_DICTIONARY or typeof(state.get(VERSION_KEY)) != TYPE_STRING:
		return Result.success({"state": state, "rebound": false})
	var rebound: bool = state[VERSION_KEY] != current_version
	if rebound and not CatalogContentRules.compatible_from(current_version).has(state[VERSION_KEY]):
		return Result.failure(Result.INVALID_STATE, {"reason": "catalog_version_mismatch", "field": "state.catalogVersion"})
	if typeof(creation) == TYPE_DICTIONARY and typeof(creation.get(VERSION_KEY)) == TYPE_STRING \
			and not CatalogContentRules.recognized_origins(current_version).has(creation[VERSION_KEY]):
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "unknown_creation_origin",
				"field": "snapshot.payload.creation.catalogVersion"})
	if not rebound:
		return Result.success({"state": state, "rebound": false})
	var copy: Dictionary = (state as Dictionary).duplicate(true)
	copy[VERSION_KEY] = current_version
	return Result.success({"state": copy, "rebound": true})


## Falha de validação de um save reassociado: não dá para afirmar que o arquivo
## está corrompido (o conjunto mudou sob ele), então o slot fica incompatível e
## preservado. Versão desconhecida e defeito de módulo mantêm o próprio código.
static func mismatch(failure: Result) -> Result:
	if not [Result.INVALID_STATE, Result.INVALID_ARGUMENT].has(failure.code):
		return failure
	return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "catalog_rebind_mismatch",
			"field": str(failure.context.get("field", "")), "cause": str(failure.context.get("reason", failure.code))})
