extends Node
## VIS-LAB-003 — visualização EXPERIMENTAL de monopostos em pista.
## Modos (argumentos depois de "--"):
##   --capture=<dir>   pranchas de imagens
##   --check=<dir>     verificações na GPU (gpu_check.json)
##   --bench=<dir>     medições (bench.csv); --only=<texto> filtra cenários
##   --tour            passeio de câmeras para gravar vídeo (usar com --write-movie)
##   (nenhum)          vitrine interativa: 1–5 câmeras, 6 vista 2D, E estratégia,
##                     P preset, C categoria, +/- velocidade, espaço pausa
## Nada aqui é usado pelo jogo; ver docs/labs/VIS-LAB-003-RELATORIO.md.

const Assets := preload("res://tests/experiments/vis_race_rendering/race_assets.gd")
const RaceTrack := preload("res://tests/experiments/vis_race_rendering/race_track.gd")
const RaceSim := preload("res://tests/experiments/vis_race_rendering/race_sim.gd")
const RaceClock := preload("res://tests/experiments/vis_race_rendering/race_clock.gd")
const RaceView := preload("res://tests/experiments/vis_race_rendering/race_view.gd")
const RaceStage := preload("res://tests/experiments/vis_race_rendering/race_stage.gd")
const RaceScenery := preload("res://tests/experiments/vis_race_rendering/race_scenery.gd")
const Race2D := preload("res://tests/experiments/vis_race_rendering/race_2d_view.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")

const SEED := 20261209
const CAPTURE_TICK := 96  # 48 s de corrida: pelotão ainda próximo, já espalhado
const TILE := Vector2i(960, 540)

var track := RaceTrack.new()
var _scenery_mesh: ArrayMesh
var _textures := {}
var _capture
var _scene := {}  # cena interativa ou do passeio


func _ready() -> void:
	_capture = ErrorCapture.install()
	_scenery_mesh = RaceScenery.new().build(track)
	var args := _args()
	print("VIS-LAB-003 | Godot %s | %s | %s" % [Engine.get_version_info().string,
		RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	var code := 0
	if args.has("capture"):
		code = await _run_capture(args["capture"])
	elif args.has("check"):
		code = await _run_check(args["check"])
	elif args.has("bench"):
		code = await _run_bench(args["bench"], args.get("only", ""))
	elif args.has("tour"):
		_start_tour()
		return
	else:
		_start_showcase()
		return
	_finish(code)


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out


func _finish(code: int) -> void:
	var errs: Array = _capture.global_errors()
	for e in errs:
		printerr("ERRO DO MOTOR: ", e)
	print("erros do motor: ", errs.size())
	_capture.uninstall()
	_textures.clear()
	get_tree().quit(code if errs.is_empty() else 1)


# ---------------------------------------------------------------------------
# Montagem de uma cena
# ---------------------------------------------------------------------------

func textures_for(mask: int, symbol: int, teams := 16) -> Dictionary:
	var key := "%d_%d_%d" % [mask, symbol, teams]
	if not _textures.has(key):
		_textures[key] = Assets.shared_textures(teams, mask, symbol)
	return _textures[key]


## Viewport de render fora da tela (tamanho exato, sem depender da janela).
func make_viewport(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp


## {vp, world, lighting, preset, view, sim, clock, cam, category, count}
func build_scene(vp: SubViewport, category: String, count: int, strategy: String, preset_name: String,
		overrides := {}, show_cars := true) -> Dictionary:
	var world := Node3D.new()
	vp.add_child(world)
	var lighting := RaceStage.make_lighting(world)
	var preset := RaceStage.preset(preset_name, overrides)
	RaceStage.apply_preset(preset, vp, lighting)
	var scenery := MeshInstance3D.new()
	scenery.mesh = _scenery_mesh
	world.add_child(scenery)
	var view := RaceView.new()
	world.add_child(view)
	if count > 0 and show_cars:
		view.setup(track, category, count, strategy, textures_for(preset["mask"], preset["symbol"]), preset["blob"])
		view.lod_px = preset["lod_px"]
		view.set_shadow_casting(preset["shadow"] > 0)
	var sim := RaceSim.new(track, category if category != "" else "bronze", count, SEED)
	var clock := RaceClock.new()
	clock.reset(sim)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	return {"vp": vp, "world": world, "lighting": lighting, "preset": preset, "view": view, "sim": sim,
		"clock": clock, "cam": cam, "category": category, "count": count, "cam_mode": "tv_alta"}


func free_scene(sc: Dictionary) -> void:
	if sc.has("vp") and is_instance_valid(sc["vp"]):
		(sc["vp"] as Node).queue_free()


## Avança a simulação direto (sem renderizar) até o passo `tick`.
func fast_forward(sc: Dictionary, tick: int) -> void:
	var sim: RaceSim = sc["sim"]
	var clock: RaceClock = sc["clock"]
	while sim.tick < tick:
		sim.step()
	clock.reset(sim)


## Carro em foco: o líder (maior distância no snapshot atual).
func leader(sc: Dictionary) -> int:
	var s: PackedFloat64Array = (sc["clock"] as RaceClock).curr["s"]
	var best := 0
	for i in s.size():
		if s[i] > s[best]:
			best = i
	return best


## Um quadro de apresentação: relógio, carros e câmera.
func frame_update(sc: Dictionary, real_dt: float) -> int:
	var clock: RaceClock = sc["clock"]
	var steps := clock.advance(sc["sim"], real_dt)
	var view: RaceView = sc["view"]
	var cam: Camera3D = sc["cam"]
	var vp: SubViewport = sc["vp"]
	place(sc)
	if view.count > 0:
		view.update_cars(clock, cam, vp.size.y)
	return steps


func place(sc: Dictionary) -> void:
	var view: RaceView = sc["view"]
	var vp: SubViewport = sc["vp"]
	var focus := Vector3.ZERO
	var dir := Vector3.BACK
	if view.count > 0:
		var li := sc.get("focus", leader(sc)) as int
		var xf := view.car_transform(sc["clock"], li)
		focus = xf.origin
		dir = xf.basis.z
	else:
		var fr := track.frame_at(0.0)
		focus = Vector3(fr["pos"].x, 0, fr["pos"].y)
		dir = Vector3(fr["dir"].x, 0, fr["dir"].y)
	RaceStage.place_camera(sc["cam"], sc["cam_mode"], track, focus, dir, float(vp.size.x) / vp.size.y)


func render(sc: Dictionary, frames := 3) -> Image:
	for i in frames:
		frame_update(sc, 0.0)
		await RenderingServer.frame_post_draw
	return (sc["vp"] as SubViewport).get_texture().get_image()


## Vista 2D (linha de base do GDD) num viewport próprio.
func make_2d(size: Vector2i, sc: Dictionary) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var v2 := Race2D.new()
	v2.size = Vector2(size)
	vp.add_child(v2)
	v2.setup(track, sc["clock"], sc["count"])
	v2.leader = leader(sc)
	return vp


func label(img: Image, text: String) -> Image:
	# rótulo desenhado por um viewport 2D (fonte padrão), sobreposto no topo
	var vp := SubViewport.new()
	vp.size = Vector2i(img.get_width(), 30)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.75)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	var l := Label.new()
	l.text = text
	l.position = Vector2(8, 3)
	l.add_theme_font_size_override("font_size", 17)
	vp.add_child(l)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var band := vp.get_texture().get_image()
	band.convert(img.get_format())
	img.blit_rect(band, Rect2i(Vector2i.ZERO, band.get_size()), Vector2i.ZERO)
	vp.queue_free()
	return img


static func sheet(tiles: Array[Image], cols: int) -> Image:
	var w := tiles[0].get_width()
	var h := tiles[0].get_height()
	var rows := ceili(float(tiles.size()) / cols)
	var out := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.07, 0.09, 0.15))
	for i in tiles.size():
		var t := tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		out.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i((i % cols) * w, (i / cols) * h))
	return out


# ---------------------------------------------------------------------------
# Capturas
# ---------------------------------------------------------------------------

const CAM_LABEL := {"visao_geral": "visão geral (ortogonal)", "superior_setor": "superior do setor (ortogonal)",
	"tv_alta": "TV alta (perspectiva)", "isometrica": "isométrica (ortogonal)", "perseguicao": "perseguição"}


func _run_capture(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	var grids := [["bronze", 32], ["silver", 28], ["gold", 24]]
	for gi in grids.size():
		var cat: String = grids[gi][0]
		var n: int = grids[gi][1]
		var img := await _cap_cameras(cat, n)
		img.save_png(dir + "/%02d_cameras_%s%d.png" % [gi + 1, cat, n])
		print("captura: cameras ", cat)
	(await _cap_grid()).save_png(dir + "/04_largada.png")
	(await _cap_presets()).save_png(dir + "/05_presets_android.png")
	(await _cap_shadows()).save_png(dir + "/06_sombras.png")
	(await _cap_lod()).save_png(dir + "/07_lod.png")
	(await _cap_strategies()).save_png(dir + "/08_estrategias.png")
	(await _cap_legibility()).save_png(dir + "/09_legibilidade.png")
	print("capturas: ", dir)
	return 0


func _cap_cameras(cat: String, n: int) -> Image:
	var vp := make_viewport(TILE)
	var sc := build_scene(vp, cat, n, "multimesh_lod", "android_alto")
	fast_forward(sc, CAPTURE_TICK)
	var tiles: Array[Image] = []
	for mode in RaceStage.CAMERAS:
		sc["cam_mode"] = mode
		var img := await render(sc)
		tiles.append(await label(img, "Empire %s | %d carros | %s | android_alto | EXPERIMENTAL" % [
			cat.capitalize(), n, CAM_LABEL[mode]]))
	var v2 := make_2d(TILE, sc)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	tiles.append(await label(v2.get_texture().get_image(), "Empire %s | %d carros | vista 2D superior (linha de base do GDD)" % [
		cat.capitalize(), n]))
	v2.queue_free()
	free_scene(sc)
	return sheet(tiles, 3)


func _cap_grid() -> Image:
	var tiles: Array[Image] = []
	var vp := make_viewport(TILE)
	var sc := build_scene(vp, "bronze", 32, "multimesh_lod", "android_alto")
	sc["focus"] = 15
	for mode in ["superior_setor", "tv_alta", "isometrica", "perseguicao"]:
		sc["cam_mode"] = mode
		tiles.append(await label(await render(sc), "Largada | Empire Bronze | 32 carros, 16 equipes de teste | %s" % CAM_LABEL[mode]))
	free_scene(sc)
	return sheet(tiles, 2)


func _cap_presets() -> Image:
	var tiles: Array[Image] = []
	var crops: Array[Image] = []
	for p in RaceStage.PRESET_ORDER:
		var vp := make_viewport(TILE)
		var sc := build_scene(vp, "bronze", 32, "multimesh_lod", p)
		fast_forward(sc, CAPTURE_TICK)
		var img := await render(sc)
		var pr: Dictionary = sc["preset"]
		var info := "%s | escala 3D %.2f, MSAA %dx, sombra %s, máscaras %d px" % [p, pr["scale"], pr["msaa"],
			("%d/%d" % [pr["shadow"], pr["splits"]]) if pr["shadow"] > 0 else ("falsa" if pr["blob"] else "não"), pr["mask"]]
		var crop := img.get_region(Rect2i(TILE.x / 2 - 160, TILE.y / 2 - 90, 320, 180))
		crop.resize(TILE.x, TILE.y, Image.INTERPOLATE_NEAREST)
		tiles.append(await label(img, info))
		crops.append(await label(crop, p + " | recorte central ampliado 3x (vizinho mais próximo)"))
		free_scene(sc)
	tiles.append_array(crops)
	return sheet(tiles, 4)


func _cap_shadows() -> Image:
	var variants := [["sem sombra", {"shadow": 0, "blob": false}], ["sombra falsa (MultiMesh)", {"shadow": 0, "blob": true}],
		["1024 ortogonal", {"shadow": 1024, "splits": 1, "shadow_dist": 140.0, "blob": false}],
		["2048 PSSM 2", {"shadow": 2048, "splits": 2, "shadow_dist": 260.0, "blob": false}],
		["4096 PSSM 4", {"shadow": 4096, "splits": 4, "shadow_dist": 400.0, "blob": false}]]
	var tiles: Array[Image] = []
	for v in variants:
		var vp := make_viewport(TILE)
		var sc := build_scene(vp, "bronze", 32, "multimesh_lod", "android_alto", v[1])
		fast_forward(sc, CAPTURE_TICK)
		sc["cam_mode"] = "isometrica"
		tiles.append(await label(await render(sc), "Sombras: %s | isométrica | Bronze 32" % v[0]))
		free_scene(sc)
	var vp2 := make_viewport(TILE)
	var sc2 := build_scene(vp2, "bronze", 32, "multimesh_lod", "android_alto", {"shadow": 2048, "splits": 2, "shadow_dist": 260.0})
	fast_forward(sc2, CAPTURE_TICK)
	sc2["cam_mode"] = "perseguicao"
	tiles.append(await label(await render(sc2), "Sombras: 2048 PSSM 2 | perseguição"))
	free_scene(sc2)
	return sheet(tiles, 3)


func _cap_lod() -> Image:
	var tiles: Array[Image] = []
	for mode in ["tv_alta", "isometrica", "visao_geral"]:
		var vp := make_viewport(TILE)
		var sc := build_scene(vp, "bronze", 32, "multimesh_lod", "android_medio")
		fast_forward(sc, CAPTURE_TICK)
		(sc["view"] as RaceView).set_debug(2)
		sc["cam_mode"] = mode
		var img := await render(sc)
		var view: RaceView = sc["view"]
		tiles.append(await label(img, "LOD1 em vermelho | %s | lod_px 40 | LOD0 %d tri, LOD1 %d tri | perto: %d de 32" % [
			CAM_LABEL[mode], view.tris["lod0"], view.tris["lod1"], view.near_count]))
		free_scene(sc)
	for cat in Assets.CATEGORIES:
		for lod in [0, 1]:
			var vp := make_viewport(TILE)
			var sc := build_scene(vp, cat, Assets.GRID[cat], "multimesh_lod", "android_alto",
				{"lod_px": 0.0 if lod == 0 else 100000.0})
			fast_forward(sc, CAPTURE_TICK)
			sc["cam_mode"] = "perseguicao"
			var view: RaceView = sc["view"]
			tiles.append(await label(await render(sc), "%s | LOD%d forçado (%d tri) | perseguição" % [cat.capitalize(), lod,
				view.tris["lod%d" % lod]]))
			free_scene(sc)
	return sheet(tiles, 3)


func _cap_strategies() -> Image:
	var tiles: Array[Image] = []
	for st in RaceView.STRATEGIES:
		var vp := make_viewport(TILE)
		var sc := build_scene(vp, "bronze", 32, st, "android_alto", {"lod_px": 24.0})
		fast_forward(sc, CAPTURE_TICK)
		var img := await render(sc)
		tiles.append(await label(img, "Estratégia: %s | Bronze 32 | TV alta | montagem %.0f ms" % [st, (sc["view"] as RaceView).setup_ms]))
		free_scene(sc)
	return sheet(tiles, 3)


func _cap_legibility() -> Image:
	# câmera superior com tamanho escolhido para o carro ocupar 12, 24, 48 e 96 px
	var tiles: Array[Image] = []
	var vp := make_viewport(Vector2i(640, 360))
	var sc := build_scene(vp, "bronze", 32, "multimesh", "android_alto", {"shadow": 0})
	fast_forward(sc, CAPTURE_TICK)
	sc["cam_mode"] = "superior_setor"
	var view: RaceView = sc["view"]
	for px in [12, 24, 48, 96]:
		var size_m: float = view.car_length / px * 360.0
		frame_update(sc, 0.0)
		var cam: Camera3D = sc["cam"]
		for i in 3:
			place(sc)
			cam.size = size_m
			view.update_cars(sc["clock"], cam, 360.0)
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_NEAREST)
		tiles.append(await label(img, "Superior | carro com %d px de comprimento (tela 360 p, ampliada 1,5x)" % px))
	free_scene(sc)
	return sheet(tiles, 2)


# ---------------------------------------------------------------------------
# Verificações na GPU
# ---------------------------------------------------------------------------

var _checks: Array = []


func _check(name: String, passed: bool, detail: Dictionary) -> void:
	detail["check"] = name
	detail["pass"] = passed
	_checks.append(detail)
	print("%s %s: %s" % ["PASS" if passed else "FAIL", name, JSON.stringify(detail)])


func _run_check(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	_check("renderizador", RenderingServer.get_current_rendering_method() == "gl_compatibility",
		{"method": RenderingServer.get_current_rendering_method()})
	await _check_routing()
	await _check_equivalence()
	await _check_lod()
	await _check_independence()
	var failures := 0
	for c in _checks:
		failures += int(not c["pass"])
	var f := FileAccess.open(dir + "/gpu_check.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"adapter": RenderingServer.get_video_adapter_name(), "checks": _checks}, "  "))
	print("verificações: %d, falhas: %d" % [_checks.size(), failures])
	return 0 if failures == 0 else 1


## Cada carro recebe os SEUS dados: com debug 1, a pintura vira a cor 1 da equipe,
## sem luz. Na largada, vista de cima, conta-se no retângulo de cada carro quantos
## pixels têm a cor esperada e quantos têm a cor de outra equipe.
func _check_routing() -> void:
	for st in ["individual", "compartilhado", "compartilhado_lod", "multimesh", "multimesh_lod"]:
		var size := Vector2i(1920, 1080)
		var vp := make_viewport(size)
		var sc := build_scene(vp, "bronze", 32, st, "referencia", {"shadow": 0, "msaa": 0, "lod_px": 30.0})
		var view: RaceView = sc["view"]
		view.set_debug(1)
		sc["cam_mode"] = "superior_setor"
		var cam: Camera3D = sc["cam"]
		var img: Image
		for i in 3:
			frame_update(sc, 0.0)
			cam.size = 150.0
			cam.look_at_from_position(Vector3(-62, 600, 0), Vector3(-62, 0, 0), Vector3.FORWARD)
			view.update_cars(sc["clock"], cam, size.y)
			await RenderingServer.frame_post_draw
		img = vp.get_texture().get_image()
		var ok := 0
		var worst := 1.0
		for i in 32:
			var r := _car_rect(cam, view, sc["clock"], i)
			var expect := Assets.team_palette(int(view.data[i].w))[0]
			var stats := _count_colors(img, r, expect, i, view)
			var frac: float = stats["own"] / maxf(stats["own"] + stats["other"], 1.0)
			worst = minf(worst, frac)
			ok += int(stats["own"] >= 20 and frac >= 0.9)
		_check("roteamento_por_carro_" + st, ok == 32, {"carros_ok": ok, "pior_fracao_propria": worst,
			"lod_proximos": view.near_count if st == "multimesh_lod" else -1})
		free_scene(sc)


func _car_rect(cam: Camera3D, view: RaceView, clock: RaceClock, i: int) -> Rect2i:
	var xf := view.car_transform(clock, i)
	var r := Rect2(cam.unproject_position(xf.origin), Vector2.ZERO)
	var aabb := AABB(Vector3(-0.9, 0, -view.car_length / 2.0), Vector3(1.8, 1.0, view.car_length))
	for k in 8:
		r = r.expand(cam.unproject_position(xf * aabb.get_endpoint(k)))
	return Rect2i(Vector2i(r.position.floor()), Vector2i(r.size.ceil()))


func _count_colors(img: Image, r: Rect2i, expect: Color, i: int, view: RaceView) -> Dictionary:
	var own := 0
	var other := 0
	var palettes: Array[Color] = []
	for t in Assets.team_count(32):
		palettes.append(Assets.team_palette(t)[0])
	var my_team := int(view.data[i].w)
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := img.get_pixel(x, y)
			if _close(c, expect):
				own += 1
			else:
				for t in palettes.size():
					if t != my_team and _close(c, palettes[t]):
						other += 1
						break
	return {"own": own, "other": other}


static func _close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.03 and absf(a.g - b.g) < 0.03 and absf(a.b - b.b) < 0.03


## Mesma imagem, estratégias diferentes (sem sombra, LOD desligado): diferença por pixel.
func _check_equivalence() -> void:
	var ref: Image
	for st in ["multimesh", "compartilhado", "individual"]:
		var vp := make_viewport(TILE)
		var sc := build_scene(vp, "bronze", 32, st, "referencia", {"shadow": 0})
		fast_forward(sc, CAPTURE_TICK)
		var img := await render(sc)
		if ref == null:
			ref = img
		else:
			var d := _diff(ref, img)
			_check("equivalencia_multimesh_x_" + st, d["mean"] < 0.5 and d["frac_over_8"] < 0.01, d)
		free_scene(sc)


static func _diff(a: Image, b: Image) -> Dictionary:
	var total := 0.0
	var mx := 0.0
	var over := 0
	var n := a.get_width() * a.get_height()
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) * 255.0
			total += d
			mx = maxf(mx, d)
			over += int(d > 8.0)
	return {"mean": total / n, "max": mx, "frac_over_8": float(over) / n}


## LOD: primitivas na visão geral (todos os carros pequenos) com e sem LOD.
func _check_lod() -> void:
	var prims := {}
	for st in ["multimesh", "multimesh_lod", "compartilhado", "compartilhado_lod"]:
		var vp := make_viewport(TILE)
		var sc := build_scene(vp, "bronze", 32, st, "android_medio", {"shadow": 0})
		fast_forward(sc, CAPTURE_TICK)
		sc["cam_mode"] = "visao_geral"
		await render(sc, 4)
		prims[st] = vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		prims[st + "_tri_lod1"] = (sc["view"] as RaceView).tris["lod1"]
		prims[st + "_tri_lod0"] = (sc["view"] as RaceView).tris["lod0"]
		free_scene(sc)
	var manual_drop: float = 1.0 - float(prims["multimesh_lod"]) / prims["multimesh"]
	var auto_drop: float = 1.0 - float(prims["compartilhado_lod"]) / prims["compartilhado"]
	prims["queda_manual"] = manual_drop
	prims["queda_automatica"] = auto_drop
	_check("lod_manual_multimesh_reduz_primitivas", manual_drop > 0.3, prims)
	# informativo: a seleção automática de LOD do Godot no Compatibility
	_check("lod_automatico_medido", true, {"queda_automatica": auto_drop,
		"funciona": auto_drop > 0.3})


## Independência: o estado da simulação no passo final é igual ao de uma
## simulação sem renderização, qualquer que seja FPS, velocidade, estratégia ou
## atraso artificial dos quadros. A apresentação parada não altera o estado.
func _check_independence() -> void:
	var runs := [
		{"fps": 60, "scale": 1.0, "strategy": "multimesh", "delay_ms": 0, "frames": 90},
		{"fps": 15, "scale": 4.0, "strategy": "multimesh_lod", "delay_ms": 0, "frames": 45},
		{"fps": 0, "scale": 8.0, "strategy": "individual", "delay_ms": 0, "frames": 40},
		{"fps": 0, "scale": 8.0, "strategy": "compartilhado", "delay_ms": 150, "frames": 25},
	]
	for r in runs:
		Engine.max_fps = r["fps"]
		var vp := make_viewport(Vector2i(640, 360))
		var sc := build_scene(vp, "bronze", 32, r["strategy"], "android_medio")
		var clock: RaceClock = sc["clock"]
		clock.time_scale = r["scale"]
		var sim: RaceSim = sc["sim"]
		var last := Time.get_ticks_usec()
		var real := 0.0
		for f in r["frames"]:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			var dt := (now - last) / 1e6
			last = now
			real += dt
			if r["delay_ms"] > 0:
				OS.delay_msec(r["delay_ms"])
			frame_update(sc, dt)
		var ref := RaceSim.new(track, "bronze", 32, SEED)
		for k in sim.tick:
			ref.step()
		var detail := {"fps_max": r["fps"], "escala": r["scale"], "estrategia": r["strategy"], "atraso_ms": r["delay_ms"],
			"passos": sim.tick, "tempo_real_s": real, "descartado_s": clock.dropped_seconds,
			"hash": sim.state_hash().substr(0, 16)}
		_check("independencia_fps", sim.tick > 0 and sim.state_hash() == ref.state_hash(), detail)
		# apresentação parada: atualizar e renderizar não muda o estado
		clock.paused = true
		var before := sim.state_hash()
		for f in 5:
			frame_update(sc, 0.5)
			await RenderingServer.frame_post_draw
		if r == runs[0]:
			_check("apresentacao_nao_escreve_no_estado", sim.state_hash() == before, {"passos": sim.tick})
		free_scene(sc)
	Engine.max_fps = 0


# ---------------------------------------------------------------------------
# Medições
# ---------------------------------------------------------------------------

const BENCH_WARMUP := 15
const BENCH_FRAMES := 90


func _bench_scenarios() -> Array:
	var out := []
	out.append({"name": "vazio", "cat": "", "n": 0, "st": "multimesh", "cam": "tv_alta", "preset": "android_medio"})
	for g in [["gold", 24], ["silver", 28], ["bronze", 32]]:
		for st in RaceView.STRATEGIES:
			out.append({"name": "%s%d_%s" % [g[0], g[1], st], "cat": g[0], "n": g[1], "st": st, "cam": "tv_alta",
				"preset": "android_medio"})
	for cam in RaceStage.CAMERAS:
		if cam != "tv_alta":
			out.append({"name": "bronze32_camera_" + cam, "cat": "bronze", "n": 32, "st": "multimesh_lod", "cam": cam,
				"preset": "android_medio"})
	out.append({"name": "bronze32_vista_2d", "cat": "bronze", "n": 32, "st": "2d", "cam": "", "preset": "android_medio"})
	for p in RaceStage.PRESET_ORDER:
		if p != "android_medio":
			out.append({"name": "bronze32_preset_" + p, "cat": "bronze", "n": 32, "st": "multimesh_lod", "cam": "tv_alta",
				"preset": p})
	for res in [Vector2i(960, 540), Vector2i(1920, 1080), Vector2i(2400, 1080)]:
		out.append({"name": "bronze32_resolucao_%dx%d" % [res.x, res.y], "cat": "bronze", "n": 32, "st": "multimesh_lod",
			"cam": "tv_alta", "preset": "android_medio", "res": res})
	return out


func _rinfo(what: int) -> float:
	return float(RenderingServer.get_rendering_info(what))


func _run_bench(dir: String, only: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rows: Array[String] = ["cenario,categoria,carros,estrategia,camera,preset,resolucao,quadro_ms_media,quadro_ms_p95," +
		"render_cpu_ms,atualizacao_ms,passos,montagem_ms,draw_calls,draw_calls_sombra,primitivas,primitivas_sombra,objetos," +
		"video_mib,textura_mib,buffer_mib,mem_estatica_mib"]
	print(rows[0])
	for sim_n in [24, 28, 32]:
		print("custo_simulacao_us_por_passo,%d,%.1f" % [sim_n, _sim_cost(sim_n)])
	for sc_def in _bench_scenarios():
		if only != "" and not String(sc_def["name"]).contains(only):
			continue
		rows.append(await _bench_one(sc_def))
		print(rows[-1])
	var f := FileAccess.open(dir + "/bench.csv", FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	return 0


func _sim_cost(n: int) -> float:
	var sim := RaceSim.new(track, "bronze", n, SEED)
	var t0 := Time.get_ticks_usec()
	for k in 600:
		sim.step()
	return (Time.get_ticks_usec() - t0) / 600.0


func _bench_one(d: Dictionary) -> String:
	_textures.clear()  # cada cenário mede as texturas que carrega
	await RenderingServer.frame_post_draw
	var res: Vector2i = d.get("res", Vector2i(1280, 720))
	var vp := make_viewport(res)
	var t0 := Time.get_ticks_usec()
	var sc := build_scene(vp, d["cat"], d["n"], d["st"] if d["st"] != "2d" else "multimesh", d["preset"], {},
		d["st"] != "2d")
	var v2: SubViewport = null
	if d["st"] == "2d":
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v2 = make_2d(res, sc)
	else:
		sc["cam_mode"] = d["cam"]
	var setup_ms := (Time.get_ticks_usec() - t0) / 1000.0
	fast_forward(sc, CAPTURE_TICK)
	var measure_vp: SubViewport = v2 if v2 != null else vp
	RenderingServer.viewport_set_measure_render_time(measure_vp.get_viewport_rid(), true)
	var last := Time.get_ticks_usec()
	var times: Array[float] = []
	var render_cpu := 0.0
	var update_ms := 0.0
	var steps := 0
	var sim: RaceSim = sc["sim"]
	for i in BENCH_WARMUP + BENCH_FRAMES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1e6
		last = now
		var tu := Time.get_ticks_usec()
		if v2 != null:
			steps += (sc["clock"] as RaceClock).advance(sim, dt)
		else:
			steps += frame_update(sc, dt)
		var upd := (Time.get_ticks_usec() - tu) / 1000.0
		if i >= BENCH_WARMUP:
			times.append(dt * 1000.0)
			update_ms += upd
			render_cpu += RenderingServer.viewport_get_measured_render_time_cpu(measure_vp.get_viewport_rid())
	var mean := 0.0
	for t in times:
		mean += t
	mean /= times.size()
	var sorted := times.duplicate()
	sorted.sort()
	var mib := 1024.0 * 1024.0
	var V := Viewport.RENDER_INFO_TYPE_VISIBLE
	var S := Viewport.RENDER_INFO_TYPE_SHADOW
	var row := "%s,%s,%d,%s,%s,%s,%dx%d,%.2f,%.2f,%.2f,%.3f,%d,%.1f,%d,%d,%d,%d,%d,%.2f,%.2f,%.2f,%.1f" % [
		d["name"], d["cat"], d["n"], d["st"], d["cam"], d["preset"], res.x, res.y, mean,
		sorted[int(0.95 * (sorted.size() - 1))], render_cpu / BENCH_FRAMES, update_ms / BENCH_FRAMES, steps, setup_ms,
		measure_vp.get_render_info(V, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		measure_vp.get_render_info(S, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		measure_vp.get_render_info(V, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		measure_vp.get_render_info(S, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		measure_vp.get_render_info(V, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
		_rinfo(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / mib,
		_rinfo(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / mib,
		_rinfo(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / mib,
		Performance.get_monitor(Performance.MEMORY_STATIC) / mib]
	if v2 != null:
		v2.queue_free()
	free_scene(sc)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return row


# ---------------------------------------------------------------------------
# Passeio de câmeras (vídeo) e vitrine interativa
# ---------------------------------------------------------------------------

const TOUR := [["visao_geral", 4.0], ["tv_alta", 5.0], ["isometrica", 5.0], ["perseguicao", 5.0],
	["superior_setor", 5.0], ["2d", 4.0]]

var _tour_t := 0.0
var _hud: Label
var _view_rect: TextureRect
var _vp2d: SubViewport


func _start_tour() -> void:
	_start_display("bronze", 32, "multimesh_lod", "android_alto")
	(_scene["clock"] as RaceClock).time_scale = 2.0
	fast_forward(_scene, 40)


func _start_showcase() -> void:
	_start_display("bronze", 32, "multimesh_lod", "android_alto")
	fast_forward(_scene, 20)


func _start_display(cat: String, n: int, st: String, preset: String) -> void:
	var size := get_viewport().get_visible_rect().size
	var vp := make_viewport(Vector2i(size))
	_scene = build_scene(vp, cat, n, st, preset)
	_scene["strategy"] = st
	_scene["preset_name"] = preset
	_view_rect = TextureRect.new()
	_view_rect.texture = vp.get_texture()
	_view_rect.size = size
	add_child(_view_rect)
	_vp2d = make_2d(Vector2i(size), _scene)
	_vp2d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_hud = Label.new()
	_hud.position = Vector2(12, 8)
	_hud.add_theme_font_size_override("font_size", 18)
	_hud.add_theme_constant_override("outline_size", 6)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_hud)


func _process(delta: float) -> void:
	if _scene.is_empty():
		return
	var mode: String = _scene["cam_mode"]
	if _args().has("tour"):
		_tour_t += delta
		var acc := 0.0
		mode = ""
		for seg in TOUR:
			acc += seg[1]
			if _tour_t < acc:
				mode = seg[0]
				break
		if mode == "":
			_finish(0)
			_scene = {}
			return
	_show_mode(mode)
	frame_update(_scene, delta)
	var clock: RaceClock = _scene["clock"]
	var sim: RaceSim = _scene["sim"]
	var view: RaceView = _scene["view"]
	_hud.text = "VIS-LAB-003 | EXPERIMENTAL | Empire %s | %d carros | %s | %s | %s | passo %d (%.1f s) | %.0fx | %d FPS" % [
		String(_scene["category"]).capitalize(), view.count, mode, _scene["strategy"], _scene["preset_name"],
		sim.tick, sim.tick * RaceSim.DT, clock.time_scale, Engine.get_frames_per_second()]


func _show_mode(mode: String) -> void:
	var is2d := mode == "2d"
	(_scene["vp"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED if is2d else SubViewport.UPDATE_ALWAYS
	_vp2d.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is2d else SubViewport.UPDATE_DISABLED
	_view_rect.texture = _vp2d.get_texture() if is2d else (_scene["vp"] as SubViewport).get_texture()
	if not is2d:
		_scene["cam_mode"] = mode
	_scene["shown"] = mode


func _unhandled_input(event: InputEvent) -> void:
	if _scene.is_empty() or not (event is InputEventKey) or not event.pressed:
		return
	var clock: RaceClock = _scene["clock"]
	var key: int = (event as InputEventKey).keycode
	if key >= KEY_1 and key <= KEY_5:
		_scene["cam_mode"] = RaceStage.CAMERAS[key - KEY_1]
	elif key == KEY_6:
		_scene["cam_mode"] = "2d"
	elif key == KEY_SPACE:
		clock.paused = not clock.paused
	elif key == KEY_EQUAL or key == KEY_KP_ADD:
		clock.time_scale = minf(clock.time_scale * 2.0, 8.0)
	elif key == KEY_MINUS or key == KEY_KP_SUBTRACT:
		clock.time_scale = maxf(clock.time_scale / 2.0, 1.0)
	elif key in [KEY_E, KEY_P, KEY_C]:
		_cycle(key)


func _cycle(key: int) -> void:
	var cat: String = _scene["category"]
	var st: String = _scene["strategy"]
	var preset: String = _scene["preset_name"]
	if key == KEY_E:
		st = RaceView.STRATEGIES[(RaceView.STRATEGIES.find(st) + 1) % RaceView.STRATEGIES.size()]
	elif key == KEY_P:
		preset = RaceStage.PRESET_ORDER[(RaceStage.PRESET_ORDER.find(preset) + 1) % RaceStage.PRESET_ORDER.size()]
	else:
		cat = Assets.CATEGORIES[(Assets.CATEGORIES.find(cat) + 1) % Assets.CATEGORIES.size()]
	var tick: int = (_scene["sim"] as RaceSim).tick
	var mode: String = _scene["cam_mode"]
	free_scene(_scene)
	_vp2d.queue_free()
	_view_rect.queue_free()
	_hud.queue_free()
	_start_display(cat, Assets.GRID[cat], st, preset)
	_scene["cam_mode"] = mode
	fast_forward(_scene, tick)
