extends RefCounted
## DEV-007 T03 — geração de careerId/seed por fonte injetada (limites,
## rejeição, falha, colisão), sem consumo do RNG da carreira; Nova carreira
## com sucesso, cancelamento, falha sem descartar a anterior e duplo clique.

const Gen := preload("res://ui/composition/career_identity_generator.gd")
const OsEntropy := preload("res://ui/composition/os_entropy_source.gd")
const Entropy := preload("res://tests/fixtures/app/scripted_entropy.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const Result := preload("res://core/contracts/result.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func test_career_id_format_and_seed_limits(t) -> void:
	var r := Gen.generate(Entropy.new([Entropy.id_block(0xAB), Entropy.u32(1)]))
	t.ok(r, "geração com fonte injetada")
	t.eq(r.value["careerId"], "career:" + "ab".repeat(16), "careerId = career:<32 hex>")
	t.is_true(StableId.is_valid(r.value["careerId"]) and r.value["careerId"].length() == 39, "StableId válido, 39 caracteres")
	t.eq(r.value["seed"], 1, "limite inferior aceito")
	var cases := [
		[[0], -1, "zero rejeitado"], [[0x7FFFFFFF, 7], 7, "2^31-1 rejeitado"],
		[[2147483646], 2147483646, "limite superior aceito"],
		[[0xFFFFFFFE], 2147483646, "bit alto descartado (31 bits baixos)"],
		[[0x80000000, 0xFFFFFFFF, 0x80000001], 1, "rejeições seguidas até um valor válido"],
	]
	for c in cases:
		var blocks: Array = [Entropy.id_block(1)]
		for v in c[0]:
			blocks.append(Entropy.u32(v))
		var g := Gen.generate(Entropy.new(blocks))
		if c[1] == -1:
			t.eq(g.context.get("reason"), "entropy_unavailable", c[2] + " (fonte esgota sem valor válido)")
		else:
			t.eq(g.value["seed"] if g.is_ok else null, c[1], c[2])


func test_rejection_limit_failures_and_collision(t) -> void:
	var zeros: Array = [Entropy.id_block(1)]
	for i in Gen.MAX_SEED_ATTEMPTS:
		zeros.append(Entropy.u32(0x7FFFFFFF))
	zeros.append(Entropy.u32(5))
	var g := Gen.generate(Entropy.new(zeros))
	t.fails(g, Result.INTERNAL_ERROR, "limite de rejeições")
	t.eq(g.context.get("reason"), "seed_rejection_limit", "falha explícita, sem fallback")
	t.eq(Gen.generate(Entropy.new([])).context.get("reason"), "entropy_unavailable", "fonte vazia")
	t.eq(Gen.generate(Entropy.new([PackedByteArray([1, 2, 3])])).context.get("reason"), "entropy_unavailable", "tamanho errado")
	var live := "career:" + "01".repeat(16)
	var retry := Gen.generate(Entropy.new([Entropy.id_block(1), Entropy.id_block(2), Entropy.u32(9)]), live)
	t.eq(retry.value["careerId"], "career:" + "02".repeat(16), "colisão com a carreira viva: nova tentativa")
	var blocks: Array = []
	for i in Gen.MAX_ID_ATTEMPTS:
		blocks.append(Entropy.id_block(1))
	t.eq(Gen.generate(Entropy.new(blocks), live).context.get("reason"), "career_id_collision", "colisões repetidas: falha explícita")


func test_os_source_and_no_career_rng_consumption(t) -> void:
	var src := OsEntropy.new()
	var a := src.bytes(16)
	var b := src.bytes(16)
	t.is_true(a.size() == 16 and b.size() == 16 and a != b, "fonte local devolve 16 bytes distintos")
	t.eq(src.bytes(0).size(), 0, "pedido inválido não devolve bytes")
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	await fx.new_career(h)
	var seed_used: int = fx.compose_calls[0][1]
	var snap: Dictionary = fx.app.session.capture_snapshot().value
	t.eq(snap["payload"]["rng"]["state"], seed_used, "RNG da carreira nasce na seed gerada, sem consumo")
	t.eq(snap["payload"]["state"]["careerId"], fx.compose_calls[0][0], "careerId gerado aplicado")
	t.eq(fx.entropy.calls, 2, "entropia lida só na criação (id + seed)")
	h.dispose()


func test_new_career_success_cancel_failure_and_double_click(t) -> void:
	var o: Array = await Fx.open()
	var h = o[0]
	var fx = o[1]
	var new_button = fx.app.screen.buttons["new"]
	new_button.activated.emit()
	new_button.activated.emit()
	fx.app.career.on_menu_action("new")
	await h.settle(4)
	t.eq([fx.compose_calls.size(), fx.app.current_route_id()], [1, "team_creation"], "uma composição mesmo com cliques repetidos")
	var first = fx.app.session
	F.set_draft(first, {"name": "Primeira"})
	var first_snap: Dictionary = first.capture_snapshot().value
	fx.app.navigate(fx.app.Router.Route.MAIN_MENU)
	await h.settle(3)
	await fx.menu_press(h, "new")
	t.is_true(fx.app.dialog.is_open(), "sessão viva: confirmação de perda")
	fx.app.career.on_menu_action("new")
	t.eq(fx.compose_calls.size(), 1, "nada composto antes da confirmação")
	fx.app.dialog.cancel_button.activated.emit()
	await h.settle(3)
	t.is_true(fx.app.session == first and ExactCompare.equals(first.capture_snapshot().value, first_snap), "cancelar conserva tudo")
	fx.fail_compose = true
	await fx.new_career(h)
	t.eq([fx.app.current_route_id(), fx.compose_calls.size()], ["main_menu", 2], "falha de composição: fica no menu")
	t.is_true(fx.app.session == first and ExactCompare.equals(first.capture_snapshot().value, first_snap), "falha mantém a sessão anterior")
	t.is_true(fx.app.screen.error_badge.visible and fx.app.screen.error_badge.text.contains("mantida"), "erro visível")
	fx.fail_compose = false
	var saved_chunks: Array = fx.entropy.chunks.duplicate()
	fx.entropy.chunks.clear()
	await fx.new_career(h)
	t.is_true(fx.app.session == first and fx.compose_calls.size() == 2, "falha de entropia mantém a sessão e não compõe")
	fx.entropy.chunks = saved_chunks
	await fx.menu_press(h, "new")
	fx.app.dialog.confirm_button.activated.emit()
	fx.app.dialog.confirm_button.activated.emit()
	await h.settle(4)
	t.eq(fx.compose_calls.size(), 3, "confirmação dupla compõe uma vez")
	t.is_false(fx.app.session == first, "nova sessão substitui a anterior só após sucesso")
	t.eq(F.state(fx.app.session)["draft"]["name"], null, "nova carreira começa vazia")
	t.is_false(F.state(fx.app.session)["careerId"] == first_snap["payload"]["state"]["careerId"], "careerId diferente")
	h.dispose()
