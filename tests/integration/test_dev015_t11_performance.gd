extends RefCounted
## DEV-015 T11 — registra, sem meta própria (§4.10), o turno de 72 h de 1/1 com a
## transmissão, o aceite de uma oferta e o turno de 1/2 com sete contratos.

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")


func _ms(work: Callable) -> float:
	var begin := Time.get_ticks_usec()
	work.call()
	return (Time.get_ticks_usec() - begin) / 1000.0


func test_recorded_times(t) -> void:
	var s := C.career()
	var accept := _ms(func() -> void: C.accept(s, C.offer(s, C.SLOTS[0])["id"]))
	var opening := _ms(func() -> void: D.turn(s))
	t.eq([C.ledger(s, "broadcast_income").size(), C.section(s)["contracts"].size()], [1, 1], "transmissão e aceite")
	for slot in C.SLOTS.slice(1):
		C.accept(s, C.offer(s, slot)["id"])
	C.go_to(s, D.at(1, 31))
	var full := _ms(func() -> void: D.turn(s))
	t.eq([C.section(s)["contracts"].size(), C.ledger(s, "sponsor_income").size()], [7, 14], "sete contratos, uma parcela de cada")
	print("[dev015] aceite %.1f ms; turno de 1/1 %.1f ms; turno de 1/2 com 7 contratos %.1f ms" % [accept, opening, full])
