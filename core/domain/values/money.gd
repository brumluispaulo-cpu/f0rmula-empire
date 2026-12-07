extends RefCounted
## Dinheiro do jogo: int64 em centavos do dólar do jogo (032A.10).
## Nunca float. Formatação e entrada decimal são técnicas (ponto como separador);
## a localização para o jogador é responsabilidade da UI (DEV-009).
## Não define regras econômicas: nenhuma política de arredondamento é padrão,
## quem chama escolhe uma explicitamente.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

const CENTS_PER_UNIT := 100

## Políticas de arredondamento (códigos estáveis).
const ROUND_TRUNCATE := "TRUNCATE"                       # em direção a zero
const ROUND_FLOOR := "FLOOR"                             # em direção a -infinito
const ROUND_CEIL := "CEIL"                               # em direção a +infinito
const ROUND_HALF_AWAY_FROM_ZERO := "HALF_AWAY_FROM_ZERO" # mais próximo; empate se afasta de zero
const ROUND_HALF_EVEN := "HALF_EVEN"                     # mais próximo; empate vai para o par
const ROUNDING_POLICIES: Array[String] = [
	ROUND_TRUNCATE, ROUND_FLOOR, ROUND_CEIL, ROUND_HALF_AWAY_FROM_ZERO, ROUND_HALF_EVEN,
]


## Valida um valor em centavos vindo de fronteira (comando, JSON futuro etc.).
## Aceita somente int; float é rejeitado mesmo quando inteiro (ex.: 1.0).
static func from_cents(v: Variant, allow_negative: bool) -> Result:
	if typeof(v) != TYPE_INT:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "not_int", "type": type_string(typeof(v))})
	if not allow_negative and v < 0:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "negative_not_allowed", "value": v})
	return Result.success(v)


## Converte texto decimal técnico em centavos, de forma exata.
## Formato: [-]dígitos[.d|.dd]. Sem "+", espaços, vírgula, expoente, 3ª casa decimal
## nem quebra de linha final (âncoras absolutas \A ... \z, DEV-002-C03).
static func parse_decimal(text: Variant, allow_negative: bool) -> Result:
	if typeof(text) != TYPE_STRING:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "not_string"})
	var s: String = text
	var re := RegEx.create_from_string("\\A(-?)([0-9]+)(?:\\.([0-9]{1,2}))?\\z")
	var m := re.search(s)
	if m == null:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_format", "text": s})
	var negative := m.get_string(1) == "-"
	if negative and not allow_negative:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "negative_not_allowed", "text": s})
	var units_text := m.get_string(2)
	var frac_text := m.get_string(3)
	if frac_text.length() == 1:
		frac_text += "0"
	var frac := 0 if frac_text.is_empty() else frac_text.to_int()
	# Acumula em negativo (faixa de MIN é maior que a de MAX).
	var acc := 0
	for i in units_text.length():
		var step := Int64.multiply(acc, 10)
		if step.is_ok:
			step = Int64.subtract(step.value, units_text.unicode_at(i) - 48)
		if not step.is_ok:
			return Result.failure(Result.OVERFLOW, {"text": s})
		acc = step.value
	var cents := Int64.multiply(acc, CENTS_PER_UNIT)
	if cents.is_ok:
		cents = Int64.subtract(cents.value, frac)
	if not cents.is_ok:
		return Result.failure(Result.OVERFLOW, {"text": s})
	if negative:
		return Result.success(cents.value)
	var positive := Int64.negate(cents.value)
	if not positive.is_ok:
		return Result.failure(Result.OVERFLOW, {"text": s})
	return Result.success(positive.value)


## Texto decimal técnico canônico, sempre com duas casas ("-12.05", "0.00").
## Exato em toda a faixa int64, incluindo MIN.
static func to_decimal_string(cents: int) -> String:
	var units := cents / CENTS_PER_UNIT  # trunca em direção a zero
	var rest := cents % CENTS_PER_UNIT   # sinal acompanha o dividendo
	var sign := "-" if cents < 0 else ""
	var units_text := str(units).trim_prefix("-")
	return "%s%s.%02d" % [sign, units_text, absi(rest)]


static func add(a: int, b: int) -> Result:
	return Int64.add(a, b)


static func subtract(a: int, b: int) -> Result:
	return Int64.subtract(a, b)


## amount * numerator / denominator com arredondamento explícito.
## Base para percentuais racionais (ex.: 15% => 15/100). O produto intermediário
## é verificado contra overflow; denominador zero é rejeitado.
static func apply_ratio(amount: int, numerator: int, denominator: int, rounding: String) -> Result:
	if not ROUNDING_POLICIES.has(rounding):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "unknown_rounding", "rounding": rounding})
	if denominator == 0:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "division_by_zero"})
	var product := Int64.multiply(amount, numerator)
	if not product.is_ok:
		return Result.failure(Result.OVERFLOW, {"op": "apply_ratio", "stage": "product"})
	var p: int = product.value
	var d := denominator
	if d < 0:
		var np := Int64.negate(p)
		var nd := Int64.negate(d)
		if not np.is_ok or not nd.is_ok:
			return Result.failure(Result.OVERFLOW, {"op": "apply_ratio", "stage": "sign"})
		p = np.value
		d = nd.value
	var q := p / d
	var r := p % d
	if r == 0:
		return Result.success(q)
	# Com d >= 2 (r != 0), |q| <= MAX / 2: q +/- 1 não transborda.
	var away := 1 if p > 0 else -1
	match rounding:
		ROUND_TRUNCATE:
			return Result.success(q)
		ROUND_FLOOR:
			return Result.success(q - 1 if p < 0 else q)
		ROUND_CEIL:
			return Result.success(q + 1 if p > 0 else q)
		_:
			var abs_r := absi(r)
			var other := d - abs_r  # >= 1, sem overflow
			if abs_r > other:
				return Result.success(q + away)
			if abs_r < other:
				return Result.success(q)
			if rounding == ROUND_HALF_AWAY_FROM_ZERO:
				return Result.success(q + away)
			return Result.success(q if q % 2 == 0 else q + away)
