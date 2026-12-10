extends Node
## VIS-LAB-003 (2D) — protótipo do mapa bidimensional. Modos (argumentos após "--"):
##   (nenhum)          vitrine interativa: Empire Bronze, 32 carros, circuito sintético de 5 setores
##   --capture=DIR     capturas PNG dos cenários do relatório
##   --bench=ARQ.csv   medições de custo por quadro (24/28/32 carros, 1x/2x/4x/8x, modos)
##   --video           roteiro fixo para gravar com --write-movie e --fixed-fps 30
##   --circuit=049|syn5|syn3  --cars=24|28|32  --category=bronze|silver|gold  (vitrine)

const MapCircuit := preload("res://tests/experiments/vis_race_rendering/map2d/map_circuit.gd")
const MapSim := preload("res://tests/experiments/vis_race_rendering/map2d/map_sim.gd")
const MapClock := preload("res://tests/experiments/vis_race_rendering/map2d/map_clock.gd")
const MapView := preload("res://tests/experiments/vis_race_rendering/map2d/map_view.gd")
const M := preload("res://tests/experiments/vis_race_rendering/map2d/map_markers.gd")

const SEED := 3003
const PLAYER_TEAM := 3

var sim: MapSim
var clock: MapClock
var view: MapView
var _script_mode := ""
var _frame := 0
var _video_steps: Array = []


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.has("capture"):
		await _capture(String(args["capture"]))
		get_tree().quit(0)
	elif args.has("bench"):
		await _bench(String(args["bench"]))
		get_tree().quit(0)
	elif args.has("video"):
		_start_video()
	else:
		var circ := _circuit(String(args.get("circuit", "syn5")))
		_start(circ, String(args.get("category", "bronze")), int(args.get("cars", "32")), self)


static func _circuit(key: String) -> MapCircuit:
	match key:
		"049":
			return MapCircuit.empire_speedway_049()
		"syn3":
			return MapCircuit.synthetic(3)
		_:
			return MapCircuit.synthetic(5)


func _start(circ: MapCircuit, category: String, cars: int, parent: Node, warm_ticks := 0) -> void:
	if view != null:
		view.queue_free()
	sim = MapSim.new(circ, category, cars, SEED)
	for i in warm_ticks:
		sim.step()
	clock = MapClock.new()
	clock.reset(sim)
	view = MapView.new()
	view.measure_overlaps = true
	parent.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _script_mode == "capture" or _script_mode == "bench":
		view.set_process(false)  # o roteiro chama layout() explicitamente
	view.setup(circ, clock, cars, category, PLAYER_TEAM)


func _process(delta: float) -> void:
	if sim == null or _script_mode == "capture" or _script_mode == "bench":
		return
	clock.advance(sim, delta)
	if _script_mode == "video":
		_video_tick()


# ------------------------------------------------------------------ capturas

func _new_vp(w: int, h: int) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	add_child(vp)
	return vp


## Monta um cenário parado no passo `ticks` e devolve a imagem.
func _shot(vp: SubViewport, circ: MapCircuit, category: String, cars: int, ticks: int, opts := {}) -> Image:
	_start(circ, category, cars, vp, ticks)
	view.overlap_mode = int(opts.get("mode", M.MODE_SPREAD))
	view.marker_scale = float(opts.get("scale", 1.0))
	if opts.has("zoom"):
		if opts.get("focus_pit", false):
			var acc := Vector2.ZERO
			var k := 0
			for i in sim.count:
				if sim.lane[i] == MapSim.LANE_PIT:
					acc += circ.map_point(sim.s[i], true)
					k += 1
			view.center = acc / maxf(1.0, k)
		view.set_zoom(float(opts["zoom"]))
	if opts.get("follow", false):
		view.follow_team()
	clock.set_speed(float(opts.get("speed", 1.0)))
	clock.paused = true
	view.layout(0.0)
	view.layout(1.0)  # a suavização converge no segundo cálculo
	view.request_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


func _first_tick(circ: MapCircuit, category: String, cars: int, pred: Callable, limit := 4000) -> int:
	var s := MapSim.new(circ, category, cars, SEED)
	for t in limit:
		if pred.call(s):
			return s.tick
		s.step()
	return limit


func _capture(dir: String) -> void:
	_script_mode = "capture"
	DirAccess.make_dir_recursive_absolute(dir)
	var log := FileAccess.open(dir + "/capturas.log", FileAccess.WRITE)
	var vp := _new_vp(1280, 720)
	var oval := MapCircuit.empire_speedway_049()
	var syn5 := MapCircuit.synthetic(5)
	var syn3 := MapCircuit.synthetic(3)
	var shots: Array = [
		["01_049_gold24", oval, "gold", 24, 700, {}],
		["02_syn5_silver28", syn5, "silver", 28, 700, {}],
		["03_syn5_bronze32", syn5, "bronze", 32, 700, {}],
		["04_syn3_bronze32", syn3, "bronze", 32, 700, {}],
		["05a_largada_sem_tratamento", syn5, "bronze", 32, 24, {"mode": M.MODE_NONE}],
		["05b_largada_afastar", syn5, "bronze", 32, 24, {"mode": M.MODE_SPREAD}],
		["05c_largada_agrupar", syn5, "bronze", 32, 24, {"mode": M.MODE_GROUP}],
		["06_zoom_equipe_jogador", syn5, "bronze", 32, 700, {"zoom": 4.0, "follow": true}],
	]
	# pit lane em uso: primeiro passo com 3+ carros no box
	var pit_tick := _first_tick(syn5, "bronze", 32, func(s: MapSim) -> bool:
		var c := 0
		for i in s.count:
			c += 1 if s.stop_left[i] > 0 else 0
		return c >= 3)
	shots.append(["07_pit_lane_syn5", syn5, "bronze", 32, pit_tick,
		{"zoom": 3.0, "focus_pit": true}])
	var pit_tick_o := _first_tick(oval, "gold", 24, func(s: MapSim) -> bool:
		var c := 0
		for i in s.count:
			c += s.lane[i]
		return c >= 2)
	shots.append(["08_pit_lane_049", oval, "gold", 24, pit_tick_o,
		{"zoom": 3.0, "focus_pit": true}])
	for sh in shots:
		var img: Image = await _shot(vp, sh[1], sh[2], sh[3], sh[4], sh[5])
		img.save_png(dir + "/" + sh[0] + ".png")
		log.store_line("%s tick=%d sobreposicoes=%d layout_us=%d" % [sh[0], sh[4], view.last_overlaps, view.last_layout_us])
	# Android: base lógica 1280x720 expandida para 20:9 (2400x1080 -> 1600x720), marcadores 1,5x
	vp.size = Vector2i(1600, 720)
	for z in [1.0, 2.0]:
		var name := "09_android_bronze32_zoom%d" % int(z)
		var o := {"scale": MapView.ANDROID_SCALE}
		if z > 1.0:
			o["zoom"] = z
			o["follow"] = true
		var img: Image = await _shot(vp, syn5, "bronze", 32, 700, o)
		img.save_png(dir + "/" + name + ".png")
		log.store_line("%s sobreposicoes=%d" % [name, view.last_overlaps])
	view.queue_free()
	view = null
	vp.size = Vector2i(1280, 720)
	(await _contrast_sheet(vp)).save_png(dir + "/10_contraste.png")
	log.close()


## Prancha de contraste: cores de teste e extremas, com número e razões WCAG.
func _contrast_sheet(vp: SubViewport) -> Image:
	var c := Control.new()
	c.size = Vector2(vp.size)
	vp.add_child(c)
	var font := ThemeDB.fallback_font
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 0.9
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), M.BG)
		c.draw_string(font, Vector2(24, 36), "Contraste dos marcadores (WCAG 2.x): número x preenchimento; anel x fundo #111827",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, M.TEXT)
		var colors: Array[Color] = []
		colors.append_array(M.TEAM_COLORS)
		colors.append_array(M.EXTREME_COLORS)
		for k in colors.size():
			var col := k % 7
			var row := k / 7
			var p := Vector2(90 + col * 170, 110 + row * 150)
			var fill := colors[k]
			var ring := M.ring_color(fill)
			for sc in 2:
				var r := 11.0 if sc == 0 else 16.5
				var q := p + Vector2(sc * 52, 0)
				c.draw_circle(q, r + 1.5, ring)
				c.draw_circle(q, r, fill)
				var fs := maxi(11, int(roundf(r * 1.15)))
				var t := str(10 + k * 3)
				var sz := bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				c.draw_string(bold, q + Vector2(-sz.x * 0.5, (bold.get_ascent(fs) - bold.get_descent(fs)) * 0.5), t,
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, M.number_color(fill))
			var txt := "#%s  n %.1f:1" % [fill.to_html(false), M.contrast(M.number_color(fill), fill)]
			c.draw_string(font, p + Vector2(-40, 40), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, M.TEXT)
			var bgc := maxf(M.contrast(fill, M.BG), M.contrast(ring, M.BG))
			c.draw_string(font, p + Vector2(-40, 56), "fundo %.1f:1" % bgc, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, M.TEXT)
		var y := 110 + 4 * 150 - 20
		for i in MapView.SECTOR_COLORS.size():
			var q := Vector2(60 + i * 200, y)
			c.draw_line(q, q + Vector2(60, 0), MapView.TRACK_COLOR, 14)
			c.draw_line(q, q + Vector2(60, 0), MapView.SECTOR_COLORS[i], 4)
			c.draw_string(font, q + Vector2(68, 6), "S%d %.1f:1" % [i + 1, M.contrast(MapView.SECTOR_COLORS[i], M.BG)],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, M.TEXT)
		var q2 := Vector2(60 + 5 * 200, y)
		c.draw_line(q2, q2 + Vector2(60, 0), MapView.PIT_COLOR, 4)
		c.draw_string(font, q2 + Vector2(68, 6), "BOX", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, M.TEXT))
	c.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	c.queue_free()
	return img


# ------------------------------------------------------------------ benchmark

func _bench(path: String) -> void:
	_script_mode = "bench"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line("circuito,categoria,carros,velocidade,modo,lote_texto,camera,redesenhos_pista,quadros,passos,sim_us_quadro,layout_us_p50,layout_us_p95,draw_us_p50,draw_us_p95,quadro_ms_p50_llvmpipe,draw_calls_max,mem_static_mib,objetos,descartado_s,sobreposicoes_media")
	var mib := 1024.0 * 1024.0
	var cases: Array = []
	var circs := {"049": MapCircuit.empire_speedway_049(), "syn5": MapCircuit.synthetic(5)}
	for key: String in circs:
		for cat: String in M.GRID:
			for sp in MapClock.SPEEDS:
				cases.append([key, cat, M.GRID[cat], sp, M.MODE_SPREAD])
	for mode in [M.MODE_NONE, M.MODE_GROUP]:
		cases.append(["syn5", "bronze", 32, 8.0, mode])
	cases.append(["syn5", "bronze", 32, 8.0, M.MODE_SPREAD, false])  # sem lote de texto
	cases.append(["syn5", "bronze", 32, 8.0, M.MODE_SPREAD, true, true])  # câmera seguindo: pista a cada quadro
	cases.push_front(cases[0])  # aquecimento: o primeiro caso é descartado
	var mem0 := Performance.get_monitor(Performance.MEMORY_STATIC)
	var first := true
	for cs in cases:
		var circ: MapCircuit = circs[cs[0]]
		_start(circ, cs[1], cs[2], self, 60)
		view.overlap_mode = cs[4]
		view.batch_text = cs[5] if cs.size() > 5 else true
		if cs.size() > 6 and cs[6]:
			view.follow_team()
		clock.set_speed(cs[3])
		await get_tree().process_frame
		var lay := []
		var drw := []
		var prc := []
		var sim_us := 0
		var steps := 0
		var ov := 0
		var frames := 240
		var dc := 0
		var t_frame := Time.get_ticks_usec()
		var tr0 := view.track_redraws
		var tr_start := view.track_redraws
		for fr in frames:
			var t0 := Time.get_ticks_usec()
			steps += clock.advance(sim, 1.0 / 60.0)
			sim_us += Time.get_ticks_usec() - t0
			view.layout(1.0 / 60.0)
			view.request_redraw()
			await RenderingServer.frame_post_draw
			lay.append(view.last_layout_us)
			drw.append(view.last_draw_us + (view.last_track_draw_us if view.track_redraws != tr0 else 0))
			tr0 = view.track_redraws
			var now := Time.get_ticks_usec()
			prc.append((now - t_frame) / 1000.0)  # parede entre quadros (inclui raster por software)
			t_frame = now
			ov += view.last_overlaps
			dc = maxi(dc, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		lay.sort()
		drw.sort()
		prc.sort()
		if first:
			first = false
			continue
		f.store_line("%s,%s,%d,%dx,%s,%s,%s,%d,%d,%d,%.1f,%d,%d,%d,%d,%.3f,%d,%.2f,%d,%.1f,%.2f" % [cs[0], cs[1], cs[2], int(cs[3]),
			["nenhum", "afastar", "agrupar"][cs[4]], "sim" if view.batch_text else "nao",
			"segue" if view.follow_player else "fixa", view.track_redraws - tr_start, frames, steps, float(sim_us) / frames, lay[frames / 2],
			lay[int(frames * 0.95)], drw[frames / 2], drw[int(frames * 0.95)], prc[frames / 2], dc,
			Performance.get_monitor(Performance.MEMORY_STATIC) / mib, int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			clock.dropped_seconds, float(ov) / frames])
	f.store_line("# memoria estatica antes dos casos: %.2f MiB" % (mem0 / mib))
	f.close()


# ------------------------------------------------------------------ vídeo

## Roteiro do vídeo (30 quadros/s com --fixed-fps 30): [quadro, ação].
func _start_video() -> void:
	_script_mode = "video"
	_start(MapCircuit.synthetic(5), "bronze", 32, self, 0)
	_video_steps = [
		[0, "speed", 1.0], [180, "speed", 2.0], [360, "speed", 4.0], [540, "speed", 8.0],
		[720, "follow", 0.0], [900, "mode", M.MODE_GROUP], [1020, "mode", M.MODE_SPREAD], [1020, "fit", 0.0],
		[1080, "oval", 0.0], [1380, "end", 0.0],
	]


func _video_tick() -> void:
	_frame += 1
	for st in _video_steps:
		if st[0] != _frame:
			continue
		match String(st[1]):
			"speed":
				clock.set_speed(st[2])
			"follow":
				view.follow_team()
			"mode":
				view.overlap_mode = int(st[2])
			"fit":
				view.fit()
			"oval":
				_start(MapCircuit.empire_speedway_049(), "gold", 24, self, 300)
				clock.set_speed(8.0)
			"end":
				get_tree().quit(0)
