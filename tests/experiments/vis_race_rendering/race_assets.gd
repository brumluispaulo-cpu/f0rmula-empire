extends RefCounted
## VIS-LAB-003 — ativos do laboratório (EXPERIMENTAL). Carrega as cópias dos GLB
## do VIS-LAB-002 com GLTFDocument (sem importação no projeto), monta os arrays de
## textura (máscaras PROD-004, símbolos PROD-003), a paleta das equipes de TESTE,
## o grid de cada categoria e as malhas de LOD. Nada aqui é usado pelo jogo.

const DIR := "res://tests/experiments/vis_race_rendering/"
const ASSETS := DIR + "assets/"
const GLB_DIR := ASSETS + "vis002/"
const PROD004_DIR := ASSETS + "prod004/"
const PROD003_DIR := ASSETS + "prod003/"
const DIGITS_PATH := ASSETS + "generated/digits_atlas.png"
const EVIDENCE_DIR := DIR + "evidence/"
const SHADER_PATH := DIR + "race_car.gdshader"

const CATEGORIES: Array[String] = ["bronze", "silver", "gold"]
## Grid por categoria: Q1 com 32/28/24 pilotos (GDD, classificação).
const GRID := {"bronze": 32, "silver": 28, "gold": 24}
const CARS_PER_TEAM := 2
const LIVERIES: Array[String] = ["livery_01_classic", "livery_05_diagonal", "livery_07_tricolor",
	"livery_10_evolution"]
const BANDS: Array[String] = ["left", "top", "right"]
## Acabamentos do VIS-LAB-002 (metallic, roughness, specular).
const FINISHES := [Vector3(0.0, 0.85, 0.25), Vector3(0.0, 0.15, 0.65), Vector3(0.9, 0.28, 0.5)]
const FINISH_NAMES: Array[String] = ["fosco", "brilhante", "metalico"]
const NUMBER_ASPECT := 256.0 / 192.0  # dois algarismos de 128 x 192
const NUMBERS_SEED := 2026
const LOD1_RATIO := 0.3  # alvo de triângulos do LOD1 (fração do LOD0)

const DS_MATERIAL := 0
const DS_INSTANCE_UNIFORM := 1
const DS_MULTIMESH := 2


static func glb_path(category: String, variant: String) -> String:
	return GLB_DIR + "empire_%s_lab_%s.glb" % [category, variant]


## {root, error, ms}
static func load_glb(path: String) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(ProjectSettings.globalize_path(path), state)
	var root: Node = doc.generate_scene(state) if err == OK else null
	return {"root": root, "error": err, "ms": (Time.get_ticks_usec() - t0) / 1000.0}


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


static func extras(root: Node) -> Dictionary:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.has_meta("extras") and (n.get_meta("extras") as Dictionary).has("vis_lab"):
			return n.get_meta("extras")
		for c in n.get_children():
			stack.append(c)
	return {}


static func load_image(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func texture_array(paths: Array[String], size: int) -> Texture2DArray:
	var imgs: Array[Image] = []
	for p in paths:
		var img := load_image(p)
		if img.get_width() != size:
			img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		img.generate_mipmaps()
		imgs.append(img)
	var arr := Texture2DArray.new()
	arr.create_from_images(imgs)
	return arr


static func mask_paths() -> Array[String]:
	var out: Array[String] = []
	for l in LIVERIES:
		out.append(PROD004_DIR + l + "_mask_rgb_1024.png")
	return out


static func symbol_paths() -> Array[String]:
	var out: Array[String] = []
	var lines := FileAccess.get_file_as_string(PROD003_DIR + "PROVENIENCIA.csv").strip_edges().split("\n")
	for line in lines.slice(1):
		out.append(PROD003_DIR + line.split(",")[0])
	out.sort()
	return out


static func digits_texture() -> ImageTexture:
	var img := load_image(DIGITS_PATH)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Paletas de TESTE geradas (não são cores oficiais): cor 1 saturada pelo matiz
## áureo, cor 2 complementar, cor 3 clara ou escura alternada; acabamento cíclico.
static func team_palette(team: int) -> Array[Color]:
	var h := fmod(0.07 + team * 0.618034, 1.0)
	var c1 := Color.from_hsv(h, 0.78, 0.86)
	var c2 := Color.from_hsv(fmod(h + 0.5, 1.0), 0.70, 0.80 if team % 2 == 0 else 0.30)
	var c3 := Color(0.95, 0.95, 0.95) if team % 3 != 2 else Color(0.08, 0.08, 0.09)
	return [c1, c2, c3]


static func palette_texture(teams: int) -> ImageTexture:
	var img := Image.create(4, teams, false, Image.FORMAT_RGBA8)
	for t in teams:
		var p := team_palette(t)
		for k in 3:
			img.set_pixel(k, t, p[k])
		var f: Vector3 = FINISHES[t % FINISHES.size()]
		img.set_pixel(3, t, Color(f.x, f.y, f.z, 1.0))
	return ImageTexture.create_from_image(img)


## Números de 1 a 99 sem repetição, em ordem embaralhada fixa (semente própria).
static func car_numbers(count: int) -> PackedInt32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = NUMBERS_SEED
	var pool: Array[int] = []
	for n in range(1, 100):
		pool.append(n)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return PackedInt32Array(pool.slice(0, count))


## Dados por carro: (pintura, número, símbolo, linha da paleta = equipe).
static func car_data(count: int) -> Array[Vector4]:
	var nums := car_numbers(count)
	var out: Array[Vector4] = []
	for i in count:
		var team := i / CARS_PER_TEAM
		out.append(Vector4(team % LIVERIES.size(), nums[i], team % 16, team))
	return out


static func team_count(count: int) -> int:
	return ceili(float(count) / CARS_PER_TEAM)


static func prod004_zones() -> Dictionary:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROD004_DIR + "manifest_prod004.json"))
	return m["decalZones"]["zones"]


static func zone_rect(zone: Array, band: int) -> Vector4:
	return Vector4(zone[0], (band + float(zone[1])) / 3.0, zone[2], (band + float(zone[3])) / 3.0)


## Igual ao fit_rect do VIS-LAB-002: encaixa um decalque de proporção física
## `aspect` na zona, sem esticar na carroceria (frame = livery_frame_m).
static func fit_rect(zone: Array, band: int, frame: Dictionary, aspect: float) -> Vector4:
	var du := float(zone[2]) - float(zone[0])
	var dv := float(zone[3]) - float(zone[1])
	var L := float(frame["L"])
	var span_v := float(frame["W"]) if band == 1 else float(frame["H"])
	var w_m := dv * span_v if band == 1 else du * L
	var h_m := du * L if band == 1 else dv * span_v
	var k_w := 1.0
	var k_h := 1.0
	if w_m / h_m > aspect:
		k_w = (h_m * aspect) / w_m
	else:
		k_h = (w_m / aspect) / h_m
	var ku := k_h if band == 1 else k_w
	var kv := k_w if band == 1 else k_h
	var cu := (float(zone[0]) + float(zone[2])) / 2.0
	var cv := (float(zone[1]) + float(zone[3])) / 2.0
	return zone_rect([cu - du * ku / 2.0, cv - dv * kv / 2.0, cu + du * ku / 2.0, cv + dv * kv / 2.0], band)


## Retângulos dos decalques por categoria (zonas do manifesto PROD-004, sem alteração).
static func decal_rects(frame: Dictionary) -> Dictionary:
	var zones := prod004_zones()
	var out := {}
	for b in BANDS.size():
		var bz: Dictionary = zones[BANDS[b]]
		out["number_" + BANDS[b]] = fit_rect(bz["number"], b, frame, NUMBER_ASPECT) if bz.has("number") else Vector4.ZERO
		out["symbol_" + BANDS[b]] = fit_rect(bz["team_symbol"], b, frame, 1.0) if bz.has("team_symbol") else Vector4.ZERO
	return out


## Texturas compartilhadas por todas as categorias. mask_size e symbol_size
## permitem testar texturas reduzidas (presets Android).
static func shared_textures(teams: int, mask_size := 1024, symbol_size := 256) -> Dictionary:
	return {
		"masks": texture_array(mask_paths(), mask_size),
		"symbols": texture_array(symbol_paths(), symbol_size),
		"digits": digits_texture(),
		"palette": palette_texture(teams),
	}


static func make_material(textures: Dictionary, rects: Dictionary, data_source: int, use_mask: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_PATH)
	m.set_shader_parameter("data_source", data_source)
	m.set_shader_parameter("use_mask", use_mask)
	m.set_shader_parameter("livery_masks", textures["masks"])
	m.set_shader_parameter("symbols", textures["symbols"])
	m.set_shader_parameter("digits", textures["digits"])
	m.set_shader_parameter("palette", textures["palette"])
	for k in rects:
		m.set_shader_parameter(k, rects[k])
	return m


## Malha mesclada da categoria (3 superfícies) e o quadro da pintura.
## {mesh: ArrayMesh, frame, length_m, extras}
static func category_mesh(category: String) -> Dictionary:
	var res := load_glb(glb_path(category, "merged"))
	var root: Node = res["root"]
	var mis := mesh_instances(root)
	var mi := mis[0]
	var mesh: ArrayMesh = mi.mesh
	var ex := extras(root)
	var frame: Dictionary = JSON.parse_string(String(ex["livery_frame_m"]))
	var xf := mi.transform
	root.free()
	return {"mesh": mesh, "frame": frame, "extras": ex, "node_transform": xf,
		"length_m": mesh.get_aabb().size.z}


## Cópia da malha com os materiais de corrida nas superfícies car_livery e car_accent.
static func with_materials(mesh: ArrayMesh, livery: Material, accent: Material) -> ArrayMesh:
	var out := mesh.duplicate() as ArrayMesh
	for s in out.get_surface_count():
		var mat := out.surface_get_material(s)
		var name := mat.resource_name if mat != null else ""
		if name == "car_livery":
			out.surface_set_material(s, livery)
		elif name == "car_accent":
			out.surface_set_material(s, accent)
	return out


## LOD gerado em tempo de execução (ImporterMesh + meshoptimizer do Godot).
## Devolve {auto: ArrayMesh com LODs embutidos, lod1: ArrayMesh reduzida, tris0, tris1}.
static func build_lods(mesh: ArrayMesh) -> Dictionary:
	var im := ImporterMesh.new()
	for s in mesh.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s), [], {},
			mesh.surface_get_material(s), mesh.surface_get_name(s))
	im.generate_lods(25.0, 60.0, [])
	# A malha com LODs embutidos é montada aqui (e não com ImporterMesh.get_mesh):
	# o meshoptimizer às vezes devolve um "LOD" com tantos índices quanto o
	# original, que o get_mesh rejeita com erro. Esses níveis são descartados.
	var auto := ArrayMesh.new()
	var lod1 := ArrayMesh.new()
	var tris0 := 0
	var tris1 := 0
	for s in im.get_surface_count():
		var arrays := im.get_surface_arrays(s)
		var base: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var n0 := base.size() / 3
		var best := base
		var lods := {}
		for l in im.get_surface_lod_count(s):
			var idx := im.get_surface_lod_indices(s, l)
			if idx.size() < base.size():
				lods[im.get_surface_lod_size(s, l)] = idx
			if absf(idx.size() / 3.0 - n0 * LOD1_RATIO) < absf(best.size() / 3.0 - n0 * LOD1_RATIO):
				best = idx
		auto.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		auto.surface_set_material(s, im.get_surface_material(s))
		auto.surface_set_name(s, im.get_surface_name(s))
		arrays = arrays.duplicate()
		arrays[Mesh.ARRAY_INDEX] = best
		lod1.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		lod1.surface_set_material(s, im.get_surface_material(s))
		lod1.surface_set_name(s, im.get_surface_name(s))
		tris0 += n0
		tris1 += best.size() / 3
	return {"auto": auto, "lod1": lod1, "tris0": tris0, "tris1": tris1}


static func mesh_tris(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
