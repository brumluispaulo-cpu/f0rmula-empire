extends RefCounted
## DEV-015 T08 — replay e ordem fixa dos sorteios da §4.4 (A10).

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TeamCommercial := preload("res://core/domain/commercial/team_commercial.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


func _play(s: RefCounted, from: int) -> void:
	for month in range(from, 7):
		var offers: Array = C.section(s)["offers"]
		if month % 2 == 1:
			C.accept(s, offers[0]["id"])
			C.decline(s, offers[-1]["id"])
		C.run_to(s, D.at(month + 1, 1 + month, month))


func test_same_commands_same_career(t) -> void:
	var a := C.career()
	var b := C.career()
	for s: RefCounted in [a, b]:
		_play(s, 1)
	t.is_true(var_to_bytes(a.capture_snapshot().value) == var_to_bytes(b.capture_snapshot().value), "bytes iguais: ofertas, valores e eventos")
	var saved: Dictionary = {}
	var c := C.career()
	for month in [1, 2, 3]:
		_play_month(c, month)
	saved = c.capture_snapshot().value
	c = M.restore(saved, C.registry()).value
	for month in [4, 5, 6]:
		_play_month(c, month)
	t.eq(c.capture_snapshot().value, a.capture_snapshot().value, "salvar e reabrir no meio não muda nada")
	var other := C.career(30, [], F.SEED + 1)
	t.is_true(C.section(other)["offers"] != C.section(C.career())["offers"], "outra semente, outras ofertas")


func _play_month(s: RefCounted, month: int) -> void:
	var offers: Array = C.section(s)["offers"]
	if month % 2 == 1:
		C.accept(s, offers[0]["id"])
		C.decline(s, offers[-1]["id"])
	C.run_to(s, D.at(month + 1, 1 + month, month))


## Oráculo: repete aqui a ordem do contrato com o mesmo estado do sorteio, sem as
## funções do módulo.
func test_fixed_draw_order(t) -> void:
	var registry := C.registry()
	var s := M.session(registry)
	F.set_draft(s, F.ready_patch(F.options(s), 1))
	var random: RefCounted = F.rng(1)
	random.restore_state(s.capture_snapshot().value["payload"]["rng"])
	F.confirm(s)
	var candidates: Array = C.slice()["sponsorIds"].duplicate()
	var expected: Array = []
	for slot: Dictionary in C.payload("catalog:sponsor_slots")["items"]:
		for i in 2:
			var sponsor: String = candidates.pop_at(random.next_int(candidates.size()).value)
			expected.append([slot["id"], sponsor, random.next_int(5).value + 1])
	t.eq(C.section(s)["offers"].map(func(o: Dictionary) -> Array: return [o["slotId"], o["sponsorId"], o["durationSeasons"]]), expected,
			"espaços na ordem do catálogo; em cada oferta, patrocinador e depois duração")
	t.eq(s.capture_snapshot().value["payload"]["rng"], random.capture_state(), "nenhum sorteio a mais")


## Congelada com o catálogo sintético: trocar uma marca real não a muda.
func test_golden_opening(t) -> void:
	var s := C.career()
	t.eq(C.section(s)["offers"].map(func(o: Dictionary) -> String: return "%s/%s/%d" % [o["slotId"].get_slice(":", 1), o["sponsorId"].get_slice(":", 1), o["durationSeasons"]]),
			GOLDEN, "ofertas da abertura com a semente das fixtures")


const GOLDEN := ["main/t12/3", "main/t18/4", "front_wing/t23/5", "front_wing/t20/5",
		"rear_wing/t29/4", "rear_wing/t07/2", "sidepods/t21/4", "sidepods/t08/2",
		"engine_cover/t14/5", "engine_cover/t04/1", "uniforms/t10/2", "uniforms/t11/5",
		"helmets/t26/4", "helmets/t13/2"]
