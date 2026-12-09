extends RefCounted
## VIS-LAB-002 — utilitários do laboratório de modelos 3D (EXPERIMENTAL).
## Carrega os GLB em tempo de execução (GLTFDocument, sem importação no projeto),
## troca os materiais car_livery/car_accent pelo shader de pintura e calcula
## onde os decalques entram no atlas PROD-004. Nada aqui é usado pelo jogo.

const DIR := "res://tests/experiments/vis_car_models/"
const GLB_DIR := DIR + "glb/"
const PROD004_DIR := DIR + "prod004/"
const PROD003_DIR := DIR + "prod003/"
const DECAL_DIR := DIR + "decals/"
const EVIDENCE_DIR := DIR + "evidence/"
const PAINT_SHADER_PATH := DIR + "car_paint.gdshader"

const CATEGORIES: Array[String] = ["bronze", "silver", "gold"]
const VARIANTS: Array[String] = ["modular", "merged"]
const MATERIALS: Array[String] = ["car_livery", "car_accent", "car_trim"]
const LIVERIES: Array[String] = ["livery_01_classic", "livery_05_diagonal", "livery_07_tricolor",
	"livery_10_evolution"]
const BANDS: Array[String] = ["left", "top", "right"]

## Paletas de TESTE (não são cores oficiais de equipes): primária, secundária, terciária.
const PALETTES := {
	"teste_bronze": ["#1b1f24", "#c87533", "#f2f2f2"],
	"teste_prata": ["#202326", "#b8bcc2", "#f7f7f7"],
	"teste_ouro": ["#141414", "#d4a017", "#f2f2f2"],
	"teste_vermelho": ["#c8102e", "#f2f2f2", "#1b1f24"],
	"teste_azul": ["#0b3d91", "#ffd100", "#f2f2f2"],
	"teste_verde": ["#0f7b3f", "#111111", "#e9e9e9"],
}
const CATEGORY_PALETTE := {"bronze": "teste_bronze", "silver": "teste_prata", "gold": "teste_ouro"}

## Acabamentos experimentais (PBR do renderizador Compatibility).
const FINISHES := {
	"fosco": {"metallic": 0.0, "roughness": 0.85, "specular": 0.25},
	"brilhante": {"metallic": 0.0, "roughness": 0.15, "specular": 0.65},
	"metalico": {"metallic": 0.9, "roughness": 0.28, "specular": 0.5},
}
const FINISH_ORDER: Array[String] = ["fosco", "brilhante", "metalico"]

## Modos de orientação do decalque no shader (iguais às faixas do atlas).
const MODE_LEFT := 0
const MODE_TOP := 1
const MODE_RIGHT := 2
const MODE_RIGHT_UNCORRECTED := 3  # controle negativo: lateral direita sem espelhar


static func glb_path(category: String, variant: String) -> String:
	return GLB_DIR + "empire_%s_lab_%s.glb" % [category, variant]


## Carrega um GLB com GLTFDocument. Devolve {root, error, parse_ms, generate_ms}.
static func load_glb(path: String) -> Dictionary:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var t0 := Time.get_ticks_usec()
	var err := doc.append_from_file(ProjectSettings.globalize_path(path), state)
	var t1 := Time.get_ticks_usec()
	var root: Node = null
	if err == OK:
		root = doc.generate_scene(state)
	var t2 := Time.get_ticks_usec()
	return {"root": root, "error": err, "parse_ms": (t1 - t0) / 1000.0, "generate_ms": (t2 - t1) / 1000.0}


static func mesh_instances(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out


static func node_names(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		out.append(String(n.name))
		for c in n.get_children():
			stack.append(c)
	return out


## Nó raiz do carro (o Empty exportado com as propriedades extras).
static func car_root(root: Node) -> Node:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.has_meta("extras") and (n.get_meta("extras") as Dictionary).has("vis_lab"):
			return n
		for c in n.get_children():
			stack.append(c)
	return null


static func extras(root: Node) -> Dictionary:
	var n := car_root(root)
	return n.get_meta("extras") if n != null else {}


## {L, H, W, x_nose, z_top} em metros, gravado pelo build_cars.py.
static func livery_frame(root: Node) -> Dictionary:
	var e := extras(root)
	if not e.has("livery_frame_m"):
		return {}
	return JSON.parse_string(String(e["livery_frame_m"]))


## Contagens por material: {tris, verts, surfaces, by_material{nome: tris}}.
static func mesh_stats(root: Node) -> Dictionary:
	var tris := 0
	var verts := 0
	var surfaces := 0
	var by_mat := {}
	for mi in mesh_instances(root):
		var mesh := mi.mesh
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n := idx.size() / 3 if idx.size() > 0 else v.size() / 3
			tris += n
			verts += v.size()
			surfaces += 1
			var mat := mesh.surface_get_material(s)
			var name := mat.resource_name if mat != null else "<sem material>"
			by_mat[name] = int(by_mat.get(name, 0)) + n
	return {"tris": tris, "verts": verts, "surfaces": surfaces, "by_material": by_mat}


static func load_image(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func load_texture(path: String, mipmaps := true) -> ImageTexture:
	var img := load_image(path)
	if mipmaps:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func prod004_zones() -> Dictionary:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROD004_DIR + "manifest_prod004.json"))
	return m["decalZones"]["zones"]


## Retângulo da zona no espaço da imagem do atlas: (u0, y0, u1, y1).
static func zone_rect(zone: Array, band: int) -> Vector4:
	return Vector4(zone[0], (band + float(zone[1])) / 3.0, zone[2], (band + float(zone[3])) / 3.0)


## Ajusta um decalque de proporção `aspect` (largura/altura) dentro da zona,
## preservando a proporção FÍSICA na carroceria (frame = livery_frame em metros).
## Nas laterais, o eixo x do decalque segue u (comprimento L) e o y segue v
## (altura H). No topo, o x do decalque segue v (largura W) e o y segue u.
static func fit_rect(zone: Array, band: int, frame: Dictionary, aspect: float) -> Vector4:
	var du := float(zone[2]) - float(zone[0])
	var dv := float(zone[3]) - float(zone[1])
	var L := float(frame["L"])
	var span_v := float(frame["W"]) if band == 1 else float(frame["H"])
	var w_m: float
	var h_m: float
	if band == 1:
		w_m = dv * span_v
		h_m = du * L
	else:
		w_m = du * L
		h_m = dv * span_v
	var k_w := 1.0
	var k_h := 1.0
	if w_m / h_m > aspect:
		k_w = (h_m * aspect) / w_m
	else:
		k_h = (w_m / aspect) / h_m
	# fatores por eixo do atlas (u, v)
	var ku := k_h if band == 1 else k_w
	var kv := k_w if band == 1 else k_h
	var cu := (float(zone[0]) + float(zone[2])) / 2.0
	var cv := (float(zone[1]) + float(zone[3])) / 2.0
	var z := [cu - du * ku / 2.0, cv - dv * kv / 2.0, cu + du * ku / 2.0, cv + dv * kv / 2.0]
	return zone_rect(z, band)


static func palette_colors(name: String) -> Array[Color]:
	var out: Array[Color] = []
	for c in PALETTES[name]:
		out.append(Color(c))
	return out


static func paint_shader() -> Shader:
	return load(PAINT_SHADER_PATH)


static func apply_finish(mat: ShaderMaterial, finish: String) -> void:
	var f: Dictionary = FINISHES[finish]
	mat.set_shader_parameter("metallic_value", f["metallic"])
	mat.set_shader_parameter("roughness_value", f["roughness"])
	mat.set_shader_parameter("specular_value", f["specular"])


static func make_livery_material(mask: Texture2D, palette: Array[Color], finish: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = paint_shader()
	m.set_shader_parameter("use_mask", true)
	m.set_shader_parameter("mask_rgb", mask)
	m.set_shader_parameter("color_1", palette[0])
	m.set_shader_parameter("color_2", palette[1])
	m.set_shader_parameter("color_3", palette[2])
	apply_finish(m, finish)
	return m


static func make_accent_material(color: Color, finish: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = paint_shader()
	m.set_shader_parameter("use_mask", false)
	m.set_shader_parameter("color_1", color)
	apply_finish(m, finish)
	return m


## Liga os decalques às zonas PROD-004. decals: {"number": Texture2D, "symbol": ..., "sponsor": ...}.
## zones_on: lista de "banda.zona" a ligar (vazia = todas). right_mode permite o controle negativo.
static func set_decals(mat: ShaderMaterial, frame: Dictionary, decals: Dictionary,
		zones_on: Array = [], right_mode := MODE_RIGHT) -> void:
	var zones := prod004_zones()
	mat.set_shader_parameter("decals_on", true)
	mat.set_shader_parameter("right_mode", right_mode)
	var kinds := {"number": "number", "team_symbol": "symbol", "sponsor_main": "sponsor",
		"sponsor_nose": "sponsor_nose"}
	for b in BANDS.size():
		var band_name := BANDS[b]
		var band_zones: Dictionary = zones[band_name]
		for zone_name in kinds:
			var param := "%s_%s" % [kinds[zone_name], band_name]
			var rect := Vector4.ZERO
			var key := "%s.%s" % [band_name, zone_name]
			var tex_key: String = "sponsor" if zone_name.begins_with("sponsor") else kinds[zone_name]
			if band_zones.has(zone_name) and decals.has(tex_key) and (zones_on.is_empty() or zones_on.has(key)):
				var tex: Texture2D = decals[tex_key]
				var aspect := float(tex.get_width()) / float(tex.get_height())
				rect = fit_rect(band_zones[zone_name], b, frame, aspect)
			if band_name == "top" and zone_name == "sponsor_nose":
				continue
			mat.set_shader_parameter(param, rect)
	for tex_key in ["number", "symbol", "sponsor"]:
		if decals.has(tex_key):
			mat.set_shader_parameter("decal_" + tex_key, decals[tex_key])


## Troca os materiais pelo nome (car_livery, car_accent; car_trim fica como veio do GLB).
static func apply_materials(root: Node, livery: Material, accent: Material) -> int:
	var replaced := 0
	for mi in mesh_instances(root):
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			if mat == null:
				continue
			if mat.resource_name == "car_livery" and livery != null:
				mi.set_surface_override_material(s, livery)
				replaced += 1
			elif mat.resource_name == "car_accent" and accent != null:
				mi.set_surface_override_material(s, accent)
				replaced += 1
	return replaced


## Carro pronto para exibir: GLB + pintura + decalques. Devolve {root, livery, accent, frame}.
static func build_painted(category: String, variant: String, mask: Texture2D, palette: Array[Color],
		finish: String, decals: Dictionary) -> Dictionary:
	var res := load_glb(glb_path(category, variant))
	var root: Node3D = res["root"]
	var frame := livery_frame(root)
	var livery := make_livery_material(mask, palette, finish)
	var accent := make_accent_material(palette[1], finish)
	if not decals.is_empty():
		set_decals(livery, frame, decals)
	apply_materials(root, livery, accent)
	return {"root": root, "livery": livery, "accent": accent, "frame": frame, "load": res}


static func default_decals(number := "36") -> Dictionary:
	return {
		"number": load_texture(DECAL_DIR + "decal_number_%s.png" % number),
		"symbol": load_texture(PROD003_DIR + "team_symbol_01_lion_256.png"),
		"sponsor": load_texture(DECAL_DIR + "decal_sponsor_generic.png"),
	}
