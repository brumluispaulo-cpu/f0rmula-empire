extends RefCounted
## PERF-025 T04 — "alterações não salvas" pela sequência confirmada: a mesma
## resposta de capturar e comparar, sem capturar a cada tela.

const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


## Conta as capturas da sessão real.
class Counting:
	var inner: RefCounted
	var captures := 0

	func _init(session: RefCounted) -> void:
		inner = session

	func capture_snapshot() -> RefCounted:
		captures += 1
		return inner.capture_snapshot()

	func capture_validated() -> RefCounted:
		captures += 1
		return inner.capture_validated()

	func last_sequence() -> int:
		return inner.last_sequence()

	func is_blocked() -> bool:
		return inner.is_blocked()


func _full(co: RefCounted, s: RefCounted) -> bool:
	return not ExactCompare.equals(s.capture_snapshot().value, co.saved.envelope())


func test_same_answer_as_the_full_comparison(t) -> void:
	var root := SF.new_root()
	var co := Coordinator.new(SF.store(root))
	var s := SF.session(9101)
	co.bind_new("slot:1")
	t.is_true(co.is_dirty(s), "nunca salva")
	t.ok(co.save(s), "salvar")
	for step in 6:
		t.eq([co.is_dirty(s), co.is_dirty(s)], [_full(co, s), _full(co, s)], "passo %d" % step)
		match step:
			0:
				F.set_draft(s, {"name": "Outro"})
			1:
				F.set_draft(s, {"name": 7})  # recusado: nada muda
			2:
				co.save(s)
			3:
				F.set_draft(s, {"name": 7})
			4:
				F.set_draft(s, {"name": "Outro"})  # mesmo valor, comando confirmado
	SF.wipe(root)


func test_captures_once(t) -> void:
	var root := SF.new_root()
	var co := Coordinator.new(SF.store(root))
	var s := Counting.new(SF.session(9102))
	co.bind_new("slot:1")
	co.save(s)
	s.captures = 0
	t.eq([co.is_dirty(s), co.is_dirty(s), s.captures], [false, false, 0], "depois de salvar, nenhuma captura")
	F.set_draft(s.inner, {"name": "Outro"})
	t.eq([co.is_dirty(s), s.captures], [true, 0], "comando novo: a sequência basta")
	var snap: Dictionary = s.inner.capture_snapshot().value
	co.bind_loaded("slot:1", snap, 1, SF.validated(snap))
	t.eq([co.is_dirty(s), co.is_dirty(s), s.captures], [false, false, 1], "depois de carregar, uma captura e chega")
	SF.wipe(root)


## Duas cópias da mesma carreira com o mesmo número de comandos e conteúdos diferentes.
func test_equal_sequence_is_not_enough(t) -> void:
	var root := SF.new_root()
	var co := Coordinator.new(SF.store(root))
	var a := SF.session(9103)
	var b := SF.session(9103)
	F.set_draft(a, {"name": "A"})
	F.set_draft(b, {"name": "B"})
	t.eq(a.last_sequence(), b.last_sequence(), "mesma sequência")
	co.bind_new("slot:1")
	co.save(a)
	t.eq([co.is_dirty(a), co.is_dirty(b), co.is_dirty(b), co.is_dirty(a)], [false, true, true, false], "a prova vale só para a sessão comparada")
	var old := co.binding()
	var other: Dictionary = b.capture_snapshot().value
	co.bind_loaded("slot:2", other, 1, SF.validated(other))
	t.eq([co.is_dirty(a), co.is_dirty(b)], [true, false], "e só para o salvo vigente")
	co.restore_binding(old)
	t.eq([co.is_dirty(a), co.is_dirty(b)], [false, true], "também ao voltar o vínculo")
	SF.wipe(root)
