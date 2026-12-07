extends RefCounted
## T06 — dinheiro em centavos int64, conversões, overflow, arredondamento, texto.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Money := preload("res://core/domain/values/money.gd")


func test_parse_exact_conversions(t) -> void:
	var cases := {
		"0": 0, "0.0": 0, "0.00": 0, "0.01": 1, "0.1": 10, "1": 100, "1.5": 150,
		"12.34": 1234, "-0.01": -1, "-12.34": -1234, "007.50": 750,
		"92233720368547758.07": Int64.MAX, "-92233720368547758.08": Int64.MIN,
	}
	for text: String in cases:
		t.ok_value(Money.parse_decimal(text, true), cases[text], "parse %s" % text)


func test_parse_rejects_invalid(t) -> void:
	for text in ["", " 1", "1 ", "+1", "1.", ".5", "1.234", "1,50", "1e3", "--1", "1.2.3", "abc", "１"]:
		t.fails(Money.parse_decimal(text, true), Result.INVALID_ARGUMENT, "rejeita '%s'" % text)
	t.fails(Money.parse_decimal(1.5, true), Result.INVALID_ARGUMENT, "rejeita float")
	t.fails(Money.parse_decimal("-1.00", false), Result.INVALID_ARGUMENT, "negativo não permitido pelo contrato")


func test_parse_overflow(t) -> void:
	t.fails(Money.parse_decimal("92233720368547758.08", true), Result.OVERFLOW, "MAX + 1 centavo")
	t.fails(Money.parse_decimal("-92233720368547758.09", true), Result.OVERFLOW, "MIN - 1 centavo")
	t.fails(Money.parse_decimal("99999999999999999999", true), Result.OVERFLOW, "muito grande")


func test_from_cents(t) -> void:
	t.ok_value(Money.from_cents(0, false), 0, "zero")
	t.ok_value(Money.from_cents(-5, true), -5, "negativo permitido")
	t.fails(Money.from_cents(-5, false), Result.INVALID_ARGUMENT, "negativo proibido")
	t.fails(Money.from_cents(1.0, true), Result.INVALID_ARGUMENT, "float inteiro rejeitado")
	t.fails(Money.from_cents("100", true), Result.INVALID_ARGUMENT, "texto rejeitado")


func test_format_round_trip(t) -> void:
	for cents in [0, 1, -1, 10, 99, 100, 105, -105, 123456789, Int64.MAX, Int64.MIN]:
		var text := Money.to_decimal_string(cents)
		t.ok_value(Money.parse_decimal(text, true), cents, "ida e volta %s" % text)
	t.eq(Money.to_decimal_string(5), "0.05", "formato 0.05")
	t.eq(Money.to_decimal_string(-5), "-0.05", "formato -0.05")
	t.eq(Money.to_decimal_string(Int64.MIN), "-92233720368547758.08", "formato MIN")


func test_add_subtract_overflow(t) -> void:
	t.ok_value(Money.add(150, 250), 400, "soma")
	t.ok_value(Money.subtract(150, 250), -100, "subtração")
	t.ok_value(Money.add(Int64.MAX, 0), Int64.MAX, "MAX + 0")
	t.fails(Money.add(Int64.MAX, 1), Result.OVERFLOW, "MAX + 1")
	t.fails(Money.add(Int64.MIN, -1), Result.OVERFLOW, "MIN - 1 via soma")
	t.fails(Money.subtract(Int64.MIN, 1), Result.OVERFLOW, "MIN - 1")
	t.fails(Money.subtract(0, Int64.MIN), Result.OVERFLOW, "0 - MIN")
	t.ok_value(Money.subtract(-1, Int64.MIN), Int64.MAX, "-1 - MIN = MAX")


func test_int64_multiply_limits(t) -> void:
	t.ok_value(Int64.multiply(2, -4611686018427387904), Int64.MIN, "2 * -2^62 = MIN")
	t.fails(Int64.multiply(2, -4611686018427387905), Result.OVERFLOW, "abaixo de MIN")
	t.fails(Int64.multiply(-1, Int64.MIN), Result.OVERFLOW, "-1 * MIN")
	t.fails(Int64.multiply(Int64.MIN, -1), Result.OVERFLOW, "MIN * -1")
	t.ok_value(Int64.multiply(-1, -Int64.MAX), Int64.MAX, "-1 * -MAX")
	t.fails(Int64.multiply(3037000500, 3037000500), Result.OVERFLOW, "quadrado acima de MAX")
	t.ok_value(Int64.multiply(3037000499, 3037000499), 9223372030926249001, "quadrado abaixo de MAX")
	t.fails(Int64.negate(Int64.MIN), Result.OVERFLOW, "negar MIN")


func test_ratio_rounding_positive(t) -> void:
	# 250 * 1 / 100 = 2.5
	t.ok_value(Money.apply_ratio(250, 1, 100, Money.ROUND_TRUNCATE), 2, "trunc 2.5")
	t.ok_value(Money.apply_ratio(250, 1, 100, Money.ROUND_FLOOR), 2, "floor 2.5")
	t.ok_value(Money.apply_ratio(250, 1, 100, Money.ROUND_CEIL), 3, "ceil 2.5")
	t.ok_value(Money.apply_ratio(250, 1, 100, Money.ROUND_HALF_AWAY_FROM_ZERO), 3, "half-away 2.5")
	t.ok_value(Money.apply_ratio(250, 1, 100, Money.ROUND_HALF_EVEN), 2, "half-even 2.5")
	t.ok_value(Money.apply_ratio(350, 1, 100, Money.ROUND_HALF_EVEN), 4, "half-even 3.5")
	t.ok_value(Money.apply_ratio(251, 1, 100, Money.ROUND_HALF_EVEN), 3, "half-even 2.51")
	t.ok_value(Money.apply_ratio(249, 1, 100, Money.ROUND_HALF_AWAY_FROM_ZERO), 2, "half-away 2.49")
	t.ok_value(Money.apply_ratio(10000, 15, 100, Money.ROUND_TRUNCATE), 1500, "15% exato")


func test_ratio_rounding_negative(t) -> void:
	# -250 / 100 = -2.5
	t.ok_value(Money.apply_ratio(-250, 1, 100, Money.ROUND_TRUNCATE), -2, "trunc -2.5")
	t.ok_value(Money.apply_ratio(-250, 1, 100, Money.ROUND_FLOOR), -3, "floor -2.5")
	t.ok_value(Money.apply_ratio(-250, 1, 100, Money.ROUND_CEIL), -2, "ceil -2.5")
	t.ok_value(Money.apply_ratio(-250, 1, 100, Money.ROUND_HALF_AWAY_FROM_ZERO), -3, "half-away -2.5")
	t.ok_value(Money.apply_ratio(-250, 1, 100, Money.ROUND_HALF_EVEN), -2, "half-even -2.5")
	t.ok_value(Money.apply_ratio(-350, 1, 100, Money.ROUND_HALF_EVEN), -4, "half-even -3.5")
	t.ok_value(Money.apply_ratio(250, 1, -100, Money.ROUND_FLOOR), -3, "denominador negativo")
	t.ok_value(Money.apply_ratio(-1, 1, 3, Money.ROUND_FLOOR), -1, "floor -1/3")
	t.ok_value(Money.apply_ratio(-1, 1, 3, Money.ROUND_CEIL), 0, "ceil -1/3")


func test_ratio_errors(t) -> void:
	t.fails(Money.apply_ratio(100, 1, 0, Money.ROUND_TRUNCATE), Result.INVALID_ARGUMENT, "divisor zero")
	t.fails(Money.apply_ratio(100, 1, 3, "ROUND_MAGIC"), Result.INVALID_ARGUMENT, "política desconhecida")
	t.fails(Money.apply_ratio(Int64.MAX, 2, 2, Money.ROUND_TRUNCATE), Result.OVERFLOW, "overflow do intermediário")
	t.fails(Money.apply_ratio(Int64.MIN, 1, -1, Money.ROUND_TRUNCATE), Result.OVERFLOW, "MIN / -1")
	t.ok_value(Money.apply_ratio(Int64.MAX, 1, 1, Money.ROUND_TRUNCATE), Int64.MAX, "MAX * 1/1")


func test_int64_textual_preservation(t) -> void:
	# Números JSON passam por float: acima de 2^53 - 1 perdem precisão.
	var big := 9007199254740993  # 2^53 + 1
	var parsed: Variant = JSON.parse_string(str(big))
	t.eq(typeof(parsed), TYPE_FLOAT, "JSON numérico vira float")
	t.is_true(int(parsed) != big, "JSON numérico NÃO preserva 2^53+1 (risco documentado)")
	# A representação textual canônica preserva todo o int64.
	for v in [0, -1, big, Int64.MAX, Int64.MIN]:
		var text := Int64.to_canonical_string(v)
		var via_json: Variant = JSON.parse_string(JSON.stringify({"v": text}))
		t.ok_value(Int64.parse_canonical_string(via_json["v"]), v, "texto canônico preserva %s" % text)
	for bad in ["", "-0", "01", "+1", "1.0", " 1", "9223372036854775808", "-9223372036854775809"]:
		t.is_false(Int64.parse_canonical_string(bad).is_ok, "texto não canônico/fora da faixa rejeitado: '%s'" % bad)
