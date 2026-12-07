extends RefCounted
## T07 — PRNG pm48271-v1.

const Result := preload("res://core/contracts/result.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")

const GOLDEN_SEED_1: Array[int] = [48271, 182605794, 1291394886, 1914720637, 2078669041]


func _seq(rng, n: int) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		out.append(rng.next_state())
	return out


func test_golden_vector_seed_1(t) -> void:
	var rng = Rng.create(1).value
	t.eq(_seq(rng, 5), GOLDEN_SEED_1, "vetor dourado seed 1")
	# Cálculo independente com a recorrência literal.
	var s := 1
	var independent: Array[int] = []
	for i in 5:
		s = (s * 48271) % 2147483647
		independent.append(s)
	t.eq(independent, GOLDEN_SEED_1, "cálculo independente confere")


func test_same_seed_same_sequence(t) -> void:
	for sd in [1, 42, 2147483646]:
		var a = Rng.create(sd).value
		var b = Rng.create(sd).value
		t.eq(_seq(a, 1000), _seq(b, 1000), "repetição seed %d" % sd)


func test_seed_limits(t) -> void:
	t.ok(Rng.create(1), "seed mínima 1")
	t.ok(Rng.create(2147483646), "seed máxima 2147483646")
	var max_rng = Rng.create(2147483646).value
	t.eq(max_rng.next_state(), 2147435376, "primeiro valor da seed máxima")
	for bad in [0, -1, 2147483647, 2147483648, 1.0, "1", null]:
		t.fails(Rng.create(bad), Result.INVALID_ARGUMENT, "seed inválida %s" % var_to_str(bad))


func test_invalid_bound_does_not_mutate(t) -> void:
	var rng = Rng.create(7).value
	var before: Dictionary = rng.capture_state()
	for bad in [0, -1, 2147483647, 1.5, "6", null]:
		t.fails(rng.next_int(bad), Result.INVALID_ARGUMENT, "limite inválido %s" % var_to_str(bad))
	t.eq(rng.capture_state(), before, "estado inalterado após limites inválidos")


func test_bounds_inclusive(t) -> void:
	var rng = Rng.create(99).value
	for i in 50:
		t.ok_value(rng.next_int(1), 0, "bound 1 sempre 0")
	var big = Rng.create(1).value
	# bound máximo: x = state - 1 sem rejeição
	t.ok_value(big.next_int(Rng.BOUND_MAX), 48270, "bound máximo = state-1")
	var r = Rng.create(5).value
	var seen := {}
	var in_range := true
	for i in 2000:
		var v: int = r.next_int(6).value
		in_range = in_range and v >= 0 and v < 6
		seen[v] = true
	t.is_true(in_range, "2000 valores em [0, 6)")
	t.eq(seen.size(), 6, "todos os valores 0..5 aparecem")


func test_rejection_sampling_discards_biased_tail(t) -> void:
	# bound = 2^30 + 1 => limit = 2147483646 - (2147483646 % bound) = 1073741825:
	# cerca de metade das saídas brutas é descartada.
	var bound := 1073741825
	var limit := Rng.RAW_RANGE - (Rng.RAW_RANGE % bound)
	t.eq(limit, 1073741825, "limite de rejeição calculado")
	# Seed 2147483646: primeiro estado 2147435376 => x = 2147435375 >= limit (rejeitado).
	var probe = Rng.create(2147483646).value
	var raw: Array[int] = []
	for i in 10:
		raw.append(probe.next_state() - 1)
	t.is_true(raw[0] >= limit, "primeira saída bruta cai na cauda enviesada")
	var expected := -1
	var consumed := 0
	for x in raw:
		consumed += 1
		if x < limit:
			expected = x % bound
			break
	var rng = Rng.create(2147483646).value
	t.ok_value(rng.next_int(bound), expected, "valor = primeiro x aceito")
	var check = Rng.create(2147483646).value
	for i in consumed:
		check.next_state()
	t.eq(rng.capture_state(), check.capture_state(), "consumiu exatamente %d avanços (rejeição + aceite)" % consumed)


func test_capture_restore(t) -> void:
	var rng = Rng.create(1234).value
	_seq(rng, 10)
	var snap: Dictionary = rng.capture_state()
	t.eq(snap["algorithm"], "pm48271-v1", "algoritmo identificado")
	t.eq(snap["schemaVersion"], 1, "versão do estado")
	var expected := _seq(rng, 20)
	var other = Rng.create(1).value
	t.ok(other.restore_state(snap), "restaurar em outro gerador")
	t.eq(_seq(other, 20), expected, "continua igual após restauração")


func test_restore_invalid_does_not_mutate(t) -> void:
	var rng = Rng.create(55).value
	var before: Dictionary = rng.capture_state()
	var bads: Array = [
		{},
		{"schemaVersion": 1, "algorithm": "pm48271-v1"},
		{"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 0},
		{"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 2147483647},
		{"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 10.0},
		{"schemaVersion": 1, "algorithm": "xorshift", "state": 10},
		{"schemaVersion": 2, "algorithm": "pm48271-v1", "state": 10},
		{"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 10, "extra": 1},
	]
	for b in bads:
		t.is_false(rng.restore_state(b).is_ok, "snapshot inválido rejeitado: %s" % var_to_str(b))
	t.eq(rng.capture_state(), before, "estado inalterado após restaurações inválidas")


func test_unit_float_range(t) -> void:
	var rng = Rng.create(1).value
	t.ok_value(rng.next_unit_float(), 48270.0 / 2147483646.0, "decimal a partir do mesmo estado")
	var r = Rng.create(31337).value
	var ok := true
	for i in 5000:
		var f: float = r.next_unit_float().value
		if f < 0.0 or f >= 1.0:
			ok = false
	t.is_true(ok, "5000 valores em [0, 1)")
	# Maior estado possível (2147483646) => maior decimal possível, ainda < 1.
	var top = Rng.create(1).value
	# 247665088 * 48271 ≡ 2147483646 (mód 2147483647): o próximo estado é o máximo.
	t.ok(top.restore_state({"schemaVersion": 1, "algorithm": "pm48271-v1", "state": 247665088}), "estado preparado")
	var f_top: float = top.next_unit_float().value
	t.eq(top.capture_state()["state"], 2147483646, "atingiu o estado máximo")
	t.is_true(f_top < 1.0 and f_top == 2147483645.0 / 2147483646.0, "maior saída possível < 1")
