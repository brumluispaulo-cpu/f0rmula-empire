extends RefCounted
## Resultado uniforme de comandos, consultas, portas e utilitários.
## Imutável por convenção: produzido pelos construtores estáticos e não alterado depois.
## `code` é estável e técnico (não é texto de interface). `message_key` é uma chave
## para tradução futura (DEV-009); vazia quando não houver mensagem ao jogador.

const OK := "OK"
const INVALID_ARGUMENT := "INVALID_ARGUMENT"
const NOT_FOUND := "NOT_FOUND"
const INVALID_STATE := "INVALID_STATE"
const CONFLICT := "CONFLICT"
const NOT_IMPLEMENTED := "NOT_IMPLEMENTED"
const INTERNAL_ERROR := "INTERNAL_ERROR"
const OVERFLOW := "OVERFLOW"

const ALL_CODES: Array[String] = [
	OK, INVALID_ARGUMENT, NOT_FOUND, INVALID_STATE, CONFLICT,
	NOT_IMPLEMENTED, INTERNAL_ERROR, OVERFLOW,
]

var is_ok: bool = false
var code: String = INTERNAL_ERROR
var value: Variant = null
var context: Dictionary = {}
var message_key: String = ""


static func success(result_value: Variant = null) -> RefCounted:
	var r := new()
	r.is_ok = true
	r.code = OK
	r.value = result_value
	return r


static func failure(error_code: String, error_context: Dictionary = {}, key: String = "") -> RefCounted:
	assert(error_code != OK and ALL_CODES.has(error_code), "código de resultado desconhecido: %s" % error_code)
	var r := new()
	r.is_ok = false
	r.code = error_code
	r.context = error_context.duplicate(true)
	r.message_key = key
	return r


func _to_string() -> String:
	if is_ok:
		return "Result(OK, %s)" % [value]
	return "Result(%s, %s)" % [code, context]
