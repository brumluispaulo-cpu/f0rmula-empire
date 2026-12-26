extends RefCounted
## DEV-027A T09 — os cinco componentes e os oito ícones (§4.5, A08), por toque e
## teclado reais, com o layout de verdade.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiIcon := preload("res://ui/components/ui_icon.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const UiTabs := preload("res://ui/components/ui_tabs.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const UiSectionPicker := preload("res://ui/components/ui_section_picker.gd")
const UiStepper := preload("res://ui/components/ui_stepper.gd")
const UiLoading := preload("res://ui/components/ui_loading.gd")

const TABS := [{"id": "a", "label": "Finanças"}, {"id": "b", "label": "Instalações"},
		{"id": "c", "label": "Componentes", "blockedReason": "Componentes chegam na versão 0.3.0."}]
const STEPPER_TEXTS := {"name": "Valor", "decrease": "Diminuir", "increase": "Aumentar", "min": "Mínimo %s",
		"max": "Máximo %s", "invalid": "Digite só números."}


func _mount(h, c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	h.host.add_child(c)
	await h.settle(6)


func _mouse(h, pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	h.viewport.push_input(e)


func _drag(h, from: Vector2, to: Vector2) -> void:
	_mouse(h, from, true)
	await h.settle(1)
	var steps := 8
	for i in range(1, steps + 1):
		var m := InputEventMouseMotion.new()
		m.position = from.lerp(to, float(i) / steps)
		m.global_position = m.position
		m.relative = (to - from) / steps
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		h.viewport.push_input(m)
		await h.settle(1)
	_mouse(h, to, false)
	await h.settle(2)


# --- Abas ---

func test_tabs_touch_keyboard_and_blocked(t) -> void:
	var h = Harness.create(Vector2i(820, 540))
	var tabs := UiTabs.new()
	var got: Array = []
	tabs.tab_selected.connect(func(id: String) -> void: got.append(id))
	tabs.set_items(TABS)
	await _mount(h, tabs)
	t.eq([tabs.selected(), got], ["a", []], "abre na primeira, sem emitir")
	h.click(tabs.tabs()[1])
	h.click(tabs.tabs()[1])
	t.eq([tabs.selected(), got], ["b", ["b"]], "o segundo toque na mesma aba não emite")
	h.click(tabs.tabs()[2])
	await h.settle()
	t.eq([tabs.selected(), got], ["b", ["b"]], "aba bloqueada não abre")
	t.eq([tabs.reason_row.is_visible_in_tree(), tabs.reason_label.text], [true, "Componentes chegam na versão 0.3.0."], "e mostra o motivo")
	t.eq(tabs.tabs().map(func(b) -> bool: return b.button_pressed), [false, true, false], "a marca continua na aba ativa")
	t.eq(tabs.tabs().map(func(b) -> int: return b.icon_view.kind), [UiIcon.Kind.NONE, UiIcon.Kind.DOT, UiIcon.Kind.DASH],
			"ativa e bloqueada têm símbolo, não só cor")
	t.eq(tabs.tabs()[2].accessibility_description, "Componentes chegam na versão 0.3.0.", "motivo acessível")
	tabs.tabs()[1].grab_focus()
	h.key_action(&"ui_left")
	await h.settle(1)
	h.key_action(&"ui_accept")
	await h.settle()
	t.eq([tabs.selected(), got], ["a", ["b", "a"]], "teclado troca de aba")
	t.is_false(tabs.reason_row.visible, "o motivo some ao trocar")
	t.eq([tabs.select("c"), tabs.select("x"), tabs.selected()], [false, false, "a"], "select recusa bloqueada e desconhecida")
	t.eq([tabs.select("b"), tabs.selected(), got.size()], [true, "b", 2], "select não emite")
	tabs.set_items(TABS)
	t.eq(tabs.selected(), "b", "refazer as abas mantém a ativa")
	tabs.set_items([{"id": "c", "label": "C", "blockedReason": "x"}, {"id": "d", "label": "D"}])
	t.eq(tabs.selected(), "d", "a que saiu dá lugar à primeira aberta")
	h.dispose()


func test_tabs_keep_one_line_without_splitting_words(t) -> void:
	var h = Harness.create(Vector2i(820, 540), Tokens.Profile.LARGE)
	var tabs := UiTabs.new()
	tabs.set_items([{"id": "a", "label": "Contratações de funcionários e pilotos"}, {"id": "b", "label": "Materiais e fornecedores"},
			{"id": "c", "label": "Componentes prontos para montagem"}])
	await _mount(h, tabs)
	var line := Harness.rect(tabs.row)
	for b in tabs.tabs():
		var r := Harness.rect(b)
		t.eq(r.position.y, line.position.y, "%s na mesma linha" % b.item_id)
		t.is_true(r.size.y >= 48.0 and line.end.x <= 820.5, "altura mínima e dentro da tela")
		t.is_true(b.size.x + 0.5 >= b.word_width(), "%s: nenhuma palavra partida" % b.item_id)
		t.is_true(Harness.contains(r, Harness.rect(b.caption)), "%s: texto dentro da aba" % b.item_id)
	t.is_true(tabs.tabs()[0].caption.get_line_count() > 1, "o texto longo quebra entre palavras")
	h.resize(Vector2i(560, 540))
	tabs.set_items([{"id": "a", "label": "Contratações de funcionários e de pilotos para a temporada"}, {"id": "b", "label": "Componentes"}])
	await h.settle(6)
	var small := tabs.tabs()[1]
	t.is_true(small.caption.get_line_count() == 1 and small.size.x + 0.5 >= small.word_width(), "a vizinha longa não espreme a palavra da curta")
	h.resize(Vector2i(1600, 720))
	tabs.set_items(TABS)
	await h.settle(6)
	t.eq(tabs.tabs().map(func(b) -> int: return b.caption.get_line_count()), [1, 1, 1], "com espaço, uma linha de texto")
	h.dispose()


# --- Seletor de seção ---

func test_section_picker(t) -> void:
	var h = Harness.create(Vector2i(600, 540))
	var picker := UiSectionPicker.new()
	var got: Array = []
	picker.section_selected.connect(func(id: String) -> void: got.append(id))
	picker.set_items([{"id": "a", "label": "Resumo"}, {"id": "b", "label": "Movimentações"}, {"id": "c", "label": "Empréstimos"},
			{"id": "d", "label": "Contratos até dezembro"}])
	await _mount(h, picker)
	var options := picker.options()
	t.is_true(options[3].position.y > options[0].position.y, "o que não cabe passa para a linha de baixo")
	for o in options:
		t.is_true(o.size.y >= 48.0 and o.caption.get_line_count() == 1, "%s: alvo de toque e texto inteiro" % o.item_id)
	h.click(options[1])
	h.click(options[1])
	t.eq([picker.selected(), got], ["b", ["b"]], "toque escolhe uma vez")
	options[1].grab_focus()
	h.key_action(&"ui_right")
	await h.settle(1)
	h.key_action(&"ui_accept")
	t.eq([picker.selected(), got], ["c", ["b", "c"]], "teclado escolhe")
	t.eq(options.map(func(o) -> int: return o.icon_view.kind), [0, 0, UiIcon.Kind.CHECK, 0], "a escolhida tem símbolo")
	t.eq([picker.select("x"), picker.select("a"), picker.selected(), got.size()], [false, true, "a", 2], "select não emite")
	h.dispose()


# --- Lista tocável ---

func _items(count: int) -> Array:
	var out: Array = []
	for i in count:
		out.append({"id": "p%d" % i, "title": "Pessoa %d" % i, "details": ["Engenharia", "US$ 1.000", "terceiro dado"],
				"status": {"kind": UiBadge.Status.POSITIVE, "text": "Livre"}, "icon": UiIcon.Kind.PEOPLE})
	return out


func _list(h, count: int = 40) -> UiTouchList:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.host.add_child(scroll)
	var list := UiTouchList.new()
	list.set_items(_items(count))
	scroll.add_child(list)
	await h.settle(6)
	return list


func test_list_rows(t) -> void:
	var h = Harness.create(Vector2i(772, 324), Tokens.Profile.LARGE)
	var list := await _list(h, 3)
	var got: Array = []
	list.item_activated.connect(func(id: String) -> void: got.append(id))
	var row := list.rows()[1]
	t.is_true(row.size.y >= 64.0 and row.size.x == 772.0, "linha inteira, mínimo de 64: %s" % row.size)
	t.eq([row.title_label.text, row.details_label.text, row.badge.text], ["Pessoa 1", "Engenharia · US$ 1.000", "Livre"], "nome, até dois dados e estado")
	t.eq([row.accessibility_name, row.accessibility_description], ["Pessoa 1", "Engenharia · US$ 1.000 · Livre"], "descrição acessível")
	for c: Control in [row.title_label, row.details_label, row.badge]:
		t.is_true(Harness.contains(Harness.rect(row), Harness.rect(c)), "conteúdo dentro da linha")
		h.click(c)
	t.eq(got, ["p1", "p1", "p1"], "tocar em qualquer parte ativa a linha")
	row.grab_focus()
	h.key_action(&"ui_down")
	await h.settle(1)
	h.key_action(&"ui_accept")
	t.eq(got.back(), "p2", "teclado ativa a linha com foco")
	list.set_items([{"id": "x", "title": "Só o nome"}])
	await h.settle()
	t.eq([list.rows().size(), list.rows()[0].details_label, list.rows()[0].badge], [1, null, null], "dados, estado e ícone são opcionais")
	h.dispose()


func test_scrolling_never_activates(t) -> void:
	var h = Harness.create(Vector2i(772, 324))
	var list := await _list(h)
	var got: Array = []
	list.item_activated.connect(func(id: String) -> void: got.append(id))
	var scroll := list.scroll_container()
	var was := Input.is_emulating_touch_from_mouse()
	Input.emulate_touch_from_mouse = true  # o ScrollContainer só arrasta com tela de toque
	# Solta dentro da mesma linha em que apertou: só o arraste pode impedir a ativação.
	var start := Harness.rect(list.rows()[2]).get_center() + Vector2(0, 28)
	await _drag(h, start, start - Vector2(0, 30))
	t.eq(got, [], "arrastar não ativa")
	t.is_true(scroll.scroll_vertical > 0, "arrastar sobre a linha rola (%d)" % scroll.scroll_vertical)
	await h.settle(60)
	start = Harness.rect(list.rows()[3]).get_center()
	await _drag(h, start, start + Vector2(0, 6))
	t.eq(got, ["p3"], "um tremor do dedo ainda é toque")
	Input.emulate_touch_from_mouse = was
	h.dispose()


func test_list_position_survives_the_detail(t) -> void:
	var h = Harness.create(Vector2i(772, 324))
	var list := await _list(h)
	var scroll := list.scroll_container()
	for i in 12:
		if i == 0:
			list.rows()[0].grab_focus()
		else:
			h.key_action(&"ui_down")
		await h.settle(2)
	t.is_true(list.rows()[11].has_focus() and Harness.contains(Harness.rect(scroll), Harness.rect(list.rows()[11])),
			"o foco por teclado leva a linha para a parte visível: %s" % list.position_state())
	scroll.scroll_vertical = 500
	await h.settle(2)
	var state := list.position_state()
	t.eq(state, {"scroll": 500, "focus": "p11", "index": 11}, "posição guardada")
	scroll.free()
	list = await _list(h)
	list.restore_position(state)
	await h.settle(8)
	t.eq(list.position_state(), state, "lista remontada volta à mesma posição e foco")
	# Montada e devolvida no mesmo quadro, antes de o layout existir.
	list.set_items(_items(40).filter(func(item: Dictionary) -> bool: return item["id"] != "p11"))
	list.restore_position(state)
	await h.settle(8)
	t.eq(list.position_state(), {"scroll": 500, "focus": "p12", "index": 11}, "a linha que saiu dá lugar à que ficou no lugar dela")
	h.dispose()


func test_partly_visible_row_does_not_run_from_the_finger(t) -> void:
	var h = Harness.create(Vector2i(772, 324))
	var list := await _list(h)
	var got: Array = []
	list.item_activated.connect(func(id: String) -> void: got.append(id))
	var scroll := list.scroll_container()
	scroll.scroll_vertical = 40
	await h.settle(2)
	var point := Vector2(300, Harness.rect(list.rows()[0]).end.y - 6)
	_mouse(h, point, true)
	await h.settle(4)
	t.eq(scroll.scroll_vertical, 40, "apertar a linha cortada não rola a lista")
	_mouse(h, point, false)
	t.eq(got, ["p0"], "e o toque vale para ela")
	h.dispose()


# --- Seletor de valor ---

func _parse(text: String) -> Variant:
	return text.trim_prefix("$").to_int() if text.trim_prefix("$").is_valid_int() else null


func _stepper(h, config: Dictionary) -> UiStepper:
	var s := UiStepper.new()
	s.configure(({"format": func(v: int) -> String: return "$%d" % v, "texts": STEPPER_TEXTS} as Dictionary).merged(config))
	await _mount(h, s)
	return s


func test_stepper_limits_and_steps(t) -> void:
	var h = Harness.create(Vector2i(600, 400), Tokens.Profile.LARGE)
	var s := await _stepper(h, {"min": 10, "max": 45, "step": 10, "value": 30})
	var got: Array = []
	s.value_changed.connect(func(v: int) -> void: got.append(v))
	t.eq([s.min_label.text, s.max_label.text, s.value_label.text], ["Mínimo $10", "Máximo $45", "$30"], "valor e limites visíveis, escritos pela tela")
	for b: Button in [s.less_button, s.more_button]:
		t.is_true(b.size.x >= 64.0 and b.size.y >= 64.0, "botão de 64")
	for i in 3:
		h.click(s.more_button)
		await h.settle(1)
	t.eq([s.value(), got, s.more_button.disabled], [45, [40, 45], true], "sobe até o máximo e para, mesmo fora do passo")
	for i in 6:
		h.click(s.less_button)
		await h.settle(1)
	t.eq([s.value(), got, s.less_button.disabled], [10, [40, 45, 40, 30, 20, 10], true], "desce pelas paradas até o mínimo")
	t.is_false(s.input.visible, "sem leitura de texto, não há digitação")
	h.dispose()


func test_stepper_keyboard_focus_at_the_limit(t) -> void:
	var h = Harness.create(Vector2i(600, 400))
	var s := await _stepper(h, {"min": 0, "max": 2, "step": 1, "value": 1})
	s.more_button.grab_focus()
	h.key_action(&"ui_accept")
	await h.settle(2)
	t.eq([s.value(), s.less_button.has_focus()], [2, true], "no limite, o foco passa ao outro botão")
	h.key_action(&"ui_accept")
	t.eq(s.value(), 1, "e o teclado continua")
	h.dispose()


func test_stepper_typing(t) -> void:
	var h = Harness.create(Vector2i(600, 400))
	var s := await _stepper(h, {"min": 10, "max": 1000, "step": 10, "value": 30, "parse": _parse})
	var got: Array = []
	s.value_changed.connect(func(v: int) -> void: got.append(v))
	t.is_false(s.value_label.visible, "o campo toma o lugar do texto")
	for c: Array in [["123", 123, "vale exato, fora do passo"], ["5000", 1000, "acima do máximo"], ["1", 10, "abaixo do mínimo"]]:
		h.click(s.input)
		await h.settle(1)
		h.type_text(c[0])  # o texto anterior estava selecionado
		await h.key(KEY_ENTER)
		t.eq([s.value(), s.input.text], [c[1], "$%d" % c[1]], c[2])
	t.eq(got, [123, 1000, 10], "uma emissão por valor")
	s.input.text = "abc"
	s.commit()
	t.eq([s.value(), s.input.text, s.error_label.visible, s.error_label.text], [10, "$10", true, "Digite só números."], "texto inválido volta ao valor, com aviso")
	# Digitou e tocou direto no botão: primeiro vale o digitado, depois o passo.
	h.click(s.input)
	await h.settle(1)
	h.type_text("123")
	h.click(s.more_button)
	await h.settle(1)
	t.eq([s.value(), s.error_label.visible], [130, false], "de 123, o + vai à próxima parada, e o aviso some")
	h.click(s.less_button)
	t.eq(s.value(), 120, "e o − volta uma parada")
	h.dispose()


func test_stepper_fixed_values(t) -> void:
	var h = Harness.create(Vector2i(600, 400))
	var s := await _stepper(h, {"values": [6, 12, 24, 36], "value": 20, "parse": _parse})
	t.eq([s.value(), s.input.visible, s.max_label.text], [12, false, "Máximo $36"], "fora da lista, fica o anterior; sem digitação")
	for i in 3:
		h.click(s.more_button)
		await h.settle(1)
	t.eq([s.value(), s.more_button.disabled], [36, true], "anda só pela lista")
	t.is_false(s.configure({"min": 5, "max": 4, "format": str, "texts": STEPPER_TEXTS}), "sem valor possível")
	t.eq([s.less_button.disabled, s.more_button.disabled, s.value_label.text], [true, true, ""], "fica bloqueado")
	var big := 9_000_000_000_000_000_000
	s.configure({"min": 0, "max": 9_223_372_036_854_775_807, "step": big, "value": big, "format": str, "texts": STEPPER_TEXTS})
	h.click(s.more_button)
	t.eq(s.value(), 9_223_372_036_854_775_807, "a soma não estoura o inteiro")
	h.dispose()


func _wait(seconds: float) -> void:
	await Harness.tree().create_timer(seconds).timeout


## Espera pelo valor, com teto: a máquina pode ficar lenta por alguns segundos.
func _wait_value(h, s: UiStepper, wanted: int) -> void:
	var limit := Time.get_ticks_msec() + 5000
	while s.value() < wanted and Time.get_ticks_msec() < limit:
		await h.settle(1)


func test_stepper_long_press(t) -> void:
	var h = Harness.create(Vector2i(600, 400))
	var s := await _stepper(h, {"min": 0, "max": 5, "step": 1, "value": 0})
	var center := Harness.rect(s.more_button).get_center()
	_mouse(h, center, true)
	await h.settle(1)
	t.eq(s.value(), 0, "apertar ainda não soma")
	await _wait_value(h, s, 2)
	var held := s.value()
	t.eq(held, 2, "segurar repete, um passo por vez")
	_mouse(h, center, false)
	await _wait(UiStepper.REPEAT_INTERVAL * 4)
	t.eq(s.value(), held, "soltar encerra a repetição e não soma mais um")
	_mouse(h, center, true)
	await _wait_value(h, s, 5)
	await _wait(UiStepper.REPEAT_INTERVAL * 2)
	t.eq(s.value(), 5, "segurar para no limite")
	_mouse(h, center, false)
	s.configure({"min": 0, "max": 5, "step": 1, "value": 0, "format": str, "texts": STEPPER_TEXTS})
	await h.settle(2)
	_mouse(h, center, true)
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait(UiStepper.REPEAT_DELAY + UiStepper.REPEAT_INTERVAL * 2)
	t.eq(s.value(), 0, "sair do aplicativo com o dedo na tela encerra a repetição")
	h.dispose()


# --- Painel de carregamento ---

func test_loading_is_drawn_before_the_work(t) -> void:
	var h = Harness.create(Vector2i(960, 540), Tokens.Profile.LARGE)
	var loading := UiLoading.new()
	h.host.add_child(loading)
	loading.set_insets(SafeArea.from_logical(48, 16, 24, 16))
	await h.settle()
	var log: Array = []
	loading.panel.draw.connect(func() -> void: log.append("desenhado"))
	loading.shown.connect(func() -> void: log.append("pode começar"))
	var frame := Engine.get_process_frames()
	loading.open("Salvando…")
	t.eq(log, [], "nada é liberado na abertura")
	for i in 10:
		if not log.has("pode começar"):
			await h.settle(1)
	t.eq([log.front(), log.back(), log.count("pode começar")], ["desenhado", "pode começar", 1], "desenha antes de liberar, uma vez")
	t.is_true(Engine.get_process_frames() >= frame + 2, "o quadro desenhado já foi para a tela")
	t.is_true(Harness.contains(Rect2(64, 32, 960 - 64 - 40, 540 - 64), Harness.rect(loading.panel)), "painel dentro da área segura")
	t.eq([loading.message_label.text, loading.stop_button.visible], ["Salvando…", false], "diz o que está fazendo, sem parar")
	log.clear()
	loading.close()
	loading.open("Carregando…")
	loading.close()
	await h.settle(6)
	t.is_false(log.has("pode começar"), "fechado antes de aparecer não libera nada")
	loading.open("Primeira")
	loading.open("Segunda")
	await h.settle(6)
	t.eq([log.count("pode começar"), loading.message_label.text], [1, "Segunda"], "reaberto, só a última abertura libera")
	h.dispose()


func test_loading_blocks_everything_behind(t) -> void:
	var h = Harness.create(Vector2i(960, 540))
	var behind := UiButton.new()
	behind.text = "Atrás"
	h.host.add_child(behind)
	var clicks: Array = []
	behind.activated.connect(func() -> void: clicks.append(1))
	var loading := UiLoading.new()
	h.host.add_child(loading)
	await h.settle()
	behind.button.grab_focus()
	t.is_false(loading.handle_back(), "fechado, não trata o voltar")
	var stops: Array = []
	loading.stop_requested.connect(func() -> void: stops.append(1))
	loading.open("Salvando…")
	await h.settle()
	for action in [&"ui_accept", &"ui_focus_next", &"ui_accept", &"ui_focus_prev", &"ui_accept", &"ui_up", &"ui_accept", &"ui_cancel"]:
		h.key_action(action)
		await h.settle(1)
	h.click(behind.button)
	t.eq([clicks, stops, loading.is_open()], [[], [], true], "toque, teclado e Escape não passam nem fecham")
	t.eq([loading.handle_back(), loading.is_open(), stops], [true, true, []], "o voltar é tratado e não sai")
	loading.close()
	await h.settle(1)
	t.is_true(behind.button.has_focus(), "fechar devolve o foco")
	h.dispose()


func test_loading_stop_is_asked_once(t) -> void:
	for how in ["toque", "teclado", "voltar", "escape"]:
		var h = Harness.create(Vector2i(960, 540))
		var loading := UiLoading.new()
		h.host.add_child(loading)
		await h.settle()
		var stops: Array = []
		loading.stop_requested.connect(func() -> void: stops.append(1))
		loading.open("Avançando… 13 jan", "Parar")
		await h.settle()
		for i in 2:
			match how:
				"toque": h.click(loading.stop_button.button)
				"teclado": h.key_action(&"ui_accept")
				"voltar": loading.handle_back()
				"escape": h.key_action(&"ui_cancel")
			await h.settle(2)
		t.eq([stops.size(), loading.is_open(), loading.stop_button.disabled], [1, true, true], "%s: um pedido, e quem abriu decide quando fechar" % how)
		loading.set_message("Terminando o turno…")
		t.eq(loading.message_label.text, "Terminando o turno…", "o texto muda durante a operação")
		loading.open("Avançando… 16 jan", "Parar")
		t.is_false(loading.stop_button.disabled, "nova abertura volta a oferecer a parada")
		h.dispose()


# --- Ícones ---

func test_menu_icons_are_drawn(t) -> void:
	var h = Harness.create(Vector2i(400, 100))
	var row := HBoxContainer.new()
	h.host.add_child(row)
	var drawn: Array = []
	var kinds := range(UiIcon.Kind.HOME, UiIcon.Kind.ANALYSIS + 1)
	for kind: int in kinds:
		var icon := UiIcon.new(kind, Tokens.TEXT, 22)
		icon.draw.connect(func() -> void: drawn.append(kind))
		row.add_child(icon)
	await h.settle()
	drawn.sort()
	t.eq([kinds.size(), drawn], [8, kinds], "oito ícones, desenhados sem erro")
	# Sem tela, não há pixel a comparar: o desenho em si está nas capturas.
	var source := FileAccess.get_file_as_string("res://ui/components/ui_icon.gd")
	for kind: int in kinds:
		var kind_name: String = UiIcon.Kind.keys()[kind]
		t.eq(source.count("\t\tKind.%s:" % kind_name), 1, "%s tem desenho próprio" % kind_name)
	h.dispose()
