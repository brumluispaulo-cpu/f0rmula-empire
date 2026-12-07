extends RefCounted
## T08 — relógio lógico de passo fixo (1 tick = 500 ms simulados).

const Result := preload("res://core/contracts/result.gd")
const LogicalClock := preload("res://simulation/logical_clock.gd")


func test_tick_is_500_ms(t) -> void:
	t.eq(LogicalClock.TICK_MS, 500, "TICK_MS = 500")
	var c := LogicalClock.new()
	t.eq(c.ticks(), 0, "começa em 0")
	t.eq(c.simulated_ms(), 0, "0 ms")
	t.ok_value(c.advance(1), 1, "avança 1")
	t.eq(c.simulated_ms(), 500, "1 tick = 500 ms")
	t.ok_value(c.advance(9), 10, "avança 9")
	t.eq(c.simulated_ms(), 5000, "10 ticks = 5 s")


func test_zero_ticks_is_noop(t) -> void:
	var c := LogicalClock.new()
	c.advance(3)
	t.ok_value(c.advance(0), 3, "0 ticks não altera")


func test_batches_are_equivalent(t) -> void:
	var a := LogicalClock.new()
	var b := LogicalClock.new()
	var d := LogicalClock.new()
	for i in 120:
		a.advance(1)
	b.advance(120)
	for n in [7, 13, 50, 50]:
		d.advance(n)
	t.eq(a.capture_state(), b.capture_state(), "120x1 == 1x120")
	t.eq(a.capture_state(), d.capture_state(), "lotes irregulares equivalentes")


func test_invalid_inputs_do_not_change(t) -> void:
	var c := LogicalClock.new()
	c.advance(5)
	var before := c.capture_state()
	t.fails(c.advance(-1), Result.INVALID_ARGUMENT, "negativo")
	t.fails(c.advance(1.0), Result.INVALID_ARGUMENT, "float")
	t.fails(c.advance(0.5), Result.INVALID_ARGUMENT, "delta fracionário")
	t.fails(c.advance("1"), Result.INVALID_ARGUMENT, "texto")
	t.fails(c.advance(null), Result.INVALID_ARGUMENT, "nulo")
	t.eq(c.capture_state(), before, "estado inalterado")


func test_overflow_rejected(t) -> void:
	var c := LogicalClock.new()
	t.ok(c.restore_state({"schemaVersion": 1, "ticks": LogicalClock.MAX_TICKS - 1, "paused": false}), "perto do limite")
	t.ok_value(c.advance(1), LogicalClock.MAX_TICKS, "atinge MAX_TICKS")
	var before := c.capture_state()
	t.fails(c.advance(1), Result.OVERFLOW, "além de MAX_TICKS")
	t.fails(c.advance(9223372036854775807), Result.OVERFLOW, "soma int64 transbordaria")
	t.eq(c.capture_state(), before, "estado inalterado após overflow")
	t.is_true(c.simulated_ms() > 0, "ms representável no limite")


func test_pause_generates_no_ticks(t) -> void:
	var c := LogicalClock.new()
	c.advance(4)
	c.set_paused(true)
	t.fails(c.advance(10), Result.INVALID_STATE, "pausado não avança")
	t.eq(c.ticks(), 4, "ticks preservados")
	c.set_paused(false)
	t.ok_value(c.advance(1), 5, "retoma do mesmo ponto")


func test_restore_validation(t) -> void:
	var c := LogicalClock.new()
	c.advance(8)
	var before := c.capture_state()
	for bad in [{}, {"schemaVersion": 2, "ticks": 1, "paused": false},
			{"schemaVersion": 1, "ticks": -1, "paused": false},
			{"schemaVersion": 1, "ticks": 1.0, "paused": false},
			{"schemaVersion": 1, "ticks": 1, "paused": 0}]:
		t.is_false(c.restore_state(bad).is_ok, "rejeita %s" % var_to_str(bad))
	t.eq(c.capture_state(), before, "estado inalterado")
