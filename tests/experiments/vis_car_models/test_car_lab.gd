extends RefCounted
## VIS-LAB-002 — testes headless (sem GPU). Oráculos independentes do código
## GDScript: manifestos PROD-003/PROD-004 (SHA-256), métricas gravadas pelo
## Blender (build_cars.py) e contas feitas à mão. Capturas, orientação dos
## decalques e acabamentos ficam em proto.gd --check (GPU).

const Lab := preload("res://tests/experiments/vis_car_models/car_lab.gd")

## Orçamento experimental por carro (decisão do laboratório, não do GDD):
## câmera fixa de garagem, um carro por vez, Android de entrada.
const TRI_BUDGET := 6000
const GLB_BYTES_BUDGET := 250 * 1024


static func _metrics() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Lab.EVIDENCE_DIR + "blender_metrics.json"))


func test_t01_provenance_sha256(t) -> void:
	for sub in ["prod004/", "prod003/"]:
		var lines := FileAccess.get_file_as_string(Lab.DIR + sub + "PROVENIENCIA.csv").strip_edges().split("\n")
		t.is_true(lines.size() >= 3, "PROVENIENCIA.csv com linhas: %s" % sub)
		for line in lines.slice(1):
			var f := line.split(",")
			t.eq(FileAccess.get_sha256(Lab.DIR + sub + f[0]), f[1], "SHA-256 da cópia: %s" % f[0])
			t.is_true(f[5].begins_with("sim"), "confere com o manifesto de origem: %s" % f[0])
	# o manifesto PROD-004 copiado é a fonte das máscaras: os SHA batem com ele
	var man := FileAccess.get_file_as_string(Lab.PROD004_DIR + "manifest_prod004.json")
	for l in Lab.LIVERIES:
		var sha := FileAccess.get_sha256(Lab.PROD004_DIR + l + "_mask_rgb_1024.png")
		t.is_true(man.contains(sha), "SHA-256 presente no manifest PROD-004: %s" % l)


func test_t02_glb_load_and_structure(t) -> void:
	for cat in Lab.CATEGORIES:
		for variant in Lab.VARIANTS:
			var res := Lab.load_glb(Lab.glb_path(cat, variant))
			t.eq(res["error"], OK, "GLB carrega: %s %s" % [cat, variant])
			var root: Node = res["root"]
			var ex := Lab.extras(root)
			t.eq(ex.get("vis_lab"), "VIS-LAB-002", "extras do glTF chegam como metadado: %s %s" % [cat, variant])
			t.eq(ex.get("status"), "experimental", "marcado como experimental: %s" % cat)
			t.eq(ex.get("category_id"), "empire_" + cat, "categoria no metadado: %s" % cat)
			var frame := Lab.livery_frame(root)
			t.is_true(frame.has("L") and float(frame["L"]) > 3.0, "livery_frame_m legível: %s" % cat)
			var names := Lab.node_names(root)
			if variant == "modular":
				for part in ["body_monocoque", "body_sidepod_l", "body_sidepod_r", "body_airbox", "floor",
						"front_wing", "rear_wing", "suspension", "cockpit", "wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
					t.is_true(names.has(part), "peça modular %s em %s" % [part, cat])
				t.eq(names.has("halo"), cat != "bronze", "halo só em Silver e Gold (%s)" % cat)
			else:
				t.eq(Lab.mesh_instances(root).size(), 1, "variante unificada tem uma malha: %s" % cat)
			root.free()


func test_t03_triangle_counts_match_blender_and_budget(t) -> void:
	var m := _metrics()
	var totals := {}
	for cat in Lab.CATEGORIES:
		var expected := int(m["cars"][cat]["tris_total"])
		for variant in Lab.VARIANTS:
			var root: Node = Lab.load_glb(Lab.glb_path(cat, variant))["root"]
			var st := Lab.mesh_stats(root)
			t.eq(st["tris"], expected, "triângulos no Godot = Blender: %s %s" % [cat, variant])
			var bm: Dictionary = m["cars"][cat]["tris_by_material"]
			for mat in Lab.MATERIALS:
				t.eq(int(st["by_material"].get(mat, 0)), int(bm[mat]), "triângulos de %s: %s %s" % [mat, cat, variant])
			if variant == "merged":
				t.eq(st["surfaces"], 3, "unificado: 3 superfícies (3 chamadas de desenho): %s" % cat)
			totals[cat] = st["tris"]
			root.free()
		t.is_true(int(totals[cat]) <= TRI_BUDGET, "dentro do orçamento de %d triângulos: %s (%d)" % [TRI_BUDGET, cat, totals[cat]])
	t.is_true(totals["bronze"] < totals["silver"] and totals["silver"] < totals["gold"],
		"complexidade crescente Bronze < Silver < Gold")


func test_t04_livery_uv_inside_single_band(t) -> void:
	for cat in Lab.CATEGORIES:
		var root: Node = Lab.load_glb(Lab.glb_path(cat, "merged"))["root"]
		var mesh := Lab.mesh_instances(root)[0].mesh
		var checked := false
		for s in mesh.get_surface_count():
			if mesh.surface_get_material(s).resource_name != "car_livery":
				continue
			checked = true
			var arr := mesh.surface_get_arrays(s)
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var out_of_range := 0
			var straddle := 0
			var per_band := [0, 0, 0]
			for i in range(0, idx.size(), 3):
				for k in 3:
					var p := uv[idx[i + k]]
					if p.x < -1e-4 or p.x > 1.0001 or p.y < -1e-4 or p.y > 1.0001:
						out_of_range += 1
				# a faixa do triângulo é a do centro do seu intervalo em v; vértices
				# exatamente na fronteira (v = 1/3, 2/3) são aceitos
				var lo := minf(minf(uv[idx[i]].y, uv[idx[i + 1]].y), uv[idx[i + 2]].y)
				var hi := maxf(maxf(uv[idx[i]].y, uv[idx[i + 1]].y), uv[idx[i + 2]].y)
				var b := int(floor((lo + hi) / 2.0 * 3.0))
				if lo < b / 3.0 - 1e-4 or hi > (b + 1) / 3.0 + 1e-4:
					straddle += 1
				per_band[clampi(b, 0, 2)] += 1
			t.eq(out_of_range, 0, "UV da carroceria dentro de [0,1]: %s" % cat)
			t.eq(straddle, 0, "nenhum triângulo atravessa duas faixas do atlas: %s" % cat)
			for b in 3:
				t.is_true(per_band[b] > 20, "faixa %s usada pela carroceria: %s (%d tri)" % [Lab.BANDS[b], cat, per_band[b]])
		t.is_true(checked, "superfície car_livery encontrada: %s" % cat)
		root.free()


func test_t05_proportions_and_orientation(t) -> void:
	var m := _metrics()
	var lengths := {}
	for cat in Lab.CATEGORIES:
		var root: Node3D = Lab.load_glb(Lab.glb_path(cat, "modular"))["root"]
		var box := AABB()
		var first := true
		var centers := {}
		for mi in Lab.mesh_instances(root):
			var b := _node_xform(mi) * mi.get_aabb()
			centers[String(mi.name)] = b.get_center()
			box = b if first else box.merge(b)
			first = false
		lengths[cat] = box.size.z
		var dims: Dictionary = m["cars"][cat]["dims_m"]
		t.is_true(absf(box.size.z - float(dims["length"])) < 0.01, "comprimento no Godot = Blender: %s (%.3f)" % [cat, box.size.z])
		t.is_true(absf(box.size.x - float(dims["width"])) < 0.01, "largura no Godot = Blender: %s" % cat)
		# convenção glTF: bico em +Z, esquerda do piloto em +X, Y para cima
		t.is_true(centers["front_wing"].z > centers["rear_wing"].z, "bico em +Z: %s" % cat)
		t.is_true(centers["wheel_fl"].x > 0.0 and centers["wheel_fr"].x < 0.0, "esquerda em +X: %s" % cat)
		t.is_true(absf(box.position.y) < 0.005, "apoiado no chão (y mínimo = 0): %s" % cat)
		root.free()
	t.is_true(lengths["bronze"] < lengths["silver"] and lengths["silver"] < lengths["gold"],
		"Bronze < Silver < Gold em comprimento")
	var rb := float(lengths["bronze"]) / float(lengths["gold"])
	var rs := float(lengths["silver"]) / float(lengths["gold"])
	t.is_true(rb > 0.72 and rb < 0.86, "Bronze/Gold perto da escala visual 0,83 (%.3f)" % rb)
	t.is_true(rs > 0.86 and rs < 0.97, "Silver/Gold perto da escala visual 0,93 (%.3f)" % rs)


static func _node_xform(n: Node3D) -> Transform3D:
	var x := n.transform
	var p := n.get_parent()
	while p is Node3D:
		x = (p as Node3D).transform * x
		p = p.get_parent()
	return x


func test_t06_category_features(t) -> void:
	var m := _metrics()
	var f := {}
	for cat in Lab.CATEGORIES:
		f[cat] = m["cars"][cat]["features"]
	t.eq([f["bronze"]["halo"], f["silver"]["halo"], f["gold"]["halo"]], [false, true, true], "halo: Bronze não, Silver e Gold sim (ART-004A)")
	t.is_true(int(f["bronze"]["front_wing_elements"]) < int(f["silver"]["front_wing_elements"])
		and int(f["silver"]["front_wing_elements"]) < int(f["gold"]["front_wing_elements"]), "asa dianteira: elementos crescentes")
	t.eq([f["bronze"]["rear_beam_wing"], f["gold"]["rear_beam_wing"]], [false, true], "beam wing só no Gold")
	t.eq(f["bronze"]["sidepod"], "box", "Bronze: sidepod em caixa (asas e carroceria convencionais)")
	t.is_true(float(f["gold"]["sidepod_undercut"]) < float(f["silver"]["sidepod_undercut"]), "rebaixo do sidepod mais profundo no Gold")
	t.eq(f["bronze"]["airbox_triangle"], true, "Bronze: arco de proteção triangular alto")
	var dims_b: Dictionary = m["cars"]["bronze"]["dims_m"]
	var dims_g: Dictionary = m["cars"]["gold"]["dims_m"]
	t.is_true(float(dims_b["rim_diameter_front"]) < float(dims_g["rim_diameter_front"]) * 0.75,
		"Bronze com aro menor (pneu de perfil alto) que o Gold")


func test_t07_decal_fit_manual(t) -> void:
	# lateral: zona u 0,62–0,74 (0,12 L), v 0,42–0,90 (0,48 H); L = 5 m, H = 1 m.
	# física: 0,60 m × 0,48 m (1,25). Decalque 4:3 (1,333) > 1,25 → limita a largura? Não:
	# 1,25 < 1,333 → a altura encolhe: h = 0,60/1,333 = 0,45 m → kv = 0,9375.
	var frame := {"L": 5.0, "H": 1.0, "W": 2.0}
	var r := Lab.fit_rect([0.62, 0.42, 0.74, 0.90], 0, frame, 4.0 / 3.0)
	t.is_true(absf(r.x - 0.62) < 1e-6 and absf(r.z - 0.74) < 1e-6, "largura inteira na lateral")
	var dv := (r.w - r.y) * 3.0
	t.is_true(absf(dv - 0.48 * 0.9375) < 1e-6, "altura reduzida a 0,45 m (%.6f)" % dv)
	t.is_true(absf((r.y + r.w) / 2.0 - (0.66 / 3.0)) < 1e-6, "centralizado na zona")
	# topo: zona u 0,08–0,20 (0,6 m ao longo), v 0,42–0,58 (0,32 m de largura): 0,32/0,6 < 1,333
	# → a altura do decalque (eixo u) encolhe: 0,32/1,333 = 0,24 m → ku = 0,4
	var rt := Lab.fit_rect([0.08, 0.42, 0.20, 0.58], 1, frame, 4.0 / 3.0)
	t.is_true(absf((rt.z - rt.x) - 0.12 * 0.4) < 1e-6, "topo: comprimento (u) reduzido a 40%")
	t.is_true(absf((rt.w - rt.y) * 3.0 - 0.16) < 1e-6, "topo: largura (v) inteira")
	t.is_true(rt.y >= 1.0 / 3.0 and rt.w <= 2.0 / 3.0, "topo dentro da faixa do meio")


func test_t08_decal_zone_physical_size_and_coverage(t) -> void:
	var m := _metrics()
	for cat in Lab.CATEGORIES:
		var z: Dictionary = m["cars"][cat]["decal_zones"]
		for key in z:
			var c := float(z[key]["coverage"])
			t.is_true(c >= 0.0 and c <= 1.0, "cobertura válida %s %s" % [cat, key])
		# o número lateral tem de estar sobre a malha para ser visto
		t.is_true(float(z["left.number"]["coverage"]) > 0.5, "número lateral esquerdo majoritariamente sobre a malha: %s" % cat)
		t.eq(float(z["left.number"]["coverage"]), float(z["right.number"]["coverage"]), "simetria esquerda/direita: %s" % cat)


func test_t09_trim_palette(t) -> void:
	var expect := {"carbon": [0, Color(0.10, 0.10, 0.11)], "rubber": [1, Color(0.05, 0.05, 0.05)],
		"helmet": [5, Color(0.92, 0.92, 0.92)]}
	for cat in Lab.CATEGORIES:
		var root: Node = Lab.load_glb(Lab.glb_path(cat, "merged"))["root"]
		var mesh := Lab.mesh_instances(root)[0].mesh
		var mat: StandardMaterial3D = null
		for s in mesh.get_surface_count():
			if mesh.surface_get_material(s).resource_name == "car_trim":
				mat = mesh.surface_get_material(s)
		t.is_true(mat != null and mat.albedo_texture != null, "car_trim com textura de paleta: %s" % cat)
		if mat == null or mat.albedo_texture == null:
			root.free()
			continue
		var img := mat.albedo_texture.get_image()
		t.eq(img.get_size(), Vector2i(64, 64), "paleta 64×64: %s" % cat)
		if img.is_compressed():
			img.decompress()
		for k in expect:
			var idx: int = expect[k][0]
			var px := Vector2i((idx % 4) * 16 + 8, (idx / 4) * 16 + 8)
			var c := img.get_pixelv(px)
			var e: Color = expect[k][1]
			t.is_true(absf(c.r - e.r) < 0.02 and absf(c.g - e.g) < 0.02 and absf(c.b - e.b) < 0.02,
				"amostra %s na célula %d: %s ≈ %s (%s)" % [k, idx, c, e, cat])
		t.is_true(mat.metallic_texture != null and mat.roughness_texture != null, "rugosidade/metálico por textura: %s" % cat)
		root.free()


func test_t10_file_sizes(t) -> void:
	for cat in Lab.CATEGORIES:
		for variant in Lab.VARIANTS:
			var p := Lab.glb_path(cat, variant)
			var size := FileAccess.open(p, FileAccess.READ).get_length()
			t.is_true(size > 10000 and size <= GLB_BYTES_BUDGET, "GLB ≤ 250 KiB: %s %s (%d bytes)" % [cat, variant, size])
		t.is_true(FileAccess.file_exists(Lab.DIR + "source/empire_%s_lab.blend" % cat), "fonte editável .blend: %s" % cat)
	t.is_true(FileAccess.file_exists(Lab.DIR + "source/build_cars.py"), "script paramétrico de origem")


func test_t11_isolation(t) -> void:
	var prod_dirs := ["res://core", "res://ui", "res://simulation", "res://modules", "res://persistence",
		"res://data", "res://localization", "res://assets"]
	var hits := []
	for d in prod_dirs:
		_scan(d, hits)
	t.eq(hits, [], "nenhum arquivo de produção referencia o laboratório")
	for sub in ["glb", "source", "prod004", "prod003", "decals", "evidence"]:
		t.is_true(FileAccess.file_exists(Lab.DIR + sub + "/.gdignore"), ".gdignore em %s (não importado)" % sub)
	var dir := DirAccess.open(Lab.GLB_DIR)
	var imports := 0
	for f in dir.get_files():
		imports += int(f.ends_with(".import"))
	t.eq(imports, 0, "nenhum .import dos GLB no projeto")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var n := 0
	for line in presets.split("\n"):
		if line.begins_with("exclude_filter=") and line.contains("tests/*"):
			n += 1
	t.eq(n, 2, "os dois presets excluem tests/* do PCK/APK")


static func _scan(path: String, hits: Array) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres") or f.ends_with(".json") or f.ends_with(".cfg"):
			if FileAccess.get_file_as_string(path + "/" + f).contains("vis_car_models"):
				hits.append(path + "/" + f)
	for sub in d.get_directories():
		_scan(path + "/" + sub, hits)
