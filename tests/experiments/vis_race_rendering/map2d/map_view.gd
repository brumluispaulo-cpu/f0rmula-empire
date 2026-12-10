extends Control
## VIS-LAB-003 (2D) — mapa bidimensional da sessão. Lê o relógio (snapshots) e
## nunca altera a simulação. Pista com 3 ou 5 setores identificados por cor E
## rótulo (S1…SN), linha de chegada, sentido, pit lane; marcadores circulares na
## cor da equipe com o número do piloto; destaque da equipe do jogador; três modos
## de sobreposição; zoom e deslocamento (roda, arrasto, pinça e botões).

const MapCircuit := preload("res://tests/experiments/vis_race_rendering/map2d/map_circuit.gd")
const MapClock := preload("res://tests/experiments/vis_race_rendering/map2d/map_clock.gd")
const M := preload("res://tests/experiments/vis_race_rendering/map2d/map_markers.gd")

## Paleta dos setores (TSV-U01: pelo menos 5 cores; N setores usam as N primeiras).
## Distintas entre si e da pit lane (cinza-claro tracejado).
const SECTOR_COLORS: Array[Color] = [
	Color("#38bdf8"), Color("#fbbf24"), Color("#a3e635"), Color("#c084fc"), Color("#fb7185"),
]
const PIT_COLOR := Color("#e5e7eb")
const TRACK_COLOR := Color("#4b5563")
const TRACK_EDGE := Color("#0b0f17")
const ZOOM_MIN := 1.0
const ZOOM_MAX := 10.0
const FOLLOW_ZOOM := 2.5
const MARGIN := 28.0
const LEGEND_H := 34.0  # faixa inferior de legenda
const HUD_TOP := 64.0  # faixa dos botões
const ANDROID_SCALE := 1.5
const PART_ALL := 0
const PART_SHAPE := 1
const PART_TEXT := 2
const SPREAD_SMOOTH := 14.0  # 1/s: suavização do deslocamento dos marcadores

var circuit: MapCircuit
var clock: MapClock
var count := 0
var category := ""
var player_team := 0
var numbers := PackedInt32Array()
var overlap_mode := M.MODE_SPREAD
var zoom := 1.0
var center := Vector2.ZERO  # ponto do mundo no centro da área do mapa
var follow_player := false
var show_hud := true
## Escala dos marcadores e do número: 1,0 = medida de mesa; ANDROID_SCALE = alvo
## de legibilidade em celular (ver relatório: 1 px lógico = 0,6 dp num 1080p de 400 ppi).
var marker_scale := 1.0
## Métricas do último quadro (µs) para o benchmark.
var last_layout_us := 0
var last_draw_us := 0
var last_overlaps := 0
var batch_text := true  # ver _draw_cars
var measure_overlaps := false  # métrica O(n²), fora do tempo de layout

var _font: Font
var _num_font: FontVariation
var _true_pos := PackedVector2Array()
var _disp_pos := PackedVector2Array()
var _radius := PackedFloat32Array()
var _rank := PackedInt32Array()
var _pinned := PackedByteArray()
var _visible := PackedByteArray()
var _badges: Array[Dictionary] = []
var _poly_world := PackedVector2Array()  # pista simplificada (a cada 4 m)
var _sector_world: Array[PackedVector2Array] = []
var _dragging := false
var _touches := {}
var _offset := PackedVector2Array()  # deslocamento suavizado de cada marcador (px)
var _buttons := {}
var _has_disp := false
var _ci: CanvasItem  # camada em que os _draw_* desenham
var _track_layer: Control
var _car_layer: Control
var _last_cam := Vector4.INF
var last_track_draw_us := 0
var track_redraws := 0


func setup(p_circuit: MapCircuit, p_clock: MapClock, p_count: int, p_category: String, p_player_team := 0) -> void:
	circuit = p_circuit
	clock = p_clock
	count = p_count
	category = p_category
	player_team = p_player_team
	numbers = M.car_numbers(count)
	_font = ThemeDB.fallback_font
	_num_font = FontVariation.new()
	_num_font.base_font = _font
	_num_font.variation_embolden = 0.9
	_true_pos.resize(count)
	_disp_pos.resize(count)
	_offset.resize(count)
	_offset.fill(Vector2.ZERO)
	_radius.resize(count)
	_rank.resize(count)
	_pinned.resize(count)
	_visible.resize(count)
	for i in count:
		_pinned[i] = 1 if M.team_of(i) == player_team else 0
	_poly_world.clear()
	_sector_world.clear()
	for i in circuit.sector_count():
		_sector_world.append(PackedVector2Array())
	var step := 4
	for k in range(0, circuit.sample_count(), step):
		_poly_world.append(circuit.points[k])
		_sector_world[circuit.sector_of(k * MapCircuit.DS)].append(circuit.points[k])
	_poly_world.append(circuit.points[0])
	for i in _sector_world.size():  # cada trecho termina exatamente no limite do setor
		_sector_world[i].insert(0, circuit.point_at(circuit.sector_start(i)))
		_sector_world[i].append(circuit.point_at(circuit.sector_ends[i]))
	center = circuit.bounds().get_center()
	zoom = 1.0
	_has_disp = false
	_build_hud()


# ---------------------------------------------------------------- câmera do mapa

func map_rect() -> Rect2:
	var top := HUD_TOP if show_hud else 0.0
	return Rect2(Vector2(0, top), size - Vector2(0, top + LEGEND_H))


func base_scale() -> float:
	var r := map_rect().grow(-MARGIN)
	var b := circuit.bounds()
	return minf(r.size.x / b.size.x, r.size.y / b.size.y)


func world_to_screen(p: Vector2) -> Vector2:
	return map_rect().get_center() + (p - center) * base_scale() * zoom


func screen_to_world(p: Vector2) -> Vector2:
	return center + (p - map_rect().get_center()) / (base_scale() * zoom)


func set_zoom(z: float, anchor_screen := Vector2(-1, -1)) -> void:
	var anchor := map_rect().get_center() if anchor_screen.x < 0.0 else anchor_screen
	var w := screen_to_world(anchor)
	zoom = clampf(z, ZOOM_MIN, ZOOM_MAX)
	center += w - screen_to_world(anchor)  # mantém o ponto sob o dedo/cursor
	_clamp_center()


func pan_pixels(d: Vector2) -> void:
	center -= d / (base_scale() * zoom)
	_clamp_center()


func fit() -> void:
	zoom = 1.0
	center = circuit.bounds().get_center()
	follow_player = false


## O centro não sai dos limites do circuito: o mapa nunca fica vazio.
func _clamp_center() -> void:
	var b := circuit.bounds()
	center = center.clamp(b.position, b.end)


func _gui_input(ev: InputEvent) -> void:
	# Toque: o Godot também emula mouse a partir do toque (padrão do projeto); os
	# eventos emulados são ignorados para o arrasto não contar duas vezes.
	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = true
		else:
			_touches.erase(st.index)
		return
	if ev is InputEventScreenDrag:
		if _touches.size() == 1:  # com dois dedos, quem decide é o gesto de pinça
			follow_player = false
			pan_pixels((ev as InputEventScreenDrag).relative)
		return
	if ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_zoom(zoom * 1.25, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_zoom(zoom / 1.25, mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
	elif ev is InputEventMouseMotion and _dragging:
		follow_player = false
		pan_pixels((ev as InputEventMouseMotion).relative)
	elif ev is InputEventMagnifyGesture:
		var g := ev as InputEventMagnifyGesture
		set_zoom(zoom * g.factor, g.position)
	elif ev is InputEventPanGesture:
		follow_player = false
		pan_pixels(-(ev as InputEventPanGesture).delta * 8.0)


## Liga o acompanhamento da equipe do jogador (aproxima uma vez; depois o zoom é livre).
func follow_team() -> void:
	follow_player = true
	if zoom < FOLLOW_ZOOM:
		zoom = FOLLOW_ZOOM


# ---------------------------------------------------------------- HUD (botões)

func _build_hud() -> void:
	for c in get_children():
		c.queue_free()
	_buttons.clear()
	_track_layer = Control.new()
	_car_layer = Control.new()
	for layer: Control in [_track_layer, _car_layer]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_track_layer.draw.connect(_on_track_layer_draw)
	_car_layer.draw.connect(_on_car_layer_draw)
	_last_cam = Vector4.INF
	var bar := HBoxContainer.new()
	bar.position = Vector2(8, 8)
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	for x in MapClock.SPEEDS:
		_add_button(bar, "%dx" % int(x), func() -> void: clock.set_speed(x))
	_add_button(bar, "II", func() -> void: clock.paused = not clock.paused)
	_add_button(bar, "−", func() -> void: set_zoom(zoom / 1.5))
	_add_button(bar, "+", func() -> void: set_zoom(zoom * 1.5))
	_add_button(bar, "Ajustar", fit)
	_add_button(bar, "Minha equipe", follow_team)
	_add_button(bar, "Sobreposição", func() -> void: overlap_mode = (overlap_mode + 1) % 3)
	bar.visible = show_hud


func _add_button(parent: Control, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(48, 48)  # alvo de toque de 48 px (Android)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = M.PANEL
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	var sp := sb.duplicate() as StyleBoxFlat
	sp.bg_color = M.ACCENT
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_color_override("font_color", M.TEXT)
	b.pressed.connect(cb)
	parent.add_child(b)
	_buttons[text] = b


# ---------------------------------------------------------------- quadro

func _process(delta: float) -> void:
	if circuit == null:
		return
	layout(delta)
	request_redraw()


## Pede o redesenho dos carros; a pista só se a câmera mudou desde o último.
func request_redraw() -> void:
	var cam := Vector4(center.x, center.y, zoom, size.x * 10000.0 + size.y)
	if cam != _last_cam:
		_last_cam = cam
		_track_layer.queue_redraw()
	_car_layer.queue_redraw()


## Calcula posições na tela, raios, ordem e o tratamento de sobreposição.
## Público para que os testes e o benchmark chamem sem árvore de cena.
func layout(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var ord := clock.order()
	for r in ord.size():
		_rank[ord[r]] = r
	if follow_player:
		var lead := -1
		for i in count:
			if _pinned[i] and (lead < 0 or _rank[i] < _rank[lead]):
				lead = i
		if lead >= 0:
			var target := circuit.map_point(clock.s_of(lead), clock.in_pit(lead))
			center = center.lerp(target, 1.0 - exp(-delta * 6.0)) if _has_disp else target
	var r0 := marker_radius()
	for i in count:
		_true_pos[i] = world_to_screen(circuit.map_point(clock.s_of(i), clock.in_pit(i)))
		_radius[i] = r0 * (1.25 if _pinned[i] else 1.0)
	_badges.clear()
	_visible.fill(1)
	var target := _true_pos
	if overlap_mode == M.MODE_SPREAD:
		target = M.spread(_true_pos, _radius, _rank, _pinned, r0 * 2.6)
	elif overlap_mode == M.MODE_GROUP:
		var g := M.group(_true_pos, _radius, _rank, _pinned)
		_visible = g["visible"]
		_badges.assign(g["badges"])
	# A suavização atua sobre o DESLOCAMENTO (marcador - posição real), não sobre a
	# posição na tela: o marcador acompanha o carro, o zoom e o deslocamento do
	# mapa sem atraso; só o afastamento entre marcadores muda de forma gradual.
	var k := 1.0 - exp(-delta * SPREAD_SMOOTH) if delta > 0.0 else 1.0
	if not _has_disp or overlap_mode != M.MODE_SPREAD:
		k = 1.0
		_has_disp = true
	for i in count:
		_offset[i] = _offset[i].lerp(target[i] - _true_pos[i], k)
		_disp_pos[i] = _true_pos[i] + _offset[i]
	last_layout_us = Time.get_ticks_usec() - t0
	if measure_overlaps:
		last_overlaps = visible_overlaps()


func visible_overlaps() -> int:
	var vis_pos := PackedVector2Array()
	var vis_r := PackedFloat32Array()
	for i in count:
		if _visible[i]:
			vis_pos.append(_disp_pos[i])
			vis_r.append(_radius[i])
	return M.overlap_pairs(vis_pos, vis_r)


func true_positions() -> PackedVector2Array:
	return _true_pos


func shown_positions() -> PackedVector2Array:
	return _disp_pos


func shown_flags() -> PackedByteArray:
	return _visible


func badge_count() -> int:
	return _badges.size()


## Raio do marcador: um pouco menor com mais carros; cresce devagar com o zoom.
func marker_radius() -> float:
	var base := 11.5 if count <= 24 else (11.0 if count <= 28 else 10.5)
	return base * marker_scale * (1.0 + 0.22 * log(zoom) / log(2.0))


func number_font_size() -> int:
	return maxi(11, int(roundf(marker_radius() * 1.15)))


## Duas camadas: a pista (redesenhada só quando a câmera ou o tamanho mudam) e os
## carros/legenda (a cada quadro). O fundo é desenhado pelo próprio Control.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), M.BG)


func _on_track_layer_draw() -> void:
	if circuit == null:
		return
	var t0 := Time.get_ticks_usec()
	_ci = _track_layer
	_draw_track()
	last_track_draw_us = Time.get_ticks_usec() - t0
	track_redraws += 1


func _on_car_layer_draw() -> void:
	if circuit == null:
		return
	var t0 := Time.get_ticks_usec()
	_ci = _car_layer
	_draw_cars()
	_draw_legend()
	last_draw_us = Time.get_ticks_usec() - t0


func _xf_poly(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(poly.size())
	var c := map_rect().get_center()
	var k := base_scale() * zoom
	for i in poly.size():
		out[i] = c + (poly[i] - center) * k
	return out


func _track_px() -> float:
	return clampf(MapCircuit.WIDTH * base_scale() * zoom, 9.0, 48.0)


func _draw_track() -> void:
	var w := _track_px()
	var track := _xf_poly(_poly_world)
	_ci.draw_polyline(track, TRACK_EDGE, w + 4.0, true)
	# pit lane: tracejada, por baixo da pista nas rampas
	var pit := _xf_poly(circuit.pit_points)
	_ci.draw_polyline(pit, TRACK_EDGE, w * 0.55 + 3.0, true)
	_ci.draw_polyline(pit, TRACK_COLOR.darkened(0.2), w * 0.55, true)
	_draw_dashed_poly(pit, PIT_COLOR, maxf(2.0, w * 0.16), 10.0)
	_ci.draw_polyline(track, TRACK_COLOR, w, true)
	# setores: faixa central colorida + rótulo S1…SN no início de cada setor
	for i in _sector_world.size():
		_ci.draw_polyline(_xf_poly(_sector_world[i]), SECTOR_COLORS[i], maxf(3.0, w * 0.28), true)
	for i in circuit.sector_count():
		var s := circuit.sector_start(i)
		var p := world_to_screen(circuit.point_at(s))
		var nrm := circuit.left_at(s)
		# traço perpendicular no limite (forma, não só cor)
		_ci.draw_line(p - nrm * (w * 0.5 + 3.0), p + nrm * (w * 0.5 + 3.0), M.TEXT if i > 0 else Color.WHITE, 3.0)
		if i == 0:
			_draw_finish_line(p, nrm, circuit.tangent_at(s), w)
		var side := -circuit.pit_side if _near_pit(s) else 1.0
		_chip(p + nrm * side * (w * 0.5 + 18.0), "S%d" % (i + 1), SECTOR_COLORS[i])
	# sentido: setas a cada 1/6 de volta
	for k in 6:
		var s := circuit.length * (k + 0.5) / 6.0
		var p := world_to_screen(circuit.point_at(s))
		var t := circuit.tangent_at(s)
		var nrm := Vector2(t.y, -t.x)
		var a := w * 0.3 + 3.0
		_ci.draw_colored_polygon(PackedVector2Array([p + t * a, p - t * a * 0.6 + nrm * a, p - t * a * 0.6 - nrm * a]),
			Color(1, 1, 1, 0.55))
	# rótulo da pit lane
	var mid := pit[pit.size() / 2]
	var u_mid := circuit.pit_entry + circuit.pit_window() * 0.5
	_chip(mid + circuit.left_at(u_mid) * circuit.pit_side * (w * 0.4 + 16.0), "BOX", PIT_COLOR)


func _near_pit(s: float) -> bool:
	var u := fposmod(s - circuit.pit_entry, circuit.length)
	return u <= circuit.pit_window() + 60.0 or u > circuit.length - 60.0


func _draw_finish_line(p: Vector2, nrm: Vector2, t: Vector2, w: float) -> void:
	var cells := 6
	var cw := (w + 6.0) / cells
	for c in cells:
		for row in 2:
			var a := p - nrm * (w * 0.5 + 3.0) + nrm * cw * c + t * cw * (row - 1)
			var col := Color.WHITE if (c + row) % 2 == 0 else Color.BLACK
			_ci.draw_colored_polygon(PackedVector2Array([a, a + nrm * cw, a + nrm * cw + t * cw, a + t * cw]), col)


func _draw_dashed_poly(poly: PackedVector2Array, col: Color, width: float, dash: float) -> void:
	# um único comando (draw_multiline) com todos os traços
	var segs := PackedVector2Array()
	var on := true
	var left := dash
	for i in poly.size() - 1:
		var a := poly[i]
		var b := poly[i + 1]
		var seg := a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var l := minf(left, seg - pos)
			if on:
				segs.append(a.lerp(b, pos / seg))
				segs.append(a.lerp(b, (pos + l) / seg))
			pos += l
			left -= l
			if left <= 0.0:
				on = not on
				left = dash
	if segs.size() >= 2:
		_ci.draw_multiline(segs, col, width)


func _chip(p: Vector2, text: String, col: Color) -> void:
	var fs := 13
	var sz := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var r := Rect2(p - Vector2(sz.x * 0.5 + 6, 10), Vector2(sz.x + 12, 20))
	_ci.draw_rect(r, M.PANEL)
	_ci.draw_rect(r, col, false, 2.0)
	_ci.draw_string(_font, Vector2(r.position.x + 6, r.position.y + 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, M.TEXT)


func _draw_cars() -> void:
	var fs := number_font_size()
	var r_view := map_rect()
	# linhas de ligação: posição real -> marcador deslocado
	if overlap_mode == M.MODE_SPREAD:
		for i in count:
			if _true_pos[i].distance_to(_disp_pos[i]) > _radius[i] * 0.6:
				_ci.draw_line(_true_pos[i], _disp_pos[i], Color(M.TEXT, 0.55), 1.5)
				_ci.draw_circle(_true_pos[i], 2.5, M.TEXT)
	# do último para o líder; equipe do jogador por cima de todos
	var ord := clock.order()
	# batch_text: formas de todos e depois números de todos (por camada), em vez de
	# alternar forma/texto por marcador; menos trocas de textura = menos chamadas.
	for pass_i in 2:
		var parts := [PART_SHAPE, PART_TEXT] if batch_text else [PART_ALL]
		for part: int in parts:
			for r in range(ord.size() - 1, -1, -1):
				var i := ord[r]
				if (pass_i == 0) == bool(_pinned[i]) or not _visible[i]:
					continue
				_draw_marker(i, _disp_pos[i], _radius[i], fs, r == 0, part)
	for b in _badges:
		var p: Vector2 = b["pos"] + Vector2(-marker_radius() * 0.5, -marker_radius() * 2.1)
		var txt := "+%d" % int(b["count"])
		var sz := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var rr := Rect2(p - Vector2(2, 9), Vector2(sz.x + 8, 18))
		_ci.draw_rect(rr, M.TEXT)
		_ci.draw_string(_font, rr.position + Vector2(4, 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, M.BG)
	# indicador de borda para carros do jogador fora da área visível
	var inner := r_view.grow(-14)
	for i in count:
		if _pinned[i] and not inner.has_point(_disp_pos[i]):
			var c := r_view.get_center()
			var d := (_disp_pos[i] - c).normalized()
			var t := 1e9
			for axis in 2:
				if absf(d[axis]) > 1e-4:
					var lim := inner.end[axis] if d[axis] > 0 else inner.position[axis]
					t = minf(t, (lim - c[axis]) / d[axis])
			var e := c + d * t
			var nrm := Vector2(-d.y, d.x)
			_ci.draw_colored_polygon(PackedVector2Array([e + d * 10, e - d * 6 + nrm * 9, e - d * 6 - nrm * 9]), M.ACCENT)
			_draw_marker(i, e - d * 22, marker_radius(), fs, false)


func _draw_marker(i: int, p: Vector2, r: float, fs: int, leader: bool, part := PART_ALL) -> void:
	var fill := M.team_color(M.team_of(i))
	if part != PART_TEXT:
		_draw_marker_shape(i, p, r, fill, leader)
	if part == PART_SHAPE:
		return
	var txt := str(numbers[i])
	var sz := _num_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var asc := _num_font.get_ascent(fs)
	var desc := _num_font.get_descent(fs)
	var base := p + Vector2(-sz.x * 0.5, (asc - desc) * 0.5)
	_ci.draw_string(_num_font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, M.number_color(fill))


func _draw_marker_shape(i: int, p: Vector2, r: float, fill: Color, leader: bool) -> void:
	if _pinned[i]:
		_ci.draw_circle(p, r + 5.0, M.ACCENT)  # halo da equipe do jogador
		_ci.draw_circle(p, r + 2.5, Color.WHITE)
	else:
		_ci.draw_circle(p, r + 1.5, M.ring_color(fill))
	_ci.draw_circle(p, r, fill)
	if leader:
		_ci.draw_arc(p, r + (6.5 if _pinned[i] else 3.0), 0, TAU, 24, Color("#fbbf24"), 2.0, true)


func _draw_legend() -> void:
	var y := size.y - 12.0
	var x := 12.0
	var cat := {"bronze": "Empire Bronze", "silver": "Empire Silver", "gold": "Empire Gold"}
	var head := "%s · %s · %d carros · %d setores · %.2f km · %s" % [circuit.name, cat.get(category, category), count,
		circuit.sector_count(), circuit.length / 1000.0, "%dx" % int(clock.time_scale) + (" (pausa)" if clock.paused else "")]
	_ci.draw_rect(Rect2(0, y - 22, size.x, 34), Color(M.BG, 0.85))
	_ci.draw_string(_font, Vector2(x, y - 4), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, M.TEXT)
	# pilotos do jogador: posição e número (texto, não só cor)
	var ord := clock.order()
	var mine := []
	for r in ord.size():
		if _pinned[ord[r]]:
			mine.append("P%d #%d%s" % [r + 1, numbers[ord[r]], " BOX" if clock.in_pit(ord[r]) else ""])
	var txt := "Sua equipe: " + "  ".join(PackedStringArray(mine))
	var sz := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	_ci.draw_string(_font, Vector2(size.x - sz.x - 12, y - 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, M.TEXT)
	var mode_names := ["sem tratamento", "afastar", "agrupar"]
	var info := "Volta %d · sobreposição: %s · zoom %.1fx" % [_lap(), mode_names[overlap_mode], zoom]
	var isz := _font.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	_ci.draw_rect(Rect2(size.x - isz.x - 20, 12, isz.x + 12, 22), Color(M.PANEL, 0.9))
	_ci.draw_string(_font, Vector2(size.x - isz.x - 14, 28), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, M.TEXT)


func _lap() -> int:
	var ord := clock.order()
	if ord.is_empty():
		return 0
	return maxi(1, int(floorf(clock.s_of(ord[0]) / circuit.length)) + 1)
