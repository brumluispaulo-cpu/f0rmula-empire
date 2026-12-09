extends Node
## VIS-LAB-001 — protótipo experimental de personalização gráfica.
## Fora do código de produção e do APK (tests/* está no exclude_filter dos
## dois presets). Usa os shaders do laboratório e as referências de CPU.
##
## Modos (argumentos depois de "--"):
##   (nenhum)            interface interativa: troca de paleta, pintura,
##                       símbolo, número, acabamento e fundo em tempo real.
##   --capture=<dir>     grava as imagens de evidência em <dir>.
##   --gpu-check         compara a saída da GPU (renderizador Compatibility)
##                       com a referência de CPU; código de saída 0/1.
##   --bench=<dir>       mede desempenho e memória; grava bench.csv e bench.log.
##
## xvfb-run -a -s "-screen 0 1920x1080x24" $GODOT --path . --rendering-driver opengl3 \
##   --resolution 1600x900 res://tests/experiments/vis_customization/proto.tscn -- --gpu-check

const Recolor := preload("res://tests/experiments/vis_customization/vis_recolor.gd")
const Fixtures := preload("res://tests/experiments/vis_customization/fixtures.gd")
const Assets := preload("res://tests/experiments/vis_customization/lab_assets.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")
const SYMBOL_SHADER := preload("res://tests/experiments/vis_customization/symbol_recolor.gdshader")
const LIVERY_2D := preload("res://tests/experiments/vis_customization/livery_2d.gdshader")
const LIVERY_3D := preload("res://tests/experiments/vis_customization/livery_3d.gdshader")

const CAR := Vector2i(128, 256)      # ícone 2D do carro (fixture)
const BODY := Vector2i(512, 256)     # textura UV do corpo 3D (fixture)
const NUMBER := Vector2i(96, 64)
## Retângulos dos decalques no UV do ícone 2D (x, y, largura, altura).
const SYMBOL_RECT_2D := Vector4(0.30, 0.55, 0.40, 0.20)
const NUMBER_RECT_2D := Vector4(0.34, 0.75, 0.32, 0.12)

var _capture
var _sym_img: Array[Image] = []
var _sym_tex: Array[ImageTexture] = []
var _sym_cov: Array[Dictionary] = []
var _car_img: Array[Image] = []
var _car_tex: Array[ImageTexture] = []
var _body_img: Array[Image] = []
var _body_tex: Array[ImageTexture] = []
var _p4_img: Array[Image] = []             # PROD-004, máscaras RGB 1024
var _p4_tex: Array[ImageTexture] = []      # sem mipmaps: verificação texel a texel
var _p4_tex_mip: Array[ImageTexture] = []  # com mipmaps: exibição reduzida
var _num_img := {}
var _num_tex := {}
var _log: PackedStringArray = []

# Estado da interface interativa.
var _ui := {"pal": 0, "design": 0, "sym": 1, "num": 7, "finish": 1, "bg": 0, "decals": true}
var _ui_car_mat: ShaderMaterial
var _ui_sym_mat: ShaderMaterial
var _ui_body_mat: ShaderMaterial
var _ui_bg: Array[ColorRect] = []
var _ui_car_rect: TextureRect
var _ui_sym_rect: TextureRect
var _ui_info: Label
var _ui_mesh: MeshInstance3D
var _ui_atlas_mat: ShaderMaterial
var _ui_atlas_rect: TextureRect


func _ready() -> void:
	_capture = ErrorCapture.install()
	_load_assets()
	var args := _args()
	var code := -1
	if args.has("gpu-check"):
		code = await _gpu_check()
	elif args.has("capture"):
		code = await _capture_all(args["capture"])
	elif args.has("bench"):
		code = await _bench(args["bench"])
	else:
		_build_interactive()
		return
	var outside: Array = _capture.global_errors()
	for e in outside:
		_say("ERRO DO MOTOR: %s" % e)
	if not outside.is_empty():
		code = 1
	_say("saída %d" % code)
	_capture.uninstall()
	get_tree().quit(code)


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out


func _say(s: String) -> void:
	print(s)
	_log.append(s)


# --- ativos ----------------------------------------------------------------

func _load_assets() -> void:
	for i in Assets.SYMBOLS.size():
		var m := Assets.load_rgba(Assets.mask_png(i))
		_sym_img.append(m)
		_sym_tex.append(ImageTexture.create_from_image(m))
		_sym_cov.append(Recolor.mask_coverage(m))
	for d in Fixtures.DESIGNS.size():
		var car := Fixtures.livery_mask(d, CAR.x, CAR.y, true)
		_car_img.append(car)
		_car_tex.append(ImageTexture.create_from_image(car))
		var body := Fixtures.livery_mask(d, BODY.x, BODY.y, false)
		_body_img.append(body)
		var mip := body.duplicate() as Image
		mip.generate_mipmaps()
		_body_tex.append(ImageTexture.create_from_image(mip))
	for i in Assets.LIVERIES.size():
		var m := Assets.load_rgba(Assets.livery_png(i))
		_p4_img.append(m)
		_p4_tex.append(ImageTexture.create_from_image(m))
		var mip := m.duplicate() as Image
		mip.generate_mipmaps()
		_p4_tex_mip.append(ImageTexture.create_from_image(mip))


func _number(n: int) -> ImageTexture:
	if not _num_tex.has(n):
		var img := Fixtures.number_mask(n, NUMBER.x, NUMBER.y)
		_num_img[n] = img
		_num_tex[n] = ImageTexture.create_from_image(img)
	return _num_tex[n]


func _symbol_material(sym: int, primary: Color, secondary: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SYMBOL_SHADER
	_set_symbol(m, sym, primary, secondary)
	return m


func _set_symbol(m: ShaderMaterial, sym: int, primary: Color, secondary: Color) -> void:
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("two_color", Assets.SYMBOLS[sym]["two"])


## Configura a pintura (2D ou 3D): paleta, símbolo e número.
func _set_livery(m: ShaderMaterial, pal: Dictionary, sym: int, number: int, decals: bool) -> void:
	m.set_shader_parameter("color_1", pal["c1"])
	m.set_shader_parameter("color_2", pal["c2"])
	m.set_shader_parameter("color_3", pal["c3"])
	m.set_shader_parameter("carbon", Recolor.CARBON)
	m.set_shader_parameter("show_symbol", decals)
	m.set_shader_parameter("symbol_mask", _sym_tex[sym])
	m.set_shader_parameter("symbol_primary", pal["sp"])
	m.set_shader_parameter("symbol_secondary", pal["ss"])
	m.set_shader_parameter("symbol_two_color", Assets.SYMBOLS[sym]["two"])
	m.set_shader_parameter("show_number", decals)
	m.set_shader_parameter("number_mask", _number(number))
	m.set_shader_parameter("number_color", pal["num"])


func _livery2d_material(pal: Dictionary, sym: int, number: int, decals: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LIVERY_2D
	m.set_shader_parameter("symbol_rect", SYMBOL_RECT_2D)
	m.set_shader_parameter("number_rect", NUMBER_RECT_2D)
	_set_livery(m, pal, sym, number, decals)
	return m


## Pintura PROD-004 no atlas 2D, com símbolo e número nas zonas preliminares
## do topo (manifest decalZones), ajustados sem distorcer a proporção.
func _atlas_material(pal: Dictionary, sym: int, number: int, decals: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LIVERY_2D
	m.set_shader_parameter("symbol_rect", _fit(Assets.zone_rect("top", "team_symbol"), 1.0))
	m.set_shader_parameter("number_rect", _fit(Assets.zone_rect("top", "number"), float(NUMBER.x) / NUMBER.y))
	_set_livery(m, pal, sym, number, decals)
	return m


## Maior retângulo com a proporção `aspect` (largura/altura), centrado na
## zona. O atlas é quadrado: proporção em UV = proporção em pixels.
static func _fit(zone: Vector4, aspect: float) -> Vector4:
	var w := minf(zone.z, zone.w * aspect)
	var h := w / aspect
	return Vector4(zone.x + (zone.z - w) / 2.0, zone.y + (zone.w - h) / 2.0, w, h)


func _livery3d_material(design: int, pal: Dictionary, sym: int, number: int, finish: String,
		decals: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LIVERY_3D
	m.set_shader_parameter("livery_mask", _body_tex[design])
	_set_livery(m, pal, sym, number, decals)
	_set_finish(m, finish)
	return m


func _set_finish(m: ShaderMaterial, finish: String) -> void:
	var f := Recolor.finish(finish)
	m.set_shader_parameter("metallic_value", f["metallic"])
	m.set_shader_parameter("roughness_value", f["roughness"])
	m.set_shader_parameter("specular_value", f["specular"])


## Referência de CPU do ícone com decalques (amostragem pelo vizinho mais
## próximo; o shader usa filtro linear nos decalques).
func _bake_car(design: int, pal: Dictionary, sym: int, number: int, decals: bool) -> Image:
	var mask := _car_img[design]
	var num_img: Image = null
	if decals:
		_number(number)
		num_img = _num_img[number]
	var two: bool = Assets.SYMBOLS[sym]["two"]
	var out := Image.create_empty(CAR.x, CAR.y, false, Image.FORMAT_RGBA8)
	for y in CAR.y:
		for x in CAR.x:
			var m := mask.get_pixel(x, y)
			var c := Recolor.livery_texel(m, pal["c1"], pal["c2"], pal["c3"])
			if decals and m.r + m.g + m.b > 0.0:
				var u := (x + 0.5) / CAR.x
				var v := (y + 0.5) / CAR.y
				var s := Vector2((u - SYMBOL_RECT_2D.x) / SYMBOL_RECT_2D.z, (v - SYMBOL_RECT_2D.y) / SYMBOL_RECT_2D.w)
				if s.x >= 0.0 and s.x <= 1.0 and s.y >= 0.0 and s.y <= 1.0:
					var st := Recolor.symbol_texel(_sample(_sym_img[sym], s), pal["sp"], pal["ss"], two)
					c = Color(c.lerp(st, st.a), m.a)
				var n := Vector2((u - NUMBER_RECT_2D.x) / NUMBER_RECT_2D.z, (v - NUMBER_RECT_2D.y) / NUMBER_RECT_2D.w)
				if n.x >= 0.0 and n.x <= 1.0 and n.y >= 0.0 and n.y <= 1.0:
					var na := _sample(num_img, n).a
					c = Color(c.lerp(pal["num"], na), m.a)
			out.set_pixel(x, y, c)
	return out


## Legibilidade do número: fração da área do número (ponderada pelo alfa)
## cujo contraste com a pintura logo abaixo fica abaixo de 3:1 (WCAG 1.4.11).
func _number_low_contrast(design: int, pal: Dictionary, number: int) -> float:
	_number(number)
	var num_img: Image = _num_img[number]
	var mask := _car_img[design]
	var total := 0.0
	var low := 0.0
	for y in CAR.y:
		for x in CAR.x:
			var u := (x + 0.5) / CAR.x
			var v := (y + 0.5) / CAR.y
			var n := Vector2((u - NUMBER_RECT_2D.x) / NUMBER_RECT_2D.z, (v - NUMBER_RECT_2D.y) / NUMBER_RECT_2D.w)
			if n.x < 0.0 or n.x > 1.0 or n.y < 0.0 or n.y > 1.0:
				continue
			var m := mask.get_pixel(x, y)
			if m.r + m.g + m.b <= 0.0:
				continue
			var a := _sample(num_img, n).a * m.a
			total += a
			if Recolor.contrast_ratio(pal["num"], Recolor.livery_texel(m, pal["c1"], pal["c2"], pal["c3"])) < Recolor.GRAPHIC_CONTRAST_MIN:
				low += a
	return low / total if total > 0.0 else 0.0


static func _low_color(low: float) -> Color:
	if low <= 0.0:
		return Color(0.55, 1, 0.55)
	return Color(1, 0.85, 0.3) if low < 0.5 else Color(1, 0.45, 0.45)


static func _sample(img: Image, uv: Vector2) -> Color:
	var x := clampi(int(uv.x * img.get_width()), 0, img.get_width() - 1)
	var y := clampi(int(uv.y * img.get_height()), 0, img.get_height() - 1)
	return img.get_pixel(x, y)


# --- utilitários de renderização --------------------------------------------

func _make_vp(size: Vector2i, transparent := false) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = transparent
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp


func _frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _grab(vp: SubViewport) -> Image:
	var img := vp.get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _rect(tex: Texture2D, size: Vector2, mat: Material = null, nearest := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = size
	r.custom_minimum_size = size
	r.material = mat
	if nearest:
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return r


func _label(text: String, pos: Vector2, size := 12, color := Color(0.92, 0.92, 0.92)) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 3)
	return l


func _color(c: Color, pos: Vector2, size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.position = pos
	r.size = size
	return r


## Cena 3D isolada (World3D próprio) com prova de forma, luz e céu.
func _make_3d(size: Vector2i, mesh: Mesh, mat: Material, rot: Vector3, distance := 3.2) -> Dictionary:
	var vp := _make_vp(size)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.09, 0.15)
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.6, distance)
	cam.look_at_from_position(cam.position, Vector3.ZERO)
	cam.fov = 40
	vp.add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 35, 0)
	light.light_energy = 1.2
	vp.add_child(light)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.rotation_degrees = rot
	vp.add_child(mi)
	return {"vp": vp, "mesh": mi, "camera": cam}


func _sphere() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 64
	s.rings = 32
	return s


func _capsule() -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = 0.55
	c.height = 2.6
	c.radial_segments = 64
	c.rings = 16
	return c


## Rotação que deixa a coluna u = 0,5 do UV (faixa e decalques) de frente.
## (Medido nas capturas: sem rotação, u = 0,5 fica voltado para −Z na esfera
## e para +Z na cápsula.)
const SPHERE_ROT := Vector3(0, 180, 0)
const CAPSULE_ROT := Vector3(0, 0, 90)


# --- verificação na GPU ------------------------------------------------------

## Composição sobre preto e sobre branco: a = 1 − (W − B), c = B / a.
func _render_bw(vp: SubViewport, bg: ColorRect) -> Array[Image]:
	bg.color = Color(0, 0, 0)
	await _frames(2)
	var black := _grab(vp)
	bg.color = Color(1, 1, 1)
	await _frames(2)
	var white := _grab(vp)
	return [black, white]


## Compara com a referência: devolve {max_a, max_c, mean_c} em unidades de
## 8 bits e `over`, a fração dos texels comparados com cor acima de TOL_C.
## A cor só é comparada onde o alfa de referência é ≥ 0,5.
func _compare_bw(black: Image, white: Image, ref: Image) -> Dictionary:
	var max_a := 0.0
	var max_c := 0.0
	var sum_c := 0.0
	var n := 0
	var over := 0
	for y in ref.get_height():
		for x in ref.get_width():
			var b := black.get_pixel(x, y)
			var w := white.get_pixel(x, y)
			var r := ref.get_pixel(x, y)
			var a := 1.0 - ((w.r - b.r) + (w.g - b.g) + (w.b - b.b)) / 3.0
			max_a = maxf(max_a, absf(a - r.a) * 255.0)
			if r.a >= 0.5 and a > 0.0:
				var d := maxf(absf(b.r / a - r.r), maxf(absf(b.g / a - r.g), absf(b.b / a - r.b))) * 255.0
				max_c = maxf(max_c, d)
				sum_c += d
				n += 1
				over += int(d > TOL_C)
	return {"max_a": snappedf(max_a, 0.01), "max_c": snappedf(max_c, 0.01), "mean_c": snappedf(sum_c / maxi(n, 1), 0.001),
		"over": float(over) / maxi(n, 1)}


## Tolerâncias da comparação GPU × CPU: 8 bits por canal em duas leituras
## (preto/branco), em unidades de 1/255.
const TOL_A := 3.0
const TOL_C := 4.0


func _gpu_check() -> int:
	_say("VIS-LAB-001 --gpu-check | %s | %s | %s" % [Engine.get_version_info().string,
		RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	var fails := 0
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		_say("FAIL renderizador diferente de gl_compatibility")
		fails += 1
	fails += await _gpu_symbols()
	fails += await _gpu_liveries()
	fails += await _gpu_prod004()
	fails += await _gpu_realtime()
	fails += await _gpu_finishes()
	_say("gpu-check: %d falhas" % fails)
	return 0 if fails == 0 else 1


## Cena 2D de leitura: fundo trocável (preto/branco) e um TextureRect com
## filtro nearest (texel a texel).
func _bw_stage(size: Vector2i) -> Dictionary:
	var vp := _make_vp(size)
	var bg := _color(Color.BLACK, Vector2.ZERO, Vector2(size))
	vp.add_child(bg)
	var rect := _rect(null, Vector2(size), null, true)
	vp.add_child(rect)
	return {"vp": vp, "bg": bg, "rect": rect}


## 1. Símbolos: 6 × paleta rotativa.
func _gpu_symbols() -> int:
	var st := _bw_stage(Vector2i(256, 256))
	var rect: TextureRect = st["rect"]
	var fails := 0
	for i in Assets.SYMBOLS.size():
		var pal := Assets.palette(i)
		rect.texture = _sym_tex[i]
		rect.material = _symbol_material(i, pal["sp"], pal["ss"])
		var bw := await _render_bw(st["vp"], st["bg"])
		var ref := Recolor.bake_symbol(_sym_img[i], pal["sp"], pal["ss"], Assets.SYMBOLS[i]["two"])
		var d := _compare_bw(bw[0], bw[1], ref)
		var ok: bool = d["max_a"] <= TOL_A and d["max_c"] <= TOL_C
		fails += int(not ok)
		_say("%s símbolo %s / %s: alfa máx %.2f, cor máx %.2f, cor média %.3f (/255)" % [
			"PASS" if ok else "FAIL", Assets.SYMBOLS[i]["id"], pal["name"], d["max_a"], d["max_c"], d["mean_c"]])
	(st["vp"] as SubViewport).queue_free()
	return fails


## 2. Pintura 2D: 3 fixtures × 4 paletas, sem decalques (estrito) e com
##    decalques (silhueta idêntica; cor informativa: filtro linear × nearest).
func _gpu_liveries() -> int:
	var st := _bw_stage(CAR)
	var rect: TextureRect = st["rect"]
	var fails := 0
	for d in Fixtures.DESIGNS.size():
		for k in Assets.PALETTES.size():
			var pal := Assets.palette(k)
			var sym := (d * 2 + k) % Assets.SYMBOLS.size()
			var num := 10 * k + d + 1
			var mat := _livery2d_material(pal, sym, num, false)
			rect.texture = _car_tex[d]
			rect.material = mat
			var bw := await _render_bw(st["vp"], st["bg"])
			var plain := _compare_bw(bw[0], bw[1], _bake_car(d, pal, sym, num, false))
			mat.set_shader_parameter("show_symbol", true)
			mat.set_shader_parameter("show_number", true)
			bw = await _render_bw(st["vp"], st["bg"])
			var dec := _compare_bw(bw[0], bw[1], _bake_car(d, pal, sym, num, true))
			var ok: bool = plain["max_a"] <= TOL_A and plain["max_c"] <= TOL_C and dec["max_a"] <= TOL_A
			fails += int(not ok)
			_say("%s pintura %s / %s: alfa máx %.2f, cor máx %.2f | com decalques: alfa máx %.2f | cor (informativo, filtro linear × nearest): média %.3f, máx %.0f, %.2f%% dos texels > %.0f" % [
				"PASS" if ok else "FAIL", Fixtures.DESIGNS[d], pal["name"], plain["max_a"], plain["max_c"],
				dec["max_a"], dec["mean_c"], dec["max_c"], dec["over"] * 100.0, TOL_C])
	(st["vp"] as SubViewport).queue_free()
	return fails


## 2b. PROD-004: máscaras RGB 1024 reais (rascunho), texel a texel, e custo
##     de memória de textura de cada máscara 1024 (sem e com mipmaps).
func _gpu_prod004() -> int:
	var st := _bw_stage(Vector2i(1024, 1024))
	var rect: TextureRect = st["rect"]
	var fails := 0
	for i in Assets.LIVERIES.size():
		var pal := Assets.palette(i)
		rect.texture = _p4_tex[i]
		rect.material = _livery2d_material(pal, 0, 1, false)
		var bw := await _render_bw(st["vp"], st["bg"])
		var d := _compare_bw(bw[0], bw[1], _bake_livery(_p4_img[i], pal))
		var ok: bool = d["max_a"] <= TOL_A and d["max_c"] <= TOL_C
		fails += int(not ok)
		_say("%s PROD-004 %s / %s (1024²): alfa máx %.2f, cor máx %.2f, cor média %.3f (/255)" % [
			"PASS" if ok else "FAIL", Assets.LIVERIES[i]["id"], pal["name"], d["max_a"], d["max_c"], d["mean_c"]])
	# Memória: variação do monitor RENDER_TEXTURE_MEM_USED em fases separadas
	# (cada fase cria 3 texturas novas, desenha cada uma e as libera depois).
	var per := {}
	for mip in [false, true]:
		rect.texture = null
		await _frames(4)
		var before := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		var fresh: Array[ImageTexture] = []
		for i in Assets.LIVERIES.size():
			var img := _p4_img[i].duplicate() as Image
			if mip:
				img.generate_mipmaps()
			fresh.append(ImageTexture.create_from_image(img))
			rect.texture = fresh[i]
			await _frames(1)
		per[mip] = (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) - before) / Assets.LIVERIES.size() / 1048576.0
		rect.texture = null
		fresh.clear()
	_say("INFO memória de textura por máscara PROD-004 1024² RGBA8 (Δ do monitor, 3 máscaras por fase): sem mipmaps %.2f MiB; com mipmaps %.2f MiB" % [
		per[false], per[true]])
	(st["vp"] as SubViewport).queue_free()
	return fails


## 3. Tempo real: a troca de uniform aparece no quadro seguinte.
func _gpu_realtime() -> int:
	var st := _bw_stage(CAR)
	var vp: SubViewport = st["vp"]
	var probe := _find_texel(_car_img[0], 1)
	var mat := _livery2d_material(Assets.palette(0), 0, 1, false)
	(st["rect"] as TextureRect).texture = _car_tex[0]
	(st["rect"] as TextureRect).material = mat
	await _frames(2)
	var ok := probe.x >= 0
	var latencies: Array[int] = []
	for k in [1, 2, 3, 0, 2]:
		var pal := Assets.palette(k)
		_set_livery(mat, pal, 0, 1, false)
		var frames := 0
		var hit := false
		while frames < 5 and not hit:
			await RenderingServer.frame_post_draw
			frames += 1
			hit = _near(_grab(vp).get_pixelv(probe), pal["c1"], 2.0 / 255.0)
		latencies.append(frames if hit else -1)
		ok = ok and hit and frames == 1
	_say("%s tempo real: quadros até a nova cor aparecer = %s (esperado 1 em todas)" % ["PASS" if ok else "FAIL", latencies])
	vp.queue_free()
	return int(not ok)


## 4. Acabamentos 3D: o brilhante tem reflexo especular mais forte que o
##    fosco; o metálico muda a resposta. Sem referência de CPU (PBR).
##    Pintura uniforme cinza-média: só o acabamento varia (sem saturar).
func _gpu_finishes() -> int:
	var grey := Color(0.5, 0.5, 0.5)
	var flat := {"name": "cinza_uniforme", "c1": grey, "c2": grey, "c3": grey, "sp": grey, "ss": grey, "num": grey}
	var stats := {}
	for f in Recolor.FINISHES:
		var s := _make_3d(Vector2i(256, 256), _sphere(), _livery3d_material(0, flat, 1, 7, f, false), SPHERE_ROT)
		await _frames(4)
		stats[f] = _lum_stats(_grab(s["vp"]))
		(s["vp"] as SubViewport).queue_free()
		_say("INFO acabamento %s: luminância de pico (p99,5) %.3f, média %.3f, pixels %d" % [
			f, stats[f]["peak"], stats[f]["mean"], stats[f]["n"]])
	var ok: bool = stats["gloss"]["peak"] > stats["matte"]["peak"] + 0.05 \
		and absf(stats["metallic"]["mean"] - stats["matte"]["mean"]) > 0.01 \
		and stats["matte"]["n"] > 10000
	_say("%s acabamentos distinguíveis (pico brilhante > pico fosco + 0,05; média metálica ≠ fosca)" % ("PASS" if ok else "FAIL"))
	return int(not ok)


func _find_texel(mask: Image, channel: int) -> Vector2i:
	for y in mask.get_height():
		for x in mask.get_width():
			var p := mask.get_pixel(x, y)
			var full := p.a8 == 255 and ((channel == 1 and p.r8 == 255) or (channel == 2 and p.g8 == 255))
			if full and x > 2 and y > 2 and x < mask.get_width() - 3 and y < mask.get_height() - 3:
				var ok := true
				for oy in range(-2, 3):
					for ox in range(-2, 3):
						var q := mask.get_pixel(x + ox, y + oy)
						ok = ok and q.a8 == 255 and q.r8 == p.r8
				if ok:
					return Vector2i(x, y)
	return Vector2i(-1, -1)


static func _near(a: Color, b: Color, tol: float) -> bool:
	return absf(a.r - b.r) <= tol and absf(a.g - b.g) <= tol and absf(a.b - b.b) <= tol


## Luminância dos pixels do objeto (diferentes do fundo).
func _lum_stats(img: Image) -> Dictionary:
	var bgc := img.get_pixel(0, 0)
	var lums: Array[float] = []
	var sum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if _near(p, bgc, 1.5 / 255.0):
				continue
			var l := 0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b
			lums.append(l)
			sum += l
	lums.sort()
	var n := lums.size()
	return {"n": n, "mean": sum / maxi(n, 1), "peak": lums[int(n * 0.995)] if n > 0 else 0.0}


# --- capturas ----------------------------------------------------------------

func _save(vp: SubViewport, path: String) -> void:
	var err := _grab(vp).save_png(path)
	_say("%s %s" % ["gravado" if err == OK else "ERRO %d ao gravar" % err, path])


func _capture_all(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	_say("VIS-LAB-001 --capture | %s | %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	await _capture_symbols(dir.path_join("01_simbolos_contraste.png"))
	await _capture_liveries(dir.path_join("02_pinturas_2d.png"))
	await _capture_finishes(dir.path_join("03_acabamentos_3d.png"))
	await _capture_realtime(dir.path_join("04_tempo_real.png"))
	await _capture_prod004(dir.path_join("07_prod004_atlas.png"))
	_build_interactive()
	await _frames(6)
	var shot := get_viewport().get_texture().get_image()
	var err := shot.save_png(dir.path_join("05_interface.png"))
	_say("%s %s" % ["gravado" if err == OK else "ERRO", dir.path_join("05_interface.png")])
	# Mesma interface após cliques (sinal pressed dos botões): paleta, pintura,
	# símbolo, acabamento e fundo avançam um passo; número +1.
	for b in find_children("*", "Button", true, false):
		if b is Button and not b is CheckButton:
			(b as Button).pressed.emit()
	await _frames(4)
	shot = get_viewport().get_texture().get_image()
	err = shot.save_png(dir.path_join("06_interface_apos_cliques.png"))
	_say("%s %s | estado: %s" % ["gravado" if err == OK else "ERRO", dir.path_join("06_interface_apos_cliques.png"), _ui])
	return 0


## 6 símbolos × (3 fundos × 2 paletas), com razão de contraste e veredito.
func _capture_symbols(path: String) -> void:
	var cw := 176
	var ch := 196
	var pals := [0, 1]
	var bgs: Array = Assets.BACKGROUNDS.keys()
	var size := Vector2i(cw * bgs.size() * pals.size(), 44 + ch * Assets.SYMBOLS.size())
	var vp := _make_vp(size)
	var root := Control.new()
	vp.add_child(root)
	root.add_child(_color(Color(0.2, 0.2, 0.2), Vector2.ZERO, Vector2(size)))
	root.add_child(_label("VIS-LAB-001 · símbolos PROD-003 (rascunho) recoloridos por shader · paletas de TESTE · WCAG 1.4.11 (3:1)", Vector2(8, 4), 14))
	var col := 0
	for k in pals:
		var pal := Assets.palette(k)
		for b in bgs:
			var x := col * cw
			root.add_child(_label("%s · %s" % [b, pal["name"]], Vector2(x + 6, 24), 12))
			for i in Assets.SYMBOLS.size():
				var y := 44 + i * ch
				var bgc := Color(Assets.BACKGROUNDS[b])
				root.add_child(_color(bgc, Vector2(x + 2, y + 2), Vector2(cw - 4, ch - 4)))
				var r := _rect(_sym_tex[i], Vector2(128, 128), _symbol_material(i, pal["sp"], pal["ss"]))
				r.position = Vector2(x + (cw - 128) / 2.0, y + 8)
				root.add_child(r)
				var two: bool = Assets.SYMBOLS[i]["two"]
				var c := Recolor.symbol_contrast(pal["sp"], pal["ss"], two, bgc, _sym_cov[i])
				var ratios: Dictionary = c["ratios"]
				_say("INFO contraste %s / %s / fundo %s: %s → %s" % [Assets.SYMBOLS[i]["id"], pal["name"], b, ratios, _verdict_text(c)])
				var txt := "%s\nP %.2f" % [str(Assets.SYMBOLS[i]["id"]).trim_prefix("team_symbol:"), ratios["primary"]]
				if two:
					txt += " · S %.2f" % ratios["secondary"]
				txt += "\n" + _verdict_text(c)
				var vc := Color(0.55, 1, 0.55) if c["verdict"] == "ok" else (Color(1, 0.85, 0.3) if c["verdict"] == "atencao" else Color(1, 0.45, 0.45))
				root.add_child(_label(txt, Vector2(x + 8, y + 138), 11, vc))
			col += 1
	await _frames(3)
	_save(vp, path)
	vp.queue_free()


func _verdict_text(c: Dictionary) -> String:
	match c["verdict"]:
		"ok":
			return "ok"
		"atencao":
			return "atenção: %s < 3:1" % ", ".join(c["weak"])
		_:
			return "INVISÍVEL (< 3:1)"


## 3 fixtures × 4 paletas, com símbolo e número, em fundo escuro e claro.
func _capture_liveries(path: String) -> void:
	var cw := 168
	var ch := 300
	var size := Vector2i(cw * Assets.PALETTES.size(), 44 + ch * Fixtures.DESIGNS.size() * 2)
	var vp := _make_vp(size)
	var root := Control.new()
	vp.add_child(root)
	root.add_child(_color(Color(0.2, 0.2, 0.2), Vector2.ZERO, Vector2(size)))
	root.add_child(_label("VIS-LAB-001 · pinturas de 3 cores (FIXTURES EXPERIMENTAIS) + símbolo + número", Vector2(8, 4), 14))
	root.add_child(_label("Ícone 2D 128×256; decalques no shader; silhueta só da máscara", Vector2(8, 22), 12))
	var row := 0
	for b in ["escuro", "claro"]:
		for d in Fixtures.DESIGNS.size():
			var y := 44 + row * ch
			for k in Assets.PALETTES.size():
				var x := k * cw
				var pal := Assets.palette(k)
				var sym := (d * 2 + k) % Assets.SYMBOLS.size()
				var num: int = [7, 14, 23, 88][k]
				root.add_child(_color(Color(Assets.BACKGROUNDS[b]), Vector2(x + 2, y + 2), Vector2(cw - 4, ch - 4)))
				var r := _rect(_car_tex[d], Vector2(CAR), _livery2d_material(pal, sym, num, true))
				r.position = Vector2(x + (cw - CAR.x) / 2.0, y + 6)
				root.add_child(r)
				var low := _number_low_contrast(d, pal, num)
				if b == "escuro":
					_say("INFO legibilidade do número %s / %s / nº %d: %.1f%% da área < 3:1" % [Fixtures.DESIGNS[d], pal["name"], num, low * 100.0])
				root.add_child(_label("%s · %s · %s\nnº %d: %d%% da área < 3:1" % [Fixtures.DESIGNS[d].trim_prefix("fixture_"),
					pal["name"].trim_prefix("teste_"), str(Assets.SYMBOLS[sym]["id"]).substr(15), num, roundi(low * 100.0)],
					Vector2(x + 6, y + 264), 11, _low_color(low)))
			row += 1
	await _frames(3)
	_save(vp, path)
	vp.queue_free()


## 3 acabamentos × 2 provas de forma (esfera, cápsula) em 3D.
func _capture_finishes(path: String) -> void:
	var cell := Vector2i(300, 300)
	var size := Vector2i(cell.x * 3, 44 + (cell.y + 40) * 2)
	var vp := _make_vp(size)
	var root := Control.new()
	vp.add_child(root)
	root.add_child(_color(Color(0.2, 0.2, 0.2), Vector2.ZERO, Vector2(size)))
	root.add_child(_label("VIS-LAB-001 · acabamentos PBR (Compatibility) · provas de forma, NÃO são malhas do carro", Vector2(8, 4), 14))
	var subs: Array[SubViewport] = []
	var shapes := [["esfera", _sphere(), SPHERE_ROT, 3.2], ["cápsula", _capsule(), CAPSULE_ROT, 4.6]]
	for s in shapes.size():
		for f in Recolor.FINISHES.size():
			var fin: String = Recolor.FINISHES[f]
			var mat := _livery3d_material(s, Assets.palette(f), 1 + f, [7, 14, 23][f], fin, true)
			var sc := _make_3d(cell, shapes[s][1], mat, shapes[s][2], shapes[s][3])
			subs.append(sc["vp"])
			var x := f * cell.x
			var y := 44 + s * (cell.y + 40)
			var r := _rect(sc["vp"].get_texture(), Vector2(cell))
			r.position = Vector2(x, y)
			root.add_child(r)
			var p := Recolor.finish(fin)
			root.add_child(_label("%s · %s · %s\nmetallic %.2f · roughness %.2f · specular %.2f" % [
				shapes[s][0], fin, Assets.palette(f)["name"], p["metallic"], p["roughness"], p["specular"]], Vector2(x + 6, y + cell.y + 2), 11))
	await _frames(5)
	_save(vp, path)
	vp.queue_free()
	for s in subs:
		s.queue_free()


## PROD-004: 3 padrões × 4 paletas no atlas 2D (faixas: lateral esquerda,
## topo, lateral direita), símbolo e número nas zonas do topo; legibilidade
## das zonas de número (fração da zona com contraste < 3:1 com o número).
func _capture_prod004(path: String) -> void:
	var cw := 300
	var ch := 350
	var size := Vector2i(cw * Assets.PALETTES.size(), 44 + ch * Assets.LIVERIES.size())
	var vp := _make_vp(size)
	var root := Control.new()
	vp.add_child(root)
	root.add_child(_color(Color(0.2, 0.2, 0.2), Vector2.ZERO, Vector2(size)))
	root.add_child(_label("VIS-LAB-001 · PROD-004 (rascunho, PR nº 67): máscaras RGB 1024 recoloridas por shader · paletas de TESTE", Vector2(8, 4), 14))
	root.add_child(_label("Atlas 2D preliminar: faixa 1 lateral esquerda, faixa 2 topo, faixa 3 lateral direita · decalques nas zonas do topo", Vector2(8, 22), 12))
	for i in Assets.LIVERIES.size():
		for k in Assets.PALETTES.size():
			var pal := Assets.palette(k)
			var x := k * cw
			var y := 44 + i * ch
			var sym := (i * 2 + k) % Assets.SYMBOLS.size()
			var num: int = [7, 14, 23, 88][k]
			var r := _rect(_p4_tex_mip[i], Vector2(cw - 12, cw - 12), _atlas_material(pal, sym, num, true))
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			r.position = Vector2(x + 6, y + 4)
			root.add_child(r)
			var top := _zone_low_contrast(_p4_img[i], pal, Assets.zone_rect("top", "number"))
			var side := _zone_low_contrast(_p4_img[i], pal, Assets.zone_rect("left", "number"))
			_say("INFO legibilidade da zona do número PROD-004 %s / %s: topo %.1f%%, lateral %.1f%% da zona < 3:1" % [
				Assets.LIVERIES[i]["id"], pal["name"], top * 100.0, side * 100.0])
			root.add_child(_label("%s · %s\nzona do nº < 3:1: topo %d%% · lateral %d%%" % [
				str(Assets.LIVERIES[i]["id"]).trim_prefix("livery:"), pal["name"].trim_prefix("teste_"),
				roundi(top * 100.0), roundi(side * 100.0)], Vector2(x + 8, y + cw - 4), 11, _low_color(maxf(top, side))))
	await _frames(3)
	_save(vp, path)
	vp.queue_free()


## Fração da zona (UV da textura) cuja pintura tem contraste < 3:1 com a cor
## do número: indica se o número precisa de placa ou contorno nessa zona.
func _zone_low_contrast(mask: Image, pal: Dictionary, zone: Vector4) -> float:
	var x0 := int(zone.x * mask.get_width())
	var y0 := int(zone.y * mask.get_height())
	var x1 := int((zone.x + zone.z) * mask.get_width())
	var y1 := int((zone.y + zone.w) * mask.get_height())
	var low := 0
	for y in range(y0, y1):
		for x in range(x0, x1):
			var c := Recolor.livery_texel(mask.get_pixel(x, y), pal["c1"], pal["c2"], pal["c3"])
			low += int(Recolor.contrast_ratio(pal["num"], c) < Recolor.GRAPHIC_CONTRAST_MIN)
	return float(low) / maxi((x1 - x0) * (y1 - y0), 1)


## Mesmo material, uniforms trocados a cada quadro: cada quadro é capturado
## logo após a troca (prova de tempo real).
func _capture_realtime(path: String) -> void:
	var states := [
		{"pal": 0, "sym": 1, "num": 7, "t": "teste_vermelho"},
		{"pal": 1, "sym": 1, "num": 7, "t": "teste_amarelo"},
		{"pal": 2, "sym": 1, "num": 7, "t": "teste_verde"},
		{"pal": 3, "sym": 1, "num": 7, "t": "teste_azul"},
		{"pal": 0, "sym": 4, "num": 7, "t": "vermelho + símbolo"},
		{"pal": 0, "sym": 4, "num": 42, "t": "número trocado"},
	]
	var cell := Vector2i(160, 312)
	var vp := _make_vp(cell)
	var root := Control.new()
	vp.add_child(root)
	root.add_child(_color(Color(Assets.BACKGROUNDS["escuro"]), Vector2.ZERO, Vector2(cell)))
	var mat := _livery2d_material(Assets.palette(0), 1, 7, true)
	var r := _rect(_car_tex[1], Vector2(CAR), mat)
	r.position = Vector2((cell.x - CAR.x) / 2.0, 6)
	root.add_child(r)
	var lab := _label("", Vector2(6, 270), 11)
	root.add_child(lab)
	await _frames(3)
	var strip := Image.create_empty(cell.x * states.size(), cell.y, false, Image.FORMAT_RGBA8)
	for i in states.size():
		var s: Dictionary = states[i]
		_set_livery(mat, Assets.palette(s["pal"]), s["sym"], s["num"], true)
		lab.text = "quadro +%d\n%s" % [i, s["t"]]
		await RenderingServer.frame_post_draw
		strip.blit_rect(_grab(vp), Rect2i(Vector2i.ZERO, cell), Vector2i(i * cell.x, 0))
	var err := strip.save_png(path)
	_say("%s %s" % ["gravado" if err == OK else "ERRO", path])
	vp.queue_free()


# --- interface interativa ----------------------------------------------------

func _build_interactive() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var win := get_viewport().get_visible_rect().size
	var bg := _color(Color(0.13, 0.13, 0.13), Vector2.ZERO, win)
	root.add_child(bg)
	root.add_child(_label("VIS-LAB-001 · protótipo experimental (fora da produção) · PROD-003 rascunho + fixtures", Vector2(16, 8), 16))

	_build_panel(root)

	# Ícone 2D (×2) e símbolo isolado sobre o fundo escolhido.
	_ui_bg.append(_color(Color.BLACK, Vector2(250, 44), Vector2(280, 540)))
	_ui_bg.append(_color(Color.BLACK, Vector2(545, 44), Vector2(300, 300)))
	for r in _ui_bg:
		root.add_child(r)
	_ui_car_mat = _livery2d_material(Assets.palette(0), 1, 7, true)
	_ui_car_rect = _rect(_car_tex[0], Vector2(CAR * 2), _ui_car_mat)
	_ui_car_rect.position = Vector2(262, 58)
	root.add_child(_ui_car_rect)
	_ui_sym_mat = _symbol_material(1, Color.WHITE, Color.RED)
	_ui_sym_rect = _rect(_sym_tex[1], Vector2(256, 256), _ui_sym_mat)
	_ui_sym_rect.position = Vector2(567, 66)
	root.add_child(_ui_sym_rect)
	root.add_child(_label("ícone 2D (fixture) ×2", Vector2(254, 588), 12))
	root.add_child(_label("símbolo isolado sobre o fundo escolhido", Vector2(549, 348), 12))
	_ui_atlas_mat = _atlas_material(Assets.palette(0), 1, 7, true)
	_ui_atlas_rect = _rect(_p4_tex_mip[0], Vector2(300, 300), _ui_atlas_mat)
	_ui_atlas_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ui_atlas_rect.position = Vector2(545, 372)
	root.add_child(_ui_atlas_rect)
	root.add_child(_label("PROD-004 (rascunho), atlas 2D", Vector2(549, 676), 12))

	# 3D: cápsula girando.
	_ui_body_mat = _livery3d_material(0, Assets.palette(0), 1, 7, "gloss", true)
	var sc := _make_3d(Vector2i(410, 410), _capsule(), _ui_body_mat, CAPSULE_ROT, 4.6)
	_ui_mesh = sc["mesh"]
	var r3 := _rect((sc["vp"] as SubViewport).get_texture(), Vector2(410, 410))
	r3.position = Vector2(860, 44)
	root.add_child(r3)
	root.add_child(_label("prova de forma 3D (cápsula girando)\nNÃO é a malha do carro", Vector2(864, 458), 12))
	_ui_apply()


## Painel de controles: cada botão troca um parâmetro e reaplica os uniforms.
func _build_panel(root: Control) -> void:
	var panel := VBoxContainer.new()
	panel.position = Vector2(16, 44)
	panel.custom_minimum_size = Vector2(220, 0)
	root.add_child(panel)
	for spec in [["Paleta ▶", "pal", Assets.PALETTES.size()], ["Pintura (fixture) ▶", "design", Fixtures.DESIGNS.size()],
			["Símbolo ▶", "sym", Assets.SYMBOLS.size()], ["Acabamento ▶", "finish", Recolor.FINISHES.size()],
			["Fundo ▶", "bg", Assets.BACKGROUNDS.size()]]:
		var b := Button.new()
		b.text = spec[0]
		b.pressed.connect(_ui_cycle.bind(spec[1], spec[2]))
		panel.add_child(b)
	var nums := HBoxContainer.new()
	for spec in [["Número −", -1], ["Número +", 1]]:
		var b := Button.new()
		b.text = spec[0]
		b.pressed.connect(_ui_number.bind(spec[1]))
		nums.add_child(b)
	panel.add_child(nums)
	var dec := CheckButton.new()
	dec.name = "Decals"
	dec.text = "Símbolo e número"
	dec.button_pressed = true
	dec.toggled.connect(func(on: bool) -> void:
		_ui["decals"] = on
		_ui_apply())
	panel.add_child(dec)
	_ui_info = _label("", Vector2.ZERO, 13)
	_ui_info.custom_minimum_size = Vector2(220, 200)
	panel.add_child(_ui_info)


func _process(delta: float) -> void:
	if _ui_mesh != null:
		_ui_mesh.rotate_y(delta * 0.6)


func _ui_cycle(key: String, count: int) -> void:
	_ui[key] = (int(_ui[key]) + 1) % count
	_ui_apply()


func _ui_number(step: int) -> void:
	_ui["num"] = clampi(int(_ui["num"]) + step, 0, 99)
	_ui_apply()


func _ui_apply() -> void:
	var pal := Assets.palette(_ui["pal"])
	var sym: int = _ui["sym"]
	var design: int = _ui["design"]
	var fin: String = Recolor.FINISHES[_ui["finish"]]
	var bkey: String = Assets.BACKGROUNDS.keys()[_ui["bg"]]
	var bgc := Color(Assets.BACKGROUNDS[bkey])
	for r in _ui_bg:
		r.color = bgc
	_ui_car_rect.texture = _car_tex[design]
	_ui_atlas_rect.texture = _p4_tex_mip[design]
	_set_livery(_ui_atlas_mat, pal, sym, _ui["num"], _ui["decals"])
	_set_livery(_ui_car_mat, pal, sym, _ui["num"], _ui["decals"])
	_ui_sym_rect.texture = _sym_tex[sym]
	_set_symbol(_ui_sym_mat, sym, pal["sp"], pal["ss"])
	_ui_body_mat.set_shader_parameter("livery_mask", _body_tex[design])
	_set_livery(_ui_body_mat, pal, sym, _ui["num"], _ui["decals"])
	_set_finish(_ui_body_mat, fin)
	var two: bool = Assets.SYMBOLS[sym]["two"]
	var c := Recolor.symbol_contrast(pal["sp"], pal["ss"], two, bgc, _sym_cov[sym])
	var ratios: Dictionary = c["ratios"]
	var low := _number_low_contrast(design, pal, _ui["num"])
	_ui_info.text = "paleta: %s\npintura: %s\nsímbolo: %s\n  (%s)\nnúmero: %d\nacabamento: %s\nfundo: %s\nsímbolo × fundo: P %.2f%s\n  %s\nnúmero × pintura:\n  %d%% da área < 3:1" % [
		pal["name"], "%s\n  PROD-004 %s" % [Fixtures.DESIGNS[design], str(Assets.LIVERIES[design]["id"]).trim_prefix("livery:")],
		str(Assets.SYMBOLS[sym]["id"]).trim_prefix("team_symbol:"),
		"2 cores" if two else "1 cor", _ui["num"], fin, bkey, ratios["primary"],
		(" · S %.2f" % ratios["secondary"]) if two else "", _verdict_text(c), roundi(low * 100.0)]


# --- medições ----------------------------------------------------------------

func _bench(dir: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_say("VIS-LAB-001 --bench | %s | %s | %s | %s | janela %s" % [Engine.get_version_info().string,
		RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(),
		OS.get_processor_name(), get_viewport().get_visible_rect().size])
	for i in 42:
		_number(i)  # máscaras de número (fixture) geradas antes de medir
	_bench_bake()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var rows: Array[String] = ["cenario,quadros,media_ms,p95_ms,primeiro_quadro_ms,draw_calls,objetos,textura_mib,video_mib,estatica_mib"]
	rows.append(await _measure("vazio", func(_f: int) -> void: pass))
	rows.append_array(await _bench_2d(root))
	rows.append_array(await _bench_3d())
	_write_text(dir.path_join("bench.csv"), rows)
	_say("gravado %s" % dir.path_join("bench.csv"))
	_write_text(dir.path_join("bench.log"), _log)
	return 0


func _write_text(path: String, lines: PackedStringArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()


## Albedo pré-assado do corpo 3D (sem decalques), RGBA8.
func _bake_body(design: int, pal: Dictionary) -> Image:
	return _bake_livery(_body_img[design], pal)


## Referência de CPU de uma máscara de pintura inteira (sem decalques).
static func _bake_livery(mask: Image, pal: Dictionary) -> Image:
	var img := Image.create_empty(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	for y in mask.get_height():
		for x in mask.get_width():
			img.set_pixel(x, y, Recolor.livery_texel(mask.get_pixel(x, y), pal["c1"], pal["c2"], pal["c3"]))
	return img


## Custo de pré-assar na CPU (GDScript), a alternativa ao shader.
func _bench_bake() -> void:
	var t0 := Time.get_ticks_usec()
	for i in 8:
		_bake_car(i % 3, Assets.palette(i), i % 6, 10 + i, true)
	var car_ms := (Time.get_ticks_usec() - t0) / 8000.0
	t0 = Time.get_ticks_usec()
	for i in 4:
		Recolor.bake_symbol(_sym_img[i], Color.WHITE, Color.RED, true)
	var sym_ms := (Time.get_ticks_usec() - t0) / 4000.0
	t0 = Time.get_ticks_usec()
	_bake_body(0, Assets.palette(0))
	var body_ms := (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	Fixtures.livery_mask(0, CAR.x, CAR.y, true)
	var mask_ms := (Time.get_ticks_usec() - t0) / 1000.0
	_say("INFO pré-assar na CPU (GDScript): ícone 128×256 com decalques %.1f ms; símbolo 256² %.1f ms; corpo 512×256 %.1f ms; gerar máscara fixture 128×256 (SS 4×4) %.1f ms" % [
		car_ms, sym_ms, body_ms, mask_ms])


## 2D: 32 ícones com shader (estático e com uniforms por quadro) e 32
## texturas pré-assadas (sem shader).
func _bench_2d(root: Control) -> Array[String]:
	var rows: Array[String] = []
	var mats: Array[ShaderMaterial] = []
	var t0 := Time.get_ticks_usec()
	for i in 32:
		var m := _livery2d_material(Assets.palette(i), i % 6, i, true)
		mats.append(m)
		_bench_icon(root, i, _car_tex[i % 3], m)
	_say("INFO montar 32 ícones com shader: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	rows.append(await _measure("2d_shader_32_estatico", func(_f: int) -> void: pass))
	rows.append(await _measure("2d_shader_32_uniforms_por_quadro", func(f: int) -> void:
		for i in 32:
			_set_livery(mats[i], Assets.palette(f + i), i % 6, i, true)))
	await _clear(root)
	t0 = Time.get_ticks_usec()
	for i in 32:
		_bench_icon(root, i, ImageTexture.create_from_image(_bake_car(i % 3, Assets.palette(i), i % 6, i, true)), null)
	_say("INFO pré-assar e montar 32 ícones: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	rows.append(await _measure("2d_preassado_32_estatico", func(_f: int) -> void: pass))
	await _clear(root)
	return rows


func _bench_icon(root: Control, i: int, tex: Texture2D, mat: Material) -> void:
	var r := _rect(tex, Vector2(96, 192), mat)
	r.position = Vector2(10 + (i % 16) * 98, 10 + (i / 16) * 200)
	root.add_child(r)


func _clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()
	await _frames(3)


## 3D: 32 cápsulas com o shader de pintura (acabamentos alternados), estático
## e com uniforms por quadro; depois StandardMaterial3D com albedo pré-assado.
func _bench_3d() -> Array[String]:
	var rows: Array[String] = []
	var world := _bench_world()
	var mats: Array[ShaderMaterial] = []
	var inst: Array[MeshInstance3D] = []
	var caps := _capsule()
	var t0 := Time.get_ticks_usec()
	for i in 32:
		var m := _livery3d_material(i % 3, Assets.palette(i), i % 6, i, Recolor.FINISHES[i % 3], true)
		mats.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = caps
		mi.material_override = m
		mi.rotation_degrees = CAPSULE_ROT
		mi.position = Vector3(-7 + (i % 8) * 2.0, 0, -6 + (i / 8) * 3.2)
		world.add_child(mi)
		inst.append(mi)
	_say("INFO montar 32 cápsulas com shader: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	rows.append(await _measure("3d_shader_32_estatico", func(_f: int) -> void: pass))
	rows.append(await _measure("3d_shader_32_uniforms_por_quadro", func(f: int) -> void:
		for i in 32:
			_set_livery(mats[i], Assets.palette(f + i), i % 6, i, true)))
	for i in 32:
		var img := _bake_body(i % 3, Assets.palette(i))
		img.generate_mipmaps()
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = ImageTexture.create_from_image(img)
		var fp := Recolor.finish(Recolor.FINISHES[i % 3])
		sm.metallic = fp["metallic"]
		sm.roughness = fp["roughness"]
		sm.metallic_specular = fp["specular"]
		inst[i].material_override = sm
	rows.append(await _measure("3d_standard_preassado_32_estatico", func(_f: int) -> void: pass))
	world.queue_free()
	await _frames(3)
	return rows


func _bench_world() -> Node3D:
	var world := Node3D.new()
	add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.09, 0.15)
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 9, 12), Vector3.ZERO)
	cam.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 30, 0)
	world.add_child(light)
	return world


const WARMUP := 30
const FRAMES := 300


func _measure(name: String, per_frame: Callable) -> String:
	var t := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var first_ms := (Time.get_ticks_usec() - t) / 1000.0
	for i in WARMUP:
		per_frame.call(i)
		await RenderingServer.frame_post_draw
	var times: Array[float] = []
	var prev := Time.get_ticks_usec()
	for i in FRAMES:
		per_frame.call(i)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now - prev) / 1000.0)
		prev = now
	var sum := 0.0
	for x in times:
		sum += x
	var sorted := times.duplicate()
	sorted.sort()
	var mean := sum / times.size()
	var p95: float = sorted[int(times.size() * 0.95)]
	var mib := 1024.0 * 1024.0
	var row := "%s,%d,%.3f,%.3f,%.1f,%d,%d,%.2f,%.2f,%.2f" % [name, FRAMES, mean, p95, first_ms,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / mib,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / mib,
		Performance.get_monitor(Performance.MEMORY_STATIC) / mib]
	_say("BENCH " + row)
	return row
