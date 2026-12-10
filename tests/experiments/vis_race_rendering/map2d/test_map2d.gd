extends SceneTree
## VIS-LAB-003 (2D) — testes de CPU (sem GPU). Uso:
##   godot --headless --path . --script res://tests/experiments/vis_race_rendering/map2d/test_map2d.gd
## Oráculos independentes: dimensões do oval vindas da descrição textual, WCAG
## recalculado por varredura de cores, hashes comparados entre execuções.

const MapCircuit := preload("res://tests/experiments/vis_race_rendering/map2d/map_circuit.gd")
const MapSim := preload("res://tests/experiments/vis_race_rendering/map2d/map_sim.gd")
const MapClock := preload("res://tests/experiments/vis_race_rendering/map2d/map_clock.gd")
const MapView := preload("res://tests/experiments/vis_race_rendering/map2d/map_view.gd")
const M := preload("res://tests/experiments/vis_race_rendering/map2d/map_markers.gd")

const DIR := "res://tests/experiments/vis_race_rendering/map2d/"

var _tests := 0
var _asserts := 0
var _fails: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		t01_oval_049, t02_setores_3_e_5, t03_pit_lane, t04_sim_deterministica, t05_independencia_quadro,
		t06_velocidades, t07_paradas_e_setores, t08_contraste, t09_sobreposicao, t10_zoom_e_deslocamento,
		t11_numeros_e_equipes, t12_isolamento,
	]
	for t in tests:
		_current = t.get_method()
		_tests += 1
		var before := _fails.size()
		t.call()
		print("[map2d] %s %s" % ["OK  " if _fails.size() == before else "FALHA", _current])
	print("[map2d] %d testes, %d asserções, %d falhas" % [_tests, _asserts, _fails.size()])
	for f in _fails:
		print("[map2d]   " + f)
	print("[map2d] RESULTADO: %s" % ("SUCESSO" if _fails.is_empty() else "FALHA"))
	quit(0 if _fails.is_empty() else 1)


func check(cond: bool, msg: String) -> void:
	_asserts += 1
	if not cond:
		_fails.append("%s: %s" % [_current, msg])


# 049: 4.022 m = 2 x 1.006 + 2 x 201 + 4 x 402 (descrição da TSV rev. 1.1), três
# setores, anti-horário no mapa, quatro curvas.
func t01_oval_049() -> void:
	var c: MapCircuit = MapCircuit.empire_speedway_049()
	check(c.is_valid(), "oval válido")
	check(absf(c.length - 4022.0) <= 2.0, "extensão %.1f m ~ 4022 m" % c.length)
	check(c.sector_count() == 3, "três setores")
	check(c.kind == "oval" and c.id == "049", "tipo e ID")
	check(c.signed_area_ccw() > 0.0, "sentido anti-horário no mapa")
	# curvas = trechos contíguos com |curvatura| > 1/1000 m⁻¹
	var n := c.sample_count()
	var curves := 0
	var prev := absf(c.curvature[n - 1]) > 0.001
	for k in n:
		var cur := absf(c.curvature[k]) > 0.001
		if cur and not prev:
			curves += 1
		prev = cur
	check(curves == 4, "quatro curvas (%d)" % curves)
	# raio nas curvas ~ 402 / (pi/2) = 255,9 m
	var kmax := 0.0
	for k in n:
		kmax = maxf(kmax, absf(c.curvature[k]))
	check(absf(1.0 / kmax - 255.9) < 8.0, "raio %.1f m ~ 256 m" % (1.0 / kmax))
	# S1 termina na saída da curva 2 (503 + 402 + 201 + 402 = 1508 m)
	check(absf(c.sector_ends[0] - 1508.0) < 3.0, "fim de S1 %.1f" % c.sector_ends[0])
	check(absf(c.sector_ends[1] - 3519.0) < 3.0, "fim de S2 %.1f" % c.sector_ends[1])


func t02_setores_3_e_5() -> void:
	var c5: MapCircuit = MapCircuit.synthetic(5)
	var c3: MapCircuit = MapCircuit.synthetic(3)
	check(c5.is_valid() and c5.sector_count() == 5, "sintético com 5 setores")
	check(c3.is_valid() and c3.sector_count() == 3, "sintético com 3 setores")
	check(absf(c5.length - c3.length) < 0.001, "mesma pista")
	# 3 setores = fusão de S1+S2 e S4+S5: todo limite do C3 é limite do C5
	for e in c3.sector_ends:
		check(c5.sector_ends.has(e), "limite %.1f do C3 existe no C5" % e)
	for bad in [4, 2, 6, 1]:
		var cb: MapCircuit = MapCircuit.synthetic(bad)
		check(not cb.is_valid() and cb.sector_count() == 0, "%d setores rejeitado" % bad)
	var dense := MapCircuit.catmull_rom(MapCircuit.SYNTH_POINTS, 10)
	var out_of_order: MapCircuit = MapCircuit.build("X", "x", "road", "", dense, [0.5, 0.3, 1.0], 0.9, 0.1, 1.0, 20.0)
	check(not out_of_order.is_valid(), "limites fora de ordem rejeitados")
	var not_closed: MapCircuit = MapCircuit.build("X", "x", "road", "", dense, [0.2, 0.5, 0.9], 0.9, 0.1, 1.0, 20.0)
	check(not not_closed.is_valid(), "último setor fora da linha rejeitado")
	for c in [c5, c3]:
		check(c.sector_of(0.0) == 0, "s=0 no S1")
		check(c.sector_of(c.length - 0.01) == c.sector_count() - 1, "fim da volta no último setor")
		for i in c.sector_count():
			check(c.sector_of(c.sector_start(i) + 0.01) == i, "início do S%d" % (i + 1))
		check(c.sector_of(c.length * 3.0 + 1.0) == 0, "volta 4 recomeça no S1")


func t03_pit_lane() -> void:
	for c: MapCircuit in [MapCircuit.empire_speedway_049(), MapCircuit.synthetic(5), MapCircuit.synthetic(3)]:
		check(c.pit_entry > c.pit_exit, "%s: box atravessa a linha" % c.id)
		check(c.pit_u(c.pit_entry + 1.0) >= 0.0 and c.pit_u(0.0) >= 0.0, "%s: janela inclui a linha" % c.id)
		check(c.pit_u(c.length * 0.5) < 0.0, "%s: meio da volta fora da janela" % c.id)
		var a := c.pit_points[0]
		var b := c.pit_points[c.pit_points.size() - 1]
		check(a.distance_to(c.point_at(c.pit_entry)) < 0.5, "%s: entrada encosta na pista" % c.id)
		check(b.distance_to(c.point_at(c.pit_exit)) < 1.5, "%s: saída encosta na pista" % c.id)
		var mid_u := c.pit_window() * 0.5
		var mid := c.map_point(c.pit_entry + mid_u, true)
		var on_track := c.point_at(c.pit_entry + mid_u)
		check(absf(mid.distance_to(on_track) - c.pit_offset) < 0.5, "%s: afastamento %.1f" % [c.id, mid.distance_to(on_track)])
		check(c.map_point(c.pit_entry + mid_u, false) == on_track, "%s: fora do box segue a pista" % c.id)
		# monotônico: a distância ao longo da pit lane cresce com u
		var last := -1.0
		var mono := true
		for k in range(0, int(c.pit_window()), 5):
			var u := c.pit_u(c.pit_entry + k)
			mono = mono and u > last
			last = u
		check(mono, "%s: projeção monotônica" % c.id)
	var oval: MapCircuit = MapCircuit.empire_speedway_049()
	var mid_o := oval.map_point(oval.pit_entry + oval.pit_window() * 0.5, true)
	check(Geometry2D.is_point_in_polygon(mid_o, oval.points), "049: pit lane por dentro do oval")


func t04_sim_deterministica() -> void:
	var c: MapCircuit = MapCircuit.synthetic(5)
	var a := MapSim.new(c, "bronze", 32, 77)
	var b := MapSim.new(c, "bronze", 32, 77)
	var d := MapSim.new(c, "bronze", 32, 78)
	for i in 600:
		a.step()
		b.step()
		d.step()
	check(a.state_hash() == b.state_hash(), "mesma semente, mesmo hash")
	check(a.state_hash() != d.state_hash(), "semente diferente, hash diferente")
	var snap := a.snapshot()
	(snap["s"] as PackedFloat64Array).fill(0.0)
	check(a.s[0] != 0.0, "snapshot é cópia")
	var h := a.state_hash()
	a.snapshot()
	a.order()
	check(a.state_hash() == h, "leitura não altera o estado")


## Mesmo passo final => mesmo estado, qualquer que seja o FPS, a velocidade, os
## quadros lentos ou a vista lendo o relógio.
func t05_independencia_quadro() -> void:
	var c: MapCircuit = MapCircuit.synthetic(5)
	var cases := [
		[1.0, [1.0 / 60.0]], [1.0, [1.0 / 30.0]], [1.0, [1.0 / 144.0]], [2.0, [1.0 / 60.0]],
		[4.0, [1.0 / 30.0]], [8.0, [1.0 / 60.0]], [8.0, [0.016, 0.05, 0.007, 0.2, 0.033]],
		[8.0, [1.0]],  # 1 quadro por segundo a 8x: descarta tempo, não muda resultado
	]
	for cs in cases:
		var sim := MapSim.new(c, "silver", 28, 9)
		var clock := MapClock.new()
		clock.reset(sim)
		clock.set_speed(cs[0])
		var view := MapView.new()
		view.size = Vector2(1280, 720)
		view.setup(c, clock, 28, "silver", 1)
		view.overlap_mode = M.MODE_SPREAD
		var dts: Array = cs[1]
		var k := 0
		while sim.tick < 400:
			var dt: float = dts[k % dts.size()]
			clock.advance(sim, dt)
			view.layout(dt)
			k += 1
		var ref := MapSim.new(c, "silver", 28, 9)
		for i in sim.tick:
			ref.step()
		check(sim.state_hash() == ref.state_hash(), "%dx dts=%s tick %d" % [int(cs[0]), str(dts), sim.tick])
		if cs[1] == [1.0]:
			check(clock.dropped_seconds > 0.0, "quadro lento descarta tempo (%.1f s)" % clock.dropped_seconds)
		view.free()


func t06_velocidades() -> void:
	var c: MapCircuit = MapCircuit.empire_speedway_049()
	for x in MapClock.SPEEDS:
		var sim := MapSim.new(c, "gold", 24, 1)
		var clock := MapClock.new()
		clock.reset(sim)
		clock.set_speed(x)
		for f in 60 * 60:  # 60 s reais a 60 quadros/s
			clock.advance(sim, 1.0 / 60.0)
		check(sim.tick == int(120 * x), "%dx: %d passos em 60 s (esperado %d)" % [int(x), sim.tick, int(120 * x)])
		check(clock.dropped_seconds == 0.0, "%dx: nada descartado a 60 quadros/s" % int(x))
	# aparelho lento: 8x a 10 e a 2 quadros/s ainda cabe no limite de 8 passos por
	# quadro (16 passos/s), sem descartar tempo
	for fps in [10, 2]:
		var simf := MapSim.new(c, "gold", 24, 1)
		var clf := MapClock.new()
		clf.reset(simf)
		clf.set_speed(8.0)
		for f in 60 * fps:
			clf.advance(simf, 1.0 / fps)
		check(simf.tick == 960 and clf.dropped_seconds == 0.0, "8x a %d quadros/s: %d passos, %.1f s descartados" % [fps,
			simf.tick, clf.dropped_seconds])
	var sim2 := MapSim.new(c, "gold", 24, 1)
	var cl2 := MapClock.new()
	cl2.reset(sim2)
	cl2.paused = true
	for f in 100:
		cl2.advance(sim2, 0.1)
	check(sim2.tick == 0, "pausa não avança")


func t07_paradas_e_setores() -> void:
	for c: MapCircuit in [MapCircuit.empire_speedway_049(), MapCircuit.synthetic(5), MapCircuit.synthetic(3)]:
		var sim := MapSim.new(c, "bronze", 32, 5)
		var entered := PackedInt32Array()
		entered.resize(32)
		var stopped := PackedInt32Array()
		stopped.resize(32)
		var last_s := sim.s.duplicate()
		var last_sec := PackedInt32Array()
		for i in 32:
			last_sec.append(c.sector_of(sim.s[i]))
		var mono := true
		var skip := false
		var pit_fast := false
		var was_pit := PackedByteArray()
		was_pit.resize(32)
		for t in 2400:
			sim.step()
			for i in 32:
				mono = mono and sim.s[i] >= last_s[i]
				var sec := c.sector_of(sim.s[i])
				if sim.s[i] >= 0.0 and last_s[i] >= 0.0:
					var adv := posmod(sec - last_sec[i], c.sector_count())
					skip = skip or adv > 1
				last_sec[i] = sec
				if sim.lane[i] == MapSim.LANE_PIT:
					if not was_pit[i]:
						entered[i] += 1
					if sim.v[i] > MapCircuit.PIT_SPEED + 1e-6:
						pit_fast = true
					if sim.v[i] == 0.0:
						stopped[i] += 1
				was_pit[i] = sim.lane[i]
				last_s[i] = sim.s[i]
		check(mono, "%s: distância nunca diminui (volta contada uma vez)" % c.id)
		check(not skip, "%s: nenhum setor pulado, inclusive pelo box" % c.id)
		check(not pit_fast, "%s: 80 km/h na pit lane" % c.id)
		var all_once := true
		var all_stop := true
		for i in 32:
			all_once = all_once and entered[i] == 1
			# v = 0 no passo de chegada e nos STOP_TICKS seguintes (6 s parado)
			all_stop = all_stop and stopped[i] == MapSim.STOP_TICKS + 1
		check(all_once, "%s: cada carro entra no box uma vez" % c.id)
		check(all_stop, "%s: cada carro fica %d passos parado" % [c.id, MapSim.STOP_TICKS])
		var sims := MapSim.new(c, "bronze", 32, 5)
		check(absf(sims.garage_at(0) - MapSim.GARAGE_FIRST) < 1e-9 and absf(sims.garage_at(31) - MapSim.GARAGE_LAST) < 1e-9,
			"%s: garagens da primeira à última equipe" % c.id)


func t08_contraste() -> void:
	# oráculo: valores publicados do WCAG
	check(absf(M.contrast(Color.WHITE, Color.BLACK) - 21.0) < 0.01, "branco x preto = 21:1")
	check(absf(M.contrast(Color("#777777"), Color.WHITE) - 4.48) < 0.01, "#777 x branco = 4,48:1")
	var worst := 99.0
	var worst_ring := 99.0
	for r in 16:
		for g in 16:
			for b in 16:
				var fill := Color(r / 15.0, g / 15.0, b / 15.0)
				worst = minf(worst, M.contrast(M.number_color(fill), fill))
				var vis := maxf(M.contrast(fill, M.BG), M.contrast(M.ring_color(fill), M.BG))
				worst_ring = minf(worst_ring, vis)
	check(worst >= 4.5, "número >= 4,5:1 em 4.096 cores (pior %.2f)" % worst)
	check(worst_ring >= 3.0, "marcador >= 3:1 contra o fundo (pior %.2f)" % worst_ring)
	for col in M.TEAM_COLORS + M.EXTREME_COLORS:
		check(M.contrast(M.number_color(col), col) >= 4.5, "número em %s" % col.to_html(false))
	check(M.contrast(M.ACCENT, M.BG) >= 3.0, "halo da equipe do jogador >= 3:1 (%.2f)" % M.contrast(M.ACCENT, M.BG))
	for i in MapView.SECTOR_COLORS.size():
		var sc := MapView.SECTOR_COLORS[i]
		check(M.contrast(sc, M.BG) >= 3.0, "S%d >= 3:1 contra o fundo" % (i + 1))
		check(M.contrast(sc, MapView.TRACK_COLOR) >= 2.0, "S%d destacado do asfalto" % (i + 1))
		for j in range(i + 1, MapView.SECTOR_COLORS.size()):
			check(_rgb_dist(sc, MapView.SECTOR_COLORS[j]) > 0.35, "S%d x S%d distintas" % [i + 1, j + 1])
		check(_rgb_dist(sc, MapView.PIT_COLOR) > 0.35, "S%d x box distintas" % (i + 1))


func _rgb_dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func t09_sobreposicao() -> void:
	# grupo compacto sintético: 32 marcadores em fila de 6 px (largada)
	var pos := PackedVector2Array()
	var rad := PackedFloat32Array()
	var rank := PackedInt32Array()
	var pin := PackedByteArray()
	for i in 32:
		pos.append(Vector2(300 + i * 6.0, 300 + (i % 2) * 4.0))
		rad.append(10.5 * (1.25 if i / 2 == 3 else 1.0))
		rank.append(i)
		pin.append(1 if i / 2 == 3 else 0)
	var none := M.overlap_pairs(pos, rad)
	var sp := M.spread(pos, rad, rank, pin, 10.5 * 2.6)
	var after := M.overlap_pairs(sp, rad)
	check(none > 40, "referência sobreposta (%d pares)" % none)
	check(after * 4 < none, "afastar reduz para menos de 1/4 (%d -> %d)" % [none, after])
	var max_off := 0.0
	for i in 32:
		max_off = maxf(max_off, sp[i].distance_to(pos[i]))
	check(max_off <= 10.5 * 2.6 + 0.01, "deslocamento limitado (%.1f px)" % max_off)
	check(M.spread(pos, rad, rank, pin, 27.3) == sp, "afastar é determinístico")
	var g := M.group(pos, rad, rank, pin)
	var vis: PackedByteArray = g["visible"]
	check(vis[0] == 1, "líder sempre visível no grupo")
	check(vis[6] == 1 and vis[7] == 1, "equipe do jogador nunca escondida")
	var hidden := 0
	for i in 32:
		hidden += 1 - vis[i]
	var badge_sum := 0
	for b: Dictionary in g["badges"]:
		badge_sum += int(b["count"])
	check(badge_sum == hidden and hidden > 0, "selo conta os ocultos (%d)" % hidden)
	# pares candidatos = força bruta
	var brute := 0
	for i in 32:
		for j in range(i + 1, 32):
			if pos[i].distance_to(pos[j]) < 40.0:
				brute += 1
	check(M.candidate_pairs(pos, 40.0).size() / 2 == brute, "varredura por x = força bruta")
	# corrida real no mapa ajustado, 24/28/32 carros: média de pares sobrepostos
	for cat: String in M.GRID:
		var n: int = M.GRID[cat]
		var c: MapCircuit = MapCircuit.synthetic(5)
		var sim := MapSim.new(c, cat, n, 11)
		var clock := MapClock.new()
		clock.reset(sim)
		var view := MapView.new()
		view.size = Vector2(1280, 720)
		view.setup(c, clock, n, cat, 0)
		var sums := [0, 0, 0]
		var samples := 0
		for t in 1200:
			sim.step()
			if t % 20 != 0:
				continue
			clock.reset(sim)
			samples += 1
			for mode in 3:
				view.overlap_mode = mode
				view.layout(1.0)
				view.layout(1.0)
				sums[mode] += view.visible_overlaps()
		print("[map2d]   %s %d carros: sobreposições médias nenhum %.2f / afastar %.2f / agrupar %.2f" % [cat, n,
			float(sums[0]) / samples, float(sums[1]) / samples, float(sums[2]) / samples])
		check(sums[1] * 3 <= sums[0], "%s: afastar reduz ao menos 3x" % cat)
		check(sums[2] * 3 <= sums[0], "%s: agrupar reduz ao menos 3x" % cat)
		view.free()


func t10_zoom_e_deslocamento() -> void:
	var c: MapCircuit = MapCircuit.synthetic(5)
	var sim := MapSim.new(c, "gold", 24, 1)
	var clock := MapClock.new()
	clock.reset(sim)
	var view := MapView.new()
	view.size = Vector2(1280, 720)
	view.setup(c, clock, 24, "gold", 0)
	var w := Vector2(120, -300)
	check(view.screen_to_world(view.world_to_screen(w)).distance_to(w) < 1e-3, "ida e volta tela/mundo")
	var anchor := Vector2(900, 400)
	var before := view.screen_to_world(anchor)
	view.set_zoom(3.0, anchor)
	check(view.screen_to_world(anchor).distance_to(before) < 1e-2, "zoom mantém o ponto sob o cursor")
	view.set_zoom(100.0)
	check(view.zoom == MapView.ZOOM_MAX, "zoom máximo limitado")
	view.set_zoom(0.01)
	check(view.zoom == MapView.ZOOM_MIN, "zoom mínimo limitado")
	view.set_zoom(4.0)
	view.pan_pixels(Vector2(1e6, 1e6))
	check(c.bounds().grow(0.01).has_point(view.center), "deslocamento limitado ao circuito")
	view.fit()
	check(view.zoom == 1.0 and view.center == c.bounds().get_center(), "ajustar volta ao mapa inteiro")
	var r1 := view.marker_radius()
	view.set_zoom(4.0)
	check(view.marker_radius() > r1 and view.marker_radius() < r1 * 2.0, "marcador cresce pouco com o zoom")
	# acompanhar a equipe aproxima uma vez; depois o jogador pode afastar
	view.fit()
	view.follow_team()
	view.layout(0.016)
	check(view.zoom == MapView.FOLLOW_ZOOM and view.follow_player, "seguir aproxima para %.1fx" % MapView.FOLLOW_ZOOM)
	view.set_zoom(1.5)
	view.layout(0.016)
	check(view.zoom == 1.5, "zoom livre enquanto segue")
	# marcador preso ao carro ao mudar a câmera (a suavização é só do afastamento)
	view.follow_player = false
	view.fit()
	view.overlap_mode = M.MODE_SPREAD
	view.layout(1.0)
	var off0 := view.shown_positions()[5] - view.true_positions()[5]
	view.set_zoom(3.0)
	view.layout(0.001)
	var off1 := view.shown_positions()[5] - view.true_positions()[5]
	# a posição real salta com o zoom; o marcador vai junto (o deslocamento só
	# converge devagar para o novo afastamento, sem ficar no lugar antigo da tela)
	check(off1.distance_to(off0) < 2.0, "zoom leva o marcador junto com o carro (%.2f px)" % off1.distance_to(off0))
	# toque: o arrasto conta uma vez, mesmo com o mouse emulado pelo Godot
	view.fit()
	view.set_zoom(4.0)
	var c0 := view.center
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	view._gui_input(touch)
	var em_press := InputEventMouseButton.new()
	em_press.device = InputEvent.DEVICE_ID_EMULATION
	em_press.button_index = MOUSE_BUTTON_LEFT
	em_press.pressed = true
	view._gui_input(em_press)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.relative = Vector2(40, 0)
	view._gui_input(drag)
	var em_move := InputEventMouseMotion.new()
	em_move.device = InputEvent.DEVICE_ID_EMULATION
	em_move.relative = Vector2(40, 0)
	view._gui_input(em_move)
	var moved_px := (c0 - view.center).x * view.base_scale() * view.zoom
	check(absf(moved_px - 40.0) < 0.01, "arrasto por toque contado uma vez (%.1f px)" % moved_px)
	var touch2 := InputEventScreenTouch.new()
	touch2.index = 1
	touch2.pressed = true
	view._gui_input(touch2)
	var c1 := view.center
	view._gui_input(drag)
	check(view.center == c1, "com dois dedos o arrasto não desloca (pinça)")
	view.marker_scale = MapView.ANDROID_SCALE
	view.fit()
	check(view.number_font_size() >= 18, "número Android >= 18 px lógicos (%d)" % view.number_font_size())
	view.free()


func t11_numeros_e_equipes() -> void:
	for n: int in [24, 28, 32]:
		var nums := M.car_numbers(n)
		var seen := {}
		var ok: bool = nums.size() == n
		for x in nums:
			ok = ok and x >= 1 and x <= 99 and not seen.has(x)
			seen[x] = true
		check(ok, "%d números únicos de 1 a 99" % n)
		check(M.team_of(n - 1) == n / 2 - 1, "%d carros = %d equipes de 2" % [n, n / 2])
	check(M.car_numbers(32) == M.car_numbers(32), "números estáveis")


## O mapa não depende dos arquivos 3D nem é referenciado pela produção.
func t12_isolamento() -> void:
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".gd") or f == "test_map2d.gd":
			continue
		var src := FileAccess.get_file_as_string(DIR + f)
		for dep in ["race_view", "race_scenery", "race_stage", "race_assets", "race_car.gdshader", "vis002", ".glb"]:
			check(not src.contains(dep), "%s não usa %s" % [f, dep])
		check(not src.contains("res://src") and not src.contains("res://scenes"), "%s não toca a produção" % f)
	for path in ["res://project.godot", "res://export_presets.cfg"]:
		if FileAccess.file_exists(path):
			check(not FileAccess.get_file_as_string(path).contains("vis_race_rendering"), "%s não cita o laboratório" % path)
