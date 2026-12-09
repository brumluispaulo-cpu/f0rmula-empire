extends Node3D
## VIS-LAB-002 — protótipo visual dos monopostos (EXPERIMENTAL, fora do jogo).
##
## Uso (precisa de janela; em servidor, Xvfb):
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##     res://tests/experiments/vis_car_models/proto.tscn -- --capture=<dir>
##   ... -- --check=<dir>     verificações na GPU (orientação, variantes, acabamentos)
##   ... -- --bench=<dir>     medições de quadro, memória e carregamento
## Sem argumentos: vitrine giratória com os três carros.

const Lab := preload("res://tests/experiments/vis_car_models/car_lab.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")

const TILE := Vector2i(800, 450)

var _capture_errors = null
var _showcase: Array[Node3D] = []
var _masks := {}
var _decals := {}


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_capture_errors = ErrorCapture.install()
	print("VIS-LAB-002 | Godot %s | %s | %s" % [Engine.get_version_info().string,
		RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	for l in Lab.LIVERIES:
		_masks[l] = Lab.load_texture(Lab.PROD004_DIR + l + "_mask_rgb_1024.png")
	_masks["zones"] = Lab.load_texture(Lab.PROD004_DIR + "livery_atlas_zones_1024.png")
	_decals = Lab.default_decals()
	var code := 0
	if args.has("capture"):
		code = await _run_capture(args["capture"])
	elif args.has("check"):
		code = await _run_check(args["check"])
	elif args.has("bench"):
		code = await _run_bench(args["bench"], args.get("scenarios", ""))
	else:
		_build_showcase()
		return
	var outside: Array = _capture_errors.global_errors()
	for e in outside:
		printerr("ERRO DO MOTOR: ", e)
	print("erros do motor: %d" % outside.size())
	_masks.clear()
	_decals.clear()
	_capture_errors.uninstall()
	get_tree().quit(code if outside.is_empty() else 1)


# ---------------------------------------------------------------------------
# Palco: SubViewport com céu, luz, chão e câmera
# ---------------------------------------------------------------------------

func _make_stage(size: Vector2i, ground := true, black_bg := false) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#3a4a63")
	sm.sky_horizon_color = Color("#9aa4b2")
	sm.ground_bottom_color = Color("#1a1d22")
	sm.ground_horizon_color = Color("#5a6068")
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if black_bg:  # renderizações de medição: fundo e luz ambiente pretos
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color.BLACK
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color.BLACK
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	vp.add_child(sun)
	if ground:
		var floor_mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(60, 60)
		floor_mi.mesh = pm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color("#2a2d33")
		fm.roughness = 0.9
		floor_mi.material_override = fm
		vp.add_child(floor_mi)
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.fov = 32
	vp.add_child(cam)
	return vp


func _label(vp: SubViewport, text: String) -> void:
	var lb := Label.new()
	lb.text = text
	lb.position = Vector2(10, 6)
	lb.add_theme_font_size_override("font_size", 17)
	lb.add_theme_color_override("font_color", Color.WHITE)
	lb.add_theme_color_override("font_outline_color", Color.BLACK)
	lb.add_theme_constant_override("outline_size", 5)
	vp.add_child(lb)


## Ângulos de câmera: posição relativa ao comprimento do carro; ortho = tamanho.
## Referencial Godot do GLB: bico em +Z, esquerda do piloto em +X, Y para cima.
const ANGLES := {
	"frente_3_4": {"pos": Vector3(-0.62, 0.30, 0.78), "ortho": 0.0},
	"traseira_3_4": {"pos": Vector3(0.62, 0.34, -0.78), "ortho": 0.0},
	"lateral_esquerda": {"pos": Vector3(1, 0, 0), "ortho": 1.0},
	"lateral_direita": {"pos": Vector3(-1, 0, 0), "ortho": 1.0},
	"superior": {"pos": Vector3(0, 1, 0), "ortho": 1.0},
	"frontal": {"pos": Vector3(0, 0.08, 1), "ortho": 0.45},
	"superior_bico_abaixo": {"pos": Vector3(0, 1, 0), "ortho": 1.0},
}
## Ângulos das folhas de captura (o último de ANGLES só serve à verificação).
const SHEET_ANGLES: Array[String] = ["frente_3_4", "traseira_3_4", "lateral_esquerda", "lateral_direita",
	"superior", "frontal"]


func _aim(vp: SubViewport, angle: String, length: float, ortho_size := 0.0) -> void:
	var cam: Camera3D = vp.get_node("Cam")
	var a: Dictionary = ANGLES[angle]
	var target := Vector3(0, 0.32 * length / 5.6, 0)
	var dist := length * 1.55
	var up := Vector3.UP
	if angle == "superior":
		up = Vector3(1, 0, 0)  # bico para a direita da tela, esquerda do carro em cima
		target = Vector3.ZERO
	elif angle == "superior_bico_abaixo":
		up = Vector3(0, 0, -1)  # traseira para cima: leitura de quem está à frente do carro
		target = Vector3.ZERO
	if float(a["ortho"]) > 0.0:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = ortho_size if ortho_size > 0.0 else length * float(a["ortho"]) * 0.62
		dist = 20.0
	else:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.position = target + (a["pos"] as Vector3).normalized() * dist
	cam.look_at(target, up)


func _grab(vp: SubViewport, frames := 3) -> Image:
	for i in frames:
		await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


func _sheet(tiles: Array, cols: int) -> Image:
	var rows := ceili(float(tiles.size()) / cols)
	var w: int = tiles[0].get_width()
	var h: int = tiles[0].get_height()
	var out := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color("#0e1726"))
	for i in tiles.size():
		var t: Image = tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		out.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i((i % cols) * w, (i / cols) * h))
	return out


func _car(category: String, variant := "modular", livery := "livery_01_classic", palette := "",
		finish := "brilhante", decals := true) -> Dictionary:
	var pal := palette if palette != "" else String(Lab.CATEGORY_PALETTE[category])
	return Lab.build_painted(category, variant, _masks[livery], Lab.palette_colors(pal), finish,
		_decals if decals else {})


func _length(car: Dictionary) -> float:
	var aabb := _aabb(car["root"])
	return aabb.size.z


func _aabb(root: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi in Lab.mesh_instances(root):
		var b := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	return box


func _render(car: Dictionary, angle: String, text: String, size := TILE, ortho_size := 0.0,
		ground := true, black_bg := false) -> Image:
	var vp := _make_stage(size, ground, black_bg)
	vp.add_child(car["root"])
	_aim(vp, angle, _length(car), ortho_size)
	_label(vp, text)
	var img: Image = await _grab(vp)
	vp.queue_free()
	return img


# ---------------------------------------------------------------------------
# Capturas
# ---------------------------------------------------------------------------

func _run_capture(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	var log := []
	# 01..03: seis ângulos por categoria
	for i in Lab.CATEGORIES.size():
		var cat := Lab.CATEGORIES[i]
		var tiles := []
		for angle in SHEET_ANGLES:
			var car := _car(cat)
			tiles.append(await _render(car, angle, "%s | %s | PROD-004 01 classic | brilhante | EXPERIMENTAL" % [
				_label_of(cat), angle]))
		var f := "%s/0%d_angulos_%s.png" % [dir, i + 1, cat]
		_sheet(tiles, 3).save_png(f)
		log.append(f)
	# 04: comparação de escala (mesma câmera ortográfica para os três)
	var tiles := []
	for angle in ["lateral_esquerda", "superior", "frontal"]:
		for cat in Lab.CATEGORIES:
			var size := 3.6 if angle == "lateral_esquerda" else (3.6 if angle == "superior" else 1.55)
			tiles.append(await _render(_car(cat), angle, "%s | %s | escala comum" % [_label_of(cat), angle],
				TILE, size))
	_sheet(tiles, 3).save_png(dir + "/04_comparativo_escala.png")
	# 05: máscaras PROD-004 nas três categorias
	tiles = []
	var pals := ["teste_vermelho", "teste_azul", "teste_verde", "teste_ouro"]
	for cat in Lab.CATEGORIES:
		for j in Lab.LIVERIES.size():
			tiles.append(await _render(_car(cat, "modular", Lab.LIVERIES[j], pals[j]), "frente_3_4",
				"%s | %s | %s" % [_label_of(cat), Lab.LIVERIES[j].trim_prefix("livery_"), pals[j]]))
	_sheet(tiles, 4).save_png(dir + "/05_pinturas_prod004.png")
	# 06: acabamentos
	tiles = []
	for cat in Lab.CATEGORIES:
		for fin in Lab.FINISH_ORDER:
			tiles.append(await _render(_car(cat, "modular", "livery_05_diagonal", "teste_azul", fin),
				"frente_3_4", "%s | acabamento %s" % [_label_of(cat), fin]))
	_sheet(tiles, 3).save_png(dir + "/06_acabamentos.png")
	# 07: decalques (lateral esquerda, superior, lateral direita)
	tiles = []
	for cat in Lab.CATEGORIES:
		for angle in ["lateral_esquerda", "superior", "lateral_direita"]:
			tiles.append(await _render(_car(cat, "modular", "livery_01_classic", "teste_vermelho"), angle,
				"%s | %s | número, símbolo PROD-003, patrocinador genérico" % [_label_of(cat), angle]))
	_sheet(tiles, 3).save_png(dir + "/07_decalques.png")
	# 08: grade de verificação UV e 09: zonas PROD-004 sobre a malha
	tiles = []
	var zones_tiles := []
	for cat in Lab.CATEGORIES:
		for angle in ["frente_3_4", "superior"]:
			var car := _car(cat, "modular", "livery_01_classic", "", "fosco", false)
			(car["livery"] as ShaderMaterial).set_shader_parameter("debug_mode", 1)
			tiles.append(await _render(car, angle, "%s | grade UV (vermelho = lateral esq., verde = topo, azul = lateral dir.)" % _label_of(cat)))
			var blk: Array[Color] = [Color.BLACK, Color.BLACK, Color.BLACK]
			var car2 := Lab.build_painted(cat, "modular", _masks["zones"], blk, "fosco", {})
			var zm := car2["livery"] as ShaderMaterial
			zm.set_shader_parameter("use_mask", true)
			# zonas: canais da imagem de zonas pintados diretamente
			zm.set_shader_parameter("color_1", Color("#ff3030"))
			zm.set_shader_parameter("color_2", Color("#30ff30"))
			zm.set_shader_parameter("color_3", Color("#3060ff"))
			zones_tiles.append(await _render(car2, angle if angle != "frente_3_4" else "lateral_esquerda",
				"%s | zonas PROD-004 (vermelho número, verde símbolo, azul patrocinador)" % _label_of(cat)))
	_sheet(tiles, 2).save_png(dir + "/08_grade_uv.png")
	_sheet(zones_tiles, 2).save_png(dir + "/09_zonas_prod004.png")
	# 10: modular x unificado lado a lado
	tiles = []
	for cat in Lab.CATEGORIES:
		for variant in Lab.VARIANTS:
			tiles.append(await _render(_car(cat, variant), "traseira_3_4", "%s | GLB %s" % [_label_of(cat), variant]))
	_sheet(tiles, 2).save_png(dir + "/10_variantes_glb.png")
	print("capturas: ", dir)
	return 0


func _label_of(cat: String) -> String:
	return {"bronze": "Empire Bronze", "silver": "Empire Silver", "gold": "Empire Gold"}[cat]


# ---------------------------------------------------------------------------
# Verificações na GPU
# ---------------------------------------------------------------------------

func _run_check(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	var fails := 0
	var lines: Array[String] = []
	var report := {"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(), "checks": []}
	fails += await _check_orientation(report, lines)
	fails += await _check_variants(report, lines)
	fails += await _check_finishes(report, lines)
	fails += await _check_visible_zones(report, lines)
	var ok: bool = report["renderer"] == "gl_compatibility"
	lines.append("%s renderizador = %s" % ["PASS" if ok else "FAIL", report["renderer"]])
	fails += int(not ok)
	for l in lines:
		print(l)
	print("verificações: %d, falhas: %d" % [lines.size(), fails])
	var f := FileAccess.open(dir + "/gpu_check.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(report, " "))
	return 0 if fails == 0 else 1


## Centroides dos pixels vermelhos, verdes e azuis do decalque de orientação.
func _centroids(img: Image) -> Dictionary:
	var acc := {"r": Vector3.ZERO, "g": Vector3.ZERO, "b": Vector3.ZERO}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var key := ""
			if c.r > 0.55 and c.g < 0.3 and c.b < 0.3:
				key = "r"
			elif c.g > 0.55 and c.r < 0.3 and c.b < 0.3:
				key = "g"
			elif c.b > 0.55 and c.r < 0.3 and c.g < 0.35:
				key = "b"
			if key != "":
				acc[key] += Vector3(x, y, 1)
	var out := {}
	for k in acc:
		var v: Vector3 = acc[k]
		out[k] = Vector2(v.x / v.z, v.y / v.z) if v.z > 0 else Vector2(-1, -1)
		out[k + "_n"] = int(v.z)
	return out


## O decalque de orientação (vermelho à esquerda, verde à direita, azul em cima)
## tem de aparecer legível: vermelho à esquerda do verde e azul acima, para quem
## olha a lateral esquerda, a direita ou o topo (com o bico para cima na tela).
func _check_orientation(report: Dictionary, lines: Array[String]) -> int:
	var fails := 0
	var orient := Lab.load_texture(Lab.DECAL_DIR + "decal_orientation_test.png")
	var gray: Array[Color] = [Color("#808080"), Color("#808080"), Color("#808080")]
	var cases := [["left.number", "lateral_esquerda", Lab.MODE_RIGHT, true],
		["top.number", "superior_bico_abaixo", Lab.MODE_RIGHT, true],
		["right.number", "lateral_direita", Lab.MODE_RIGHT, true],
		["right.number", "lateral_direita", Lab.MODE_RIGHT_UNCORRECTED, false]]
	for cat in Lab.CATEGORIES:
		for cs in cases:
			var car := Lab.build_painted(cat, "modular", _masks["livery_01_classic"], gray, "fosco", {})
			Lab.set_decals(car["livery"], car["frame"], {"number": orient}, [cs[0]], cs[2])
			(car["livery"] as ShaderMaterial).set_shader_parameter("debug_mode", 4)  # sem luz: cor exata
			var img: Image = await _render(car, cs[1], "", Vector2i(960, 540), _length(car) * 1.15, false, true)
			var c := _centroids(img)
			var readable: bool = c["r_n"] > 20 and c["g_n"] > 20 and c["b_n"] > 10 \
				and c["r"].x < c["g"].x and c["b"].y < (c["r"].y + c["g"].y) / 2.0
			var pass_: bool = readable == cs[3]
			fails += int(not pass_)
			var tag := "%s %s %s" % [cat, cs[0], "sem correção (controle negativo)" if cs[2] == Lab.MODE_RIGHT_UNCORRECTED else ""]
			lines.append("%s orientação %s: legível=%s (esperado %s) r=%s g=%s b=%s px=%d/%d/%d" % [
				"PASS" if pass_ else "FAIL", tag, readable, cs[3], c["r"], c["g"], c["b"], c["r_n"], c["g_n"], c["b_n"]])
			report["checks"].append({"check": "orientation", "category": cat, "zone": cs[0],
				"uncorrected": cs[2] == Lab.MODE_RIGHT_UNCORRECTED, "readable": readable,
				"expected": cs[3], "pass": pass_, "pixels": [c["r_n"], c["g_n"], c["b_n"]]})
	return fails


## GLB modular e unificado têm de produzir a mesma imagem.
func _check_variants(report: Dictionary, lines: Array[String]) -> int:
	var fails := 0
	for cat in Lab.CATEGORIES:
		var imgs := []
		for variant in Lab.VARIANTS:
			imgs.append(await _render(_car(cat, variant), "frente_3_4", "", Vector2i(960, 540)))
		var a: Image = imgs[0]
		var b: Image = imgs[1]
		var max_d := 0.0
		var sum_d := 0.0
		var over := 0
		for y in a.get_height():
			for x in a.get_width():
				var ca := a.get_pixel(x, y)
				var cb := b.get_pixel(x, y)
				var d := maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) * 255.0
				max_d = maxf(max_d, d)
				sum_d += d
				over += int(d > 4.0)
		var n := a.get_width() * a.get_height()
		var frac := float(over) / n
		var pass_ := sum_d / n < 0.5 and frac < 0.002
		fails += int(not pass_)
		lines.append("%s variantes %s: média %.3f/255, máx %.1f/255, %.4f%% px > 4/255" % [
			"PASS" if pass_ else "FAIL", cat, sum_d / n, max_d, frac * 100.0])
		report["checks"].append({"check": "modular_vs_merged", "category": cat, "mean": sum_d / n,
			"max": max_d, "frac_over_4": frac, "pass": pass_})
	return fails


## Acabamentos: carroceria cinza uniforme; luminância de pico (p99,5) e média
## nos pixels da carroceria (máscara obtida numa renderização sem luz).
func _check_finishes(report: Dictionary, lines: Array[String]) -> int:
	var fails := 0
	var gray: Array[Color] = [Color("#7f7f7f"), Color("#7f7f7f"), Color("#7f7f7f")]
	for cat in Lab.CATEGORIES:
		var id_car := Lab.load_glb(Lab.glb_path(cat, "modular"))
		var white := StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.albedo_color = Color.WHITE
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color.BLACK
		for mi in Lab.mesh_instances(id_car["root"]):
			for s in mi.mesh.get_surface_count():
				var nm := mi.mesh.surface_get_material(s).resource_name
				mi.set_surface_override_material(s, white if nm == "car_livery" else black)
		var idc := {"root": id_car["root"]}
		var mask_img: Image = await _render(idc, "frente_3_4", "", Vector2i(960, 540), 0.0, false, true)
		var stats := {}
		for fin in Lab.FINISH_ORDER:
			var car := Lab.build_painted(cat, "modular", _masks["livery_01_classic"], gray, fin, {})
			var img: Image = await _render(car, "frente_3_4", "", Vector2i(960, 540), 0.0, false)
			var lum: Array[float] = []
			for y in img.get_height():
				for x in img.get_width():
					if mask_img.get_pixel(x, y).r > 0.5:
						var c := img.get_pixel(x, y)
						lum.append(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b)
			lum.sort()
			var mean := 0.0
			for v in lum:
				mean += v
			mean /= maxf(1.0, lum.size())
			stats[fin] = {"p995": lum[int(0.995 * (lum.size() - 1))], "mean": mean, "pixels": lum.size()}
		var gloss_peak: bool = stats["brilhante"]["p995"] > stats["fosco"]["p995"]
		var metal_dark: bool = stats["metalico"]["mean"] < stats["fosco"]["mean"]
		var distinct: bool = absf(stats["metalico"]["mean"] - stats["brilhante"]["mean"]) > 0.02
		var pass_ := gloss_peak and metal_dark and distinct
		fails += int(not pass_)
		lines.append("%s acabamentos %s: pico/média fosco %.3f/%.3f, brilhante %.3f/%.3f, metálico %.3f/%.3f (%d px)" % [
			"PASS" if pass_ else "FAIL", cat, stats["fosco"]["p995"], stats["fosco"]["mean"],
			stats["brilhante"]["p995"], stats["brilhante"]["mean"], stats["metalico"]["p995"],
			stats["metalico"]["mean"], stats["fosco"]["pixels"]])
		report["checks"].append({"check": "finishes", "category": cat, "stats": stats, "pass": pass_})
	return fails


## Cobertura VISÍVEL das zonas PROD-004: em vista ortográfica pura, a projeção
## de cada faixa é linear, então a zona vira um retângulo na tela. Pinta-se só a
## zona (debug_mode 3, emissão branca) e o resto de preto; a fração visível é
## pixels brancos / área esperada da zona em pixels. Mede o efeito das faces que
## caem na outra faixa (ombros, quinas) e das peças à frente (rodas, braços).
const PROPOSED_SIDE_SYMBOL := [0.61, 0.10, 0.68, 0.38]


func _check_visible_zones(report: Dictionary, lines: Array[String]) -> int:
	var fails := 0
	var zones := Lab.prod004_zones()
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	var size := Vector2i(1280, 720)
	var views := {"left": "lateral_esquerda", "top": "superior", "right": "lateral_direita"}
	# Proposta do laboratório (NÃO altera a PROD-004): símbolo lateral sobre a
	# lateral da tomada de ar, onde há malha nas três categorias.
	for side in ["left", "right"]:
		zones[side]["team_symbol_proposta_lab"] = PROPOSED_SIDE_SYMBOL
	for cat in Lab.CATEGORIES:
		var row := {}
		for b in Lab.BANDS.size():
			var band: String = Lab.BANDS[b]
			for zone_name in zones[band]:
				var blk: Array[Color] = [Color.BLACK, Color.BLACK, Color.BLACK]
				var car := Lab.build_painted(cat, "modular", _masks["livery_01_classic"], blk, "fosco", {})
				for mi in Lab.mesh_instances(car["root"]):
					for s in mi.mesh.get_surface_count():
						if mi.mesh.surface_get_material(s).resource_name == "car_trim":
							mi.set_surface_override_material(s, black)
				var lm := car["livery"] as ShaderMaterial
				lm.set_shader_parameter("debug_mode", 3)
				var z: Array = zones[band][zone_name]
				lm.set_shader_parameter("debug_rect", Lab.zone_rect(z, b))
				var fr: Dictionary = car["frame"]
				var ortho := float(fr["L"]) * 0.75
				var img: Image = await _render(car, views[band], "", size, ortho, false, true)
				var white := 0
				for y in img.get_height():
					for x in img.get_width():
						white += int(img.get_pixel(x, y).r > 0.5)
				var ppm := size.y / ortho
				var span_v := float(fr["W"]) if band == "top" else float(fr["H"])
				var expected := (float(z[2]) - float(z[0])) * float(fr["L"]) * (float(z[3]) - float(z[1])) * span_v * ppm * ppm
				row[band + "." + zone_name] = snappedf(white / expected, 0.001)
		var sym := true
		for zn in zones["left"]:
			sym = sym and absf(float(row["left." + zn]) - float(row["right." + zn])) <= 0.03
		var pass_ := sym
		for k in row:
			pass_ = pass_ and float(row[k]) <= 1.03
		fails += int(not pass_)
		lines.append("%s cobertura visível %s (simetria esq./dir. e ≤ 1): %s" % ["PASS" if pass_ else "FAIL", cat, row])
		report["checks"].append({"check": "visible_zone_coverage", "category": cat, "coverage": row, "pass": pass_})
	return fails


# ---------------------------------------------------------------------------
# Medições
# ---------------------------------------------------------------------------

const BENCH_WARMUP := 30
const BENCH_FRAMES := 300


func _rinfo(what: int) -> float:
	return float(RenderingServer.get_rendering_info(what))


func _run_bench(dir: String, only: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var stage := _make_stage(get_viewport().get_visible_rect().size)
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# o palco medido é o viewport principal (tela real); reaproveita céu/luz/chão
	var world := Node3D.new()
	add_child(world)
	for c in stage.get_children():
		if c is Camera3D or c is Label:
			continue
		c.reparent(world)
	stage.queue_free()
	var cam := Camera3D.new()
	cam.fov = 32
	world.add_child(cam)
	cam.make_current()
	var scenarios := [["vazio", [], "modular"]]
	for cat in Lab.CATEGORIES:
		for variant in Lab.VARIANTS:
			scenarios.append(["1x_%s_%s" % [cat, variant], [cat], variant])
	for variant in Lab.VARIANTS:
		scenarios.append(["8x_gold_%s" % variant, ["gold", "gold", "gold", "gold", "gold", "gold", "gold", "gold"], variant])
		scenarios.append(["24x_misto_%s" % variant, _mixed(24), variant])
	var rows: Array[String] = ["cenario,quadro_ms_media,quadro_ms_p95,primeiro_quadro_ms,carga_ms,draw_calls,primitivas,objetos,video_mib,textura_mib,buffer_mib,mem_estatica_mib"]
	for sc in scenarios:
		if only != "" and not String(sc[0]).contains(only):
			continue
		rows.append(await _bench_one(world, cam, sc[0], sc[1], sc[2]))
		print(rows[-1])
	var f := FileAccess.open(dir + "/bench.csv", FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	return 0


func _mixed(n: int) -> Array:
	var out := []
	for i in n:
		out.append(Lab.CATEGORIES[i % 3])
	return out


func _bench_one(world: Node3D, cam: Camera3D, name: String, cats: Array, variant: String) -> String:
	var holder := Node3D.new()
	world.add_child(holder)
	var t0 := Time.get_ticks_usec()
	var load_ms := 0.0
	var n := cats.size()
	var cols := ceili(sqrt(float(n))) if n > 0 else 1
	for i in n:
		var car := _car(cats[i], variant, Lab.LIVERIES[i % Lab.LIVERIES.size()], "", Lab.FINISH_ORDER[i % 3])
		var root: Node3D = car["root"]
		root.position = Vector3((i % cols) * 2.6, 0, (i / cols) * 6.2)
		holder.add_child(root)
	load_ms = (Time.get_ticks_usec() - t0) / 1000.0
	var extent := Vector3((cols - 1) * 2.6, 0, (ceili(float(n) / cols) - 1) * 6.2)
	var target := extent / 2.0 + Vector3(0, 0.4, 0)
	var dist := 7.5 + extent.length() * 1.1
	cam.position = target + Vector3(-0.62, 0.32, 0.78).normalized() * dist
	cam.look_at(target)
	var tf := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var first_ms := (Time.get_ticks_usec() - tf) / 1000.0
	for i in BENCH_WARMUP:
		await RenderingServer.frame_post_draw
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	var draws := 0.0
	var prims := 0.0
	var objs := 0.0
	for i in BENCH_FRAMES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		draws = _rinfo(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		prims = _rinfo(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		objs = _rinfo(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var mean := 0.0
	for t in times:
		mean += t
	mean /= times.size()
	var sorted := times.duplicate()
	sorted.sort()
	var p95: float = sorted[int(0.95 * (sorted.size() - 1))]
	var mib := 1024.0 * 1024.0
	var row := "%s,%.2f,%.2f,%.1f,%.1f,%d,%d,%d,%.2f,%.2f,%.2f,%.1f" % [name, mean, p95, first_ms, load_ms,
		int(draws), int(prims), int(objs), _rinfo(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / mib,
		_rinfo(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / mib,
		_rinfo(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / mib,
		Performance.get_monitor(Performance.MEMORY_STATIC) / mib]
	holder.queue_free()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return row


# ---------------------------------------------------------------------------
# Vitrine interativa (sem argumentos)
# ---------------------------------------------------------------------------

func _build_showcase() -> void:
	var vp := _make_stage(get_viewport().get_visible_rect().size)
	vp.queue_free()
	var world := Node3D.new()
	add_child(world)
	var stage := _make_stage(Vector2i(16, 16))
	for c in stage.get_children():
		if c is Camera3D or c is Label:
			continue
		c.reparent(world)
	stage.queue_free()
	for i in Lab.CATEGORIES.size():
		var car := _car(Lab.CATEGORIES[i])
		var root: Node3D = car["root"]
		root.position = Vector3((i - 1) * 2.8, 0, 0)
		world.add_child(root)
		_showcase.append(root)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(-6, 3.2, 7.5)
	world.add_child(cam)
	cam.look_at(Vector3(0, 0.3, 0))
	cam.make_current()
	set_process(true)


func _process(delta: float) -> void:
	for car in _showcase:
		car.rotate_y(delta * 0.4)
