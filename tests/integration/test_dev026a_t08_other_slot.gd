extends RefCounted
## DEV-026A T08 — carreira cujo slot tem uma cópia de outra versão (§4.8, A08): joga,
## grava em outro slot vazio e volta a abrir sem escolha silenciosa, sem apagar nada.

const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")

const LOCKED := "slot:1"


func _file(slot: int, order: int, name: String, id: int = 2680) -> PackedByteArray:
	return Format.encode(slot, order, order, SF.draft_snapshot(id, name)).value


## O que há de futuro na cópia: o formato do arquivo ou só o catálogo (B2).
var _futures := {"formato": PL.from_the_future, "catálogo": PL.from_a_future_catalog}


## Slot 1 com duas cópias boas; `future` ("" = nenhuma) é a de outra versão.
func _root(future: String = "c", order: int = 3, kind: String = "formato") -> String:
	var root := SF.new_root()
	PL.plant(root, 1, "a", _file(1, 1, "Um"))
	PL.plant(root, 1, "b", _file(1, 2, "Dois"))
	if not future.is_empty():
		PL.plant(root, 1, future, _futures[kind].call(_file(1, order, "Futuro")))
	return root


func _open(root: String) -> Array:
	return await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, null, SF.store(root))


func _press_slot(o: Array, action: String, slot: String) -> void:
	o[1].app.slots.on_slot_action(action, slot)
	await o[0].settle(3)


func _confirm(o: Array) -> void:
	o[1].app.dialog.confirm_button.activated.emit()
	await o[0].settle(4)


func _load_locked(o: Array) -> void:
	await o[1].menu_press(o[0], "load")
	var card: Dictionary = o[1].app.saves.slot_cards("load", null)["cards"][0]
	await _press_slot(o, card["actions"][0]["id"], LOCKED)
	if o[1].app.dialog.is_open():
		await _confirm(o)


func _name(app) -> Variant:
	return F.state(app.session)["draft"]["name"]


func test_save_goes_to_an_empty_slot(t) -> void:
	await _save_goes_to_an_empty_slot(t, "formato")


func test_save_goes_to_an_empty_slot_with_a_future_catalog(t) -> void:
	await _save_goes_to_an_empty_slot(t, "catálogo")


func _save_goes_to_an_empty_slot(t, kind: String) -> void:
	var root := _root("c", 3, kind)
	var first := PL.files(root)
	var o: Array = await _open(root)
	var app = o[1].app
	await o[1].menu_press(o[0], "load")
	await _press_slot(o, "load_older", LOCKED)
	t.is_true(app.dialog.is_open(), "avisa antes de abrir")
	await _confirm(o)
	t.eq(_name(app), "Dois", "abre a melhor cópia deste jogo")
	F.set_draft(app.session, {"name": "Seguiu"})
	app.slots.save_now()
	await o[0].settle(2)
	t.eq([app.dialog.is_open(), PL.files(root)], [true, first], "oferece o vazio; nada gravado ainda")
	await _confirm(o)
	t.eq([app.saves.slot, app.saves.is_dirty(app.session)], ["slot:2", false], "gravado, e a sessão passa a ser do slot 2")
	F.set_draft(app.session, {"name": "Segundo salvamento"})
	app.slots.save_now()
	await o[0].settle(2)
	t.eq([app.dialog.is_open(), app.saves.is_dirty(app.session), app.saves.saved_generation], [false, false, 2], "o segundo salvamento vai direto")
	t.eq(PL.files(root).keys().filter(func(f: String) -> bool: return f.begins_with("slot_1/")).map(func(f: String) -> bool: return PL.files(root)[f] == first[f]),
			[true, true, true], "o slot 1 fica intacto, byte a byte")
	o[0].dispose()
	# Ao abrir o jogo outra vez, o slot 2 é o da carreira: Continuar vai a ele.
	o = await _open(root)
	app = o[1].app
	t.eq([app.saves.last_info()["state"], app.saves.last_info()["info"]["slot"]], ["found", "slot:2"], "Continuar aponta para o slot 2")
	await o[1].menu_press(o[0], "continue")
	t.eq([_name(app), app.saves.slot], ["Segundo salvamento", "slot:2"], "e o abre")
	o[0].dispose()
	# A cópia antiga do slot travado também abre, com o aviso antes, e não se salva.
	o = await _open(root)
	app = o[1].app
	await _load_locked(o)
	t.eq([_name(app), app.saves.slot, app.saves.free_slot()], ["Dois", LOCKED, ""], "abre a do slot travado")
	var before := PL.files(root)
	F.set_draft(app.session, {"name": "Não se salva"})
	app.slots.save_now()
	await o[0].settle(2)
	t.eq([app.dialog.is_open(), app.saves.is_dirty(app.session), PL.files(root)], [false, true, before], "e não se salva em lugar nenhum")
	o[0].dispose()
	SF.wipe(root)


## A cópia de outra versão pode ser a mais antiga: a boa mais nova abre como atual.
func test_newest_copy_is_ours(t) -> void:
	await _newest_copy_is_ours(t, "formato")


func test_newest_copy_is_ours_with_a_future_catalog(t) -> void:
	await _newest_copy_is_ours(t, "catálogo")


func _newest_copy_is_ours(t, kind: String) -> void:
	var root := _root("c", 1, kind)
	PL.plant(root, 1, "a", _file(1, 4, "Atual"))
	var st = SF.store(root)
	var info: Dictionary = st.inspect(LOCKED).value
	t.eq([info["state"], info["locked"], info["newestLoads"], info["loadGeneration"]], ["incompatible", true, true, 4], "travado, com a atual legível")
	var o: Array = await _open(root)
	var app = o[1].app
	t.is_false(app.screen.is_enabled("continue"), "Continuar não abre um slot que não grava")
	await o[1].menu_press(o[0], "load")
	await _press_slot(o, "load", LOCKED)
	t.is_true(app.dialog.is_open(), "avisa")
	await _confirm(o)
	t.eq([_name(app), app.saves.is_dirty(app.session)], ["Atual", false], "abre sem salvar")
	t.eq(PL.files(root).size(), 3, "e nada muda no disco")
	o[0].dispose()
	SF.wipe(root)


## Uma sessão do slot destravado só grava nele; a do travado, só se a carreira não
## tiver onde salvar.
func test_where_each_session_may_write(t) -> void:
	for kind: String in _futures:
		_where_each_session_may_write(t, _root("c", 3, kind))


func _where_each_session_may_write(t, root: String) -> void:
	PL.plant(root, 2, "a", _file(2, 5, "Dois livre"))
	var before := PL.files(root)
	for from: String in ["slot:2", LOCKED]:
		var st = SF.store(root)
		var loaded = st.load_slot(from, 0 if from != LOCKED else 2, true)
		t.ok(loaded, from + ": carrega por escolha")
		t.eq(st.load_slot(from, 0 if from != LOCKED else 2).context.get("reason"), "copy_cannot_be_saved" if from == LOCKED else null,
				"%s: a do travado, só por escolha" % from)
		var co := Coordinator.new(st)
		var s = SF.Composition.open(loaded.value["validated"]).value
		co.bind_loaded(from, loaded.value["envelope"], loaded.value["generation"], loaded.value["validated"], s)
		t.eq(co.free_slot(), "", from + ": nada a oferecer, a carreira já tem o slot 2")
		F.set_draft(s, {"name": "Outro"})
		t.eq(co.save(s, "slot:3").context.get("reason"), "career_in_other_slot", from + ": não abre um terceiro")
		t.eq(PL.files(root), before, "nada gravado")
		if from == "slot:2":
			t.ok(co.save(s), "no próprio slot, grava")
			before = PL.files(root)
	SF.wipe(root)


## Três slots (dois destravados, copiados por fora): cada um só recebe a própria.
func test_three_slots(t) -> void:
	var root := _root()
	PL.plant(root, 2, "a", _file(2, 5, "No dois"))
	PL.plant(root, 3, "a", _file(3, 6, "No três"))
	var st = SF.store(root)
	t.eq(st.list_slots().slice(0, 3).map(func(i: Dictionary) -> Array: return i["sharedWith"]),
			[["slot:2", "slot:3"], ["slot:3"], ["slot:2"]], "cada cartão diz os outros que gravam")
	t.eq([st.continue_target()["state"], st.continue_target()["reason"]], ["uncertain", "career_in_two_slots"], "Continuar")
	for n in [2, 3]:
		var slot := "slot:%d" % n
		t.eq(st.load_slot(slot).context.get("reason"), "career_in_two_slots", "%s só por escolha" % slot)
		var loaded = st.load_slot(slot, 0, true)
		var other := "slot:%d" % (5 - n)
		t.eq(st.write_snapshot(other, loaded.value["validated"], slot).context.get("reason"), "career_in_other_slot", "%s não grava no %s" % [slot, other])
		t.ok(st.write_snapshot(slot, loaded.value["validated"], slot), "grava no próprio")
	SF.wipe(root)


## Quando a cópia de outra versão sai do slot 1, nada precisa ser refeito.
func test_unlocked_again(t) -> void:
	var root := _root()
	PL.plant(root, 2, "a", _file(2, 5, "No dois"))
	DirAccess.remove_absolute(SF.file(root, 1, "copy_c.f1s"))
	var st = SF.store(root)
	var info: Dictionary = st.inspect(LOCKED).value
	t.eq([info["state"], info["locked"]], ["ok", false], "slot 1 em ordem")
	t.eq(st.continue_target()["reason"], "career_in_two_slots", "as duas continuam pedindo escolha")
	var o: Array = await _open(root)
	var app = o[1].app
	await o[1].menu_press(o[0], "continue")
	t.eq(app.current_route_id(), "slots", "e levam à tela de slots")
	await _press_slot(o, "load", LOCKED)
	t.is_true(app.dialog.is_open(), "com a escolha explícita")
	await _confirm(o)
	F.set_draft(app.session, {"name": "Volta a gravar"})
	app.slots.save_now()
	await o[0].settle(2)
	t.eq([app.saves.slot, app.saves.is_dirty(app.session), app.dialog.is_open()], [LOCKED, false, false], "a sessão grava no slot de onde veio")
	o[0].dispose()
	SF.wipe(root)


func test_copied_from_outside_and_foreign_files(t) -> void:
	# Arquivo do slot 1 copiado para a pasta do slot 2: o cabeçalho denuncia.
	var root := _root("")
	PL.plant(root, 2, "a", _file(1, 2, "Dois"))
	var info: Dictionary = SF.store(root).inspect("slot:2").value
	t.eq([info["state"], info["reason"]], ["corrupt", "wrong_slot"], "arquivo de outro slot")
	SF.wipe(root)
	# Uma cópia sem a assinatura do jogo trava o slot, sem impedir de abrir.
	root = _root("")
	PL.plant(root, 1, "c", PackedByteArray([1]))
	var st = SF.store(root)
	info = st.inspect(LOCKED).value
	t.eq([info["locked"], info["loadGeneration"]], [true, 2], "cópia estranha: travado e abre")
	t.eq(st.continue_target()["reason"], "order_unknown", "Continuar responde incerto")
	var loaded = st.load_slot(LOCKED, 2)
	t.ok(loaded, "carrega")
	t.is_false(st.write_snapshot(LOCKED, loaded.value["validated"], LOCKED).is_ok, "não grava")
	t.ok(st.write_snapshot("slot:2", loaded.value["validated"], LOCKED), "e segue em outro slot")
	t.eq(SF.read_bytes(SF.file(root, 1, "copy_c.f1s")), PackedByteArray([1]), "o arquivo fica")
	SF.wipe(root)


func test_no_empty_slot(t) -> void:
	var root := _root()
	for n in [2, 3, 4, 5]:
		PL.plant(root, n, "a", _file(n, 10 + n, "Outra", 2690 + n))
	var before := PL.files(root)
	var o: Array = await _open(root)
	var app = o[1].app
	await _load_locked(o)
	F.set_draft(app.session, {"name": "Sem lugar"})
	app.slots.save_now()
	await o[0].settle(2)
	t.eq([app.dialog.is_open(), app.saves.free_slot(), app.saves.is_dirty(app.session)], [false, "", true], "nada a oferecer; continua por salvar")
	t.eq(PL.files(root), before, "e nada é apagado nem escrito")
	o[0].dispose()
	SF.wipe(root)
