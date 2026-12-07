extends RefCounted
## Contrato de identificador estável (032A.09).
## - String não vazia, opaca, sensível a maiúsculas/minúsculas, comparação exata.
## - Independente do nome exibido e do idioma; nunca derivada de índice de lista,
##   relógio ou aleatoriedade.
## - Namespace opcional separado por ":" (ex.: "fixture:alpha").
## - Validação com início/fim absolutos (\A ... \z): quebras de linha finais,
##   CR, espaços e tabulações nunca são aceitos (DEV-002-C03).
## - Caracteres permitidos: letras ASCII, dígitos, "_", "-", "." e ":" como separador;
##   cada segmento começa por letra ou dígito; até 128 caracteres.
## IDs de catálogo são autorados (DEV-004); IDs de entidades de carreira terão
## contador persistível (DEV-005).

const Result := preload("res://core/contracts/result.gd")

const MAX_LENGTH := 128
const NAMESPACE_SEPARATOR := ":"

static var _pattern: RegEx = RegEx.create_from_string(
	"\\A[A-Za-z0-9][A-Za-z0-9_.-]*(?::[A-Za-z0-9][A-Za-z0-9_.-]*)*\\z")


static func validate(id: Variant) -> Result:
	if typeof(id) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "not_string"})
	var s: String = id
	if s.is_empty():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "empty"})
	if s.length() > MAX_LENGTH:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "too_long", "length": s.length()})
	if _pattern.search(s) == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_characters", "id": s})
	return Result.success(s)


static func is_valid(id: Variant) -> bool:
	return validate(id).is_ok


## Comparação exata (sem normalização de caixa ou espaços).
static func equals(a: String, b: String) -> bool:
	return a == b


## Namespace (tudo antes do último ":"), ou "" se não houver.
static func namespace_of(id: String) -> String:
	var i := id.rfind(NAMESPACE_SEPARATOR)
	return "" if i < 0 else id.substr(0, i)
