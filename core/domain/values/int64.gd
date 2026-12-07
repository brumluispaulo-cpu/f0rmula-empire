extends RefCounted
## Aritmética inteira de 64 bits com detecção de overflow ANTES da operação.
## O `int` do GDScript é int64 com overflow silencioso (wrap-around); por isso
## toda soma/subtração/multiplicação de valores de domínio passa por aqui.

const Result := preload("res://core/contracts/result.gd")

const MAX := 9223372036854775807
const MIN := -9223372036854775807 - 1


static func is_int(v: Variant) -> bool:
	return typeof(v) == TYPE_INT


static func add(a: int, b: int) -> Result:
	if (b > 0 and a > MAX - b) or (b < 0 and a < MIN - b):
		return Result.failure(Result.OVERFLOW, {"op": "add", "a": a, "b": b})
	return Result.success(a + b)


static func subtract(a: int, b: int) -> Result:
	if (b < 0 and a > MAX + b) or (b > 0 and a < MIN + b):
		return Result.failure(Result.OVERFLOW, {"op": "subtract", "a": a, "b": b})
	return Result.success(a - b)


static func multiply(a: int, b: int) -> Result:
	if a == 0 or b == 0:
		return Result.success(0)
	var overflow := false
	if a > 0:
		if b > 0:
			overflow = a > MAX / b
		else:
			overflow = b < MIN / a
	else:
		if b > 0:
			overflow = a < MIN / b
		else:
			overflow = a < MAX / b
	if overflow:
		return Result.failure(Result.OVERFLOW, {"op": "multiply", "a": a, "b": b})
	return Result.success(a * b)


static func negate(a: int) -> Result:
	if a == MIN:
		return Result.failure(Result.OVERFLOW, {"op": "negate", "a": a})
	return Result.success(-a)


## Representação textual decimal canônica de um int64: sem sinal "+",
## sem zeros à esquerda e sem "-0". Exata em toda a faixa, ao contrário de
## números JSON (perdem precisão acima de 2^53 - 1 ao passar por float).
static func to_canonical_string(v: int) -> String:
	return str(v)


## Âncoras absolutas (\A ... \z): "5\n" é rejeitado (DEV-002-C03).
static func parse_canonical_string(text: Variant) -> Result:
	if typeof(text) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "not_string"})
	var s: String = text
	var re := RegEx.create_from_string("\\A(-?)(0|[1-9][0-9]*)\\z")
	var m := re.search(s)
	if m == null or s == "-0":
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "not_canonical", "text": s})
	var negative := m.get_string(1) == "-"
	var digits := m.get_string(2)
	# Acumula em negativo para alcançar MIN sem overflow.
	var acc := 0
	for i in digits.length():
		var d := digits.unicode_at(i) - 48
		var mul := multiply(acc, 10)
		if not mul.is_ok:
			return Result.failure(Result.OVERFLOW, {"text": s})
		var sub := subtract(mul.value, d)
		if not sub.is_ok:
			return Result.failure(Result.OVERFLOW, {"text": s})
		acc = sub.value
	if negative:
		return Result.success(acc)
	var neg := negate(acc)
	if not neg.is_ok:
		return Result.failure(Result.OVERFLOW, {"text": s})
	return Result.success(neg.value)
