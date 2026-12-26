extends RefCounted
## Alocador puro de IDs de entidades da carreira (DEV-005 §5, 032A.09).
##
## - Contador único por carreira (`nextEntitySequence` no estado), int64 >= 1.
## - Emite "<namespace>:<decimal canônico do contador>" e avança com
##   Int64.add verificado. Sem wrap: com o contador em INT64_MAX não há como
##   avançar, então devolve OVERFLOW sem emitir ID.
## - IDs nunca são reaproveitados: o contador só cresce. Não usa nome do
##   usuário, hora, índice de array nem RNG.
## - Namespace em allowlist técnica. Puro: recebe o contador e devolve o novo
##   valor; quem chama aplica na CÓPIA DE TRABALHO de um comando, de modo que
##   uma falha do comando descarta a reserva sem mexer no contador confirmado.
## Nesta entrega nenhum comando aloca IDs (o rascunho não consome o contador);
## a criação de equipe e instalações (DEV-006) será o primeiro consumidor.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")

const NAMESPACES: Array[String] = ["team", "facility_instance", "obligation", "sponsor_offer", "sponsor_contract", "loan",
		"facility_work", "person", "staff_contract", "market_offer", "academy_funding"]
## Os que um lançamento do razão pode citar (DEV-014 §4.2, A8). Lista fechada:
## cada entrega que criar um namespace citável o acrescenta aqui.
const LEDGER_NAMESPACES: Array[String] = ["facility_instance", "obligation", "sponsor_contract", "loan", "facility_work",
		"staff_contract", "academy_funding"]
const _SAFE_DIGITS := 18  # sempre cabe em int64


## Resultado: {"id": String, "next": int}.
static func allocate(counter: Variant, id_namespace: Variant) -> Result:
	if typeof(id_namespace) != TYPE_STRING or not NAMESPACES.has(id_namespace):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "namespace_not_allowed", "field": "namespace"})
	if typeof(counter) != TYPE_INT or counter < 1:
		return Result.failure(Result.INVALID_STATE, {"reason": "invalid_entity_sequence", "field": "nextEntitySequence"})
	var next := Int64.add(counter, 1)
	if not next.is_ok:
		return Result.failure(Result.OVERFLOW, {"reason": "entity_sequence_overflow", "field": "nextEntitySequence"})
	var id := "%s:%s" % [id_namespace, Int64.to_canonical_string(counter)]
	if not StableId.is_valid(id):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "invalid_generated_id"})
	return Result.success({"id": id, "next": next.value})


## Aloca vários IDs de uma vez, tudo-ou-nada. Resultado: {"ids": Array[String], "next": int}.
static func allocate_many(counter: Variant, namespaces: Array) -> Result:
	var ids: Array[String] = []
	var current: Variant = counter
	for ns in namespaces:
		var r := allocate(current, ns)
		if not r.is_ok:
			return r
		ids.append(r.value["id"])
		current = r.value["next"]
	return Result.success({"ids": ids, "next": current})


## Número alocado em "<namespace>:<decimal canônico>"; 0 se não for esse formato.
static func entity_number(id: Variant, id_namespace: String) -> int:
	if typeof(id) != TYPE_STRING or not (id as String).begins_with(id_namespace + ":"):
		return 0
	var digits := (id as String).trim_prefix(id_namespace + ":")
	# Caminho curto: a conferência das pessoas lê centenas de IDs por passo.
	if digits.length() <= _SAFE_DIGITS:
		var short := digits.to_int()
		return short if short > 0 and str(short) == digits else 0
	var number := Int64.parse_canonical_string(digits)
	return number.value if number.is_ok and number.value > 0 else 0
