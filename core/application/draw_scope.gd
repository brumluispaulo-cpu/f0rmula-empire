extends RefCounted
## Invólucro de sorteio com escopo (DEV-005 / R04). É o único acesso de um
## manipulador de comando à fonte aleatória: `context["random"]`.
##
## - Expõe apenas next_int(bound) e next_unit_float(), ambos em Result.
## - Não expõe capture/restore/next_state nem a fonte (não há getter).
## - A sessão chama close() logo depois que o manipulador retorna, antes de
##   avaliar o resultado, em todo caminho (sucesso, erro, null, inválido).
##   close() solta a referência à fonte; chamadas posteriores devolvem
##   INVALID_STATE sem consumir nada.
## - Result malformado da fonte vira INTERNAL_ERROR (`random_port_malformed_result`);
##   valor fora de [0, bound) ou de [0, 1) vira INTERNAL_ERROR
##   (`random_port_value_out_of_range`); bound não int ou < 1: INVALID_ARGUMENT.
##
## Limite: o GDScript não tem privacidade forte. Isto evita vazamento ACIDENTAL
## pela API (guardar o objeto e sortear depois), não é sandbox contra código
## interno malicioso, que poderia ler campos com get(). Ver ESTADO-DA-CARREIRA.md.

const Result := preload("res://core/contracts/result.gd")
const RandomSourcePort := preload("res://core/contracts/ports/random_source_port.gd")

var _source: RandomSourcePort = null
var _open: bool = false


static func open(source: RandomSourcePort) -> RefCounted:
	var scope := new()
	scope._source = source
	scope._open = source != null
	return scope


func is_open() -> bool:
	return _open


func close() -> void:
	_open = false
	_source = null


func next_int(bound: Variant) -> Result:
	if not _open:
		return _closed()
	if typeof(bound) != TYPE_INT or bound < 1:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_bound"})
	var checked := _checked(_source.next_int(bound), TYPE_INT)
	# DEV-005-C02: "sucesso" fora de [0, bound) viola o contrato da porta.
	if checked.is_ok and (checked.value < 0 or checked.value >= bound):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_port_value_out_of_range"})
	return checked


func next_unit_float() -> Result:
	if not _open:
		return _closed()
	var r: Variant = _source.next_unit_float()
	var checked := _checked(r, TYPE_FLOAT)
	if checked.is_ok and (is_nan(checked.value) or is_inf(checked.value) or checked.value < 0.0 or checked.value >= 1.0):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_port_value_out_of_range"})
	return checked


func _checked(r: Variant, value_type: int) -> Result:
	if not Result.is_wellformed(r):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_port_malformed_result"})
	if r.is_ok and typeof(r.value) != value_type:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "random_port_malformed_result"})
	return r


static func _closed() -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": "draw_scope_closed"})
