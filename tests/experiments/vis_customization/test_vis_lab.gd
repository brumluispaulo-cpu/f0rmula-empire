extends RefCounted
## VIS-LAB-001 — testes de CPU (headless). Oráculos independentes do código:
## PNG coloridos gerados pela PROD-003, valores calculados à mão ou com
## Python (contraste WCAG) e invariantes das máscaras. A comparação com a
## GPU (renderizador Compatibility) fica em proto.gd --gpu-check.

const Recolor := preload("res://tests/experiments/vis_customization/vis_recolor.gd")
const Fixtures := preload("res://tests/experiments/vis_customization/fixtures.gd")
const Assets := preload("res://tests/experiments/vis_customization/lab_assets.gd")

const LAB := "res://tests/experiments/vis_customization/"


static func _close(a: Color, b: Color, tol: float) -> bool:
	return absf(a.r - b.r) <= tol and absf(a.g - b.g) <= tol and absf(a.b - b.b) <= tol and absf(a.a - b.a) <= tol


func test_t01_assets_provenance_and_mask_invariants(t) -> void:
	var csv := FileAccess.get_file_as_string(Assets.DIR + "PROVENIENCIA.csv").strip_edges().split("\n")
	t.eq(csv.size(), 13, "cabeçalho + 12 arquivos")
	for line in csv.slice(1):
		var f := line.split(",")
		t.eq(FileAccess.get_sha256(Assets.DIR + f[0]), f[4], "SHA-256 igual ao manifesto PROD-003: %s" % f[0])
	for i in Assets.SYMBOLS.size():
		var mask := Assets.load_rgba(Assets.mask_png(i))
		var col := Assets.load_rgba(Assets.color_png(i))
		t.eq([mask.get_size(), col.get_size()], [Vector2i(256, 256), Vector2i(256, 256)], "256 px: %s" % Assets.SYMBOLS[i]["id"])
		var bad := 0
		var green := 0
		for y in 256:
			for x in 256:
				var p := mask.get_pixel(x, y)
				var r := p.r8
				var g := p.g8
				# Tolerância de 1 unidade: o 24_dragon tem 10 texels com R+G = 256
				# (arredondamento do pipeline PROD-003; registrado no relatório).
				if p.a8 > 0 and (absi(r + g - 255) > 1 or p.b8 != 0):
					bad += 1
				if g > 0:
					green += 1
		t.eq(bad, 0, "R+G = 255 (±1) e B = 0 onde há cobertura: %s" % Assets.SYMBOLS[i]["id"])
		t.eq(green > 0, Assets.SYMBOLS[i]["two"], "camada secundária só nos símbolos de duas cores: %s" % Assets.SYMBOLS[i]["id"])


## Oráculo independente: o PNG colorido da PROD-003 foi gerado pelo pipeline
## dela; recolorir a máscara com as cores de origem tem de reproduzi-lo.
func test_t02_mask_convention_reproduces_prod003_png(t) -> void:
	for i in Assets.SYMBOLS.size():
		var s: Dictionary = Assets.SYMBOLS[i]
		var p := Color(s["src"][0])
		var q := Color(s["src"][1]) if s["two"] else p
		var baked := Recolor.bake_symbol(Assets.load_rgba(Assets.mask_png(i)), p, q, s["two"])
		var ref := Assets.load_rgba(Assets.color_png(i))
		var max_a := 0
		var max_c := 0.0
		for y in 256:
			for x in 256:
				var a := baked.get_pixel(x, y)
				var b := ref.get_pixel(x, y)
				max_a = maxi(max_a, absi(a.a8 - b.a8))
				if b.a8 >= 128:
					max_c = maxf(max_c, maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) * 255.0)
		t.eq(max_a, 0, "alfa idêntico ao PNG PROD-003: %s" % s["id"])
		t.is_true(max_c <= 3.0, "cor ≤ 3/255 do PNG PROD-003 (obtido %.2f): %s" % [max_c, s["id"]])


func test_t03_symbol_texel_hand_values(t) -> void:
	var p := Color(1, 0, 0)
	var s := Color(0, 0, 1)
	t.is_true(_close(Recolor.symbol_texel(Color(1, 0, 0, 1), p, s, true), Color(1, 0, 0, 1), 1e-6), "só primária")
	t.is_true(_close(Recolor.symbol_texel(Color(0, 1, 0, 0.5), p, s, true), Color(0, 0, 1, 0.5), 1e-6), "só secundária, alfa 0,5")
	t.is_true(_close(Recolor.symbol_texel(Color(0.5, 0.5, 0, 1), p, s, true), Color(0.5, 0, 0.5, 1), 1e-6), "borda entre camadas: média")
	t.is_true(_close(Recolor.symbol_texel(Color(0, 1, 0, 1), p, s, false), Color(1, 0, 0, 1), 1e-6), "uma cor: ignora a secundária")
	t.is_true(_close(Recolor.symbol_texel(Color(0, 0, 0, 0), p, s, true), Color(1, 0, 0, 0), 1e-6), "sem cobertura: alfa 0")


## Transparência: para os 6 símbolos e as 4 paletas, o alfa recolorido é
## byte a byte o da máscara.
func test_t04_recolor_preserves_alpha_bytes(t) -> void:
	for i in Assets.SYMBOLS.size():
		var mask := Assets.load_rgba(Assets.mask_png(i))
		for k in Assets.PALETTES.size():
			var pal := Assets.palette(k)
			var baked := Recolor.bake_symbol(mask, pal["sp"], pal["ss"], Assets.SYMBOLS[i]["two"])
			var diff := 0
			for y in 256:
				for x in 256:
					if baked.get_pixel(x, y).a8 != mask.get_pixel(x, y).a8:
						diff += 1
			t.eq(diff, 0, "alfa preservado: %s, %s" % [Assets.SYMBOLS[i]["id"], pal["name"]])


func test_t05_livery_fixture_invariants_and_hand_values(t) -> void:
	var c1 := Color(1, 0, 0)
	var c2 := Color(0, 1, 0)
	var c3 := Color(0, 0, 1)
	t.is_true(_close(Recolor.livery_texel(Color(1, 0, 0, 1), c1, c2, c3), Color(1, 0, 0, 1), 1e-6), "cor 1")
	t.is_true(_close(Recolor.livery_texel(Color(0, 0, 1, 0.25), c1, c2, c3), Color(0, 0, 1, 0.25), 1e-6), "cor 3, alfa 0,25")
	t.is_true(_close(Recolor.livery_texel(Color(0, 0, 0, 1), c1, c2, c3), Color(Recolor.CARBON, 1), 1e-6), "peso zero: carbono")
	var third := 1.0 / 3.0
	t.is_true(_close(Recolor.livery_texel(Color(third, third, third, 1), c1, c2, c3), Color(third, third, third, 1), 1e-6), "três pesos iguais")
	for d in Fixtures.DESIGNS.size():
		var m := Fixtures.livery_mask(d, 64, 96)
		var stats := {"sum_bad": 0, "edge": 0, "carbon": 0, "r": 0, "g": 0, "b": 0}
		for y in m.get_height():
			for x in m.get_width():
				var p := m.get_pixel(x, y)
				if p.a8 == 0:
					continue
				var sum := p.r8 + p.g8 + p.b8
				if sum == 0:
					stats["carbon"] += 1
				elif sum != 255:
					stats["sum_bad"] += 1
				if p.a8 < 255:
					stats["edge"] += 1
				if p.r8 >= 128:
					stats["r"] += 1
				if p.g8 >= 128:
					stats["g"] += 1
				if p.b8 >= 128:
					stats["b"] += 1
		var name: String = Fixtures.DESIGNS[d]
		t.eq(stats["sum_bad"], 0, "%s: pesos somam 255" % name)
		t.is_true(stats["edge"] > 0, "%s: bordas com cobertura fracionária" % name)
		t.is_true(stats["carbon"] > 0, "%s: peças fixas de carbono" % name)
		t.is_true(stats["r"] > 0 and stats["g"] > 0 and stats["b"] > 0, "%s: as três cores aparecem: %s" % [name, stats])
		t.eq([m.get_pixel(0, 0).a8, m.get_pixel(63, 95).a8], [0, 0], "%s: cantos transparentes" % name)
		var uv := Fixtures.livery_mask(d, 32, 32, false)
		t.eq(uv.get_pixel(0, 0).a8 + uv.get_pixel(31, 31).a8, 510, "%s: textura UV 3D cobre tudo" % name)


func test_t06_fixtures_are_deterministic(t) -> void:
	var a := Fixtures.livery_mask(1, 48, 72).get_data()
	var b := Fixtures.livery_mask(1, 48, 72).get_data()
	t.eq(a, b, "mesma pintura, mesmos bytes")
	t.is_false(a == Fixtures.livery_mask(2, 48, 72).get_data(), "pinturas diferentes, bytes diferentes")
	t.eq(Fixtures.number_mask(27, 40, 30).get_data(), Fixtures.number_mask(27, 40, 30).get_data(), "número determinístico")


## Número 1: só os segmentos b e c (lado direito); 8: todos.
func test_t07_number_mask_segments(t) -> void:
	var one := Fixtures.number_mask(1, 40, 40)
	t.eq(one.get_pixel(int(0.92 * 40 - 4), 10).a8, 255, "1: segmento b aceso")
	t.eq(one.get_pixel(int(0.92 * 40 - 4), 30).a8, 255, "1: segmento c aceso")
	t.eq(one.get_pixel(20, 3).a8, 0, "1: segmento a apagado")
	t.eq(one.get_pixel(7, 10).a8, 0, "1: segmento f apagado")
	var eights := Fixtures.number_mask(88, 80, 40)
	for cx in [20, 60]:
		t.eq(eights.get_pixel(cx, 3).a8, 255, "88: segmento a do dígito em %d" % cx)
		t.eq(eights.get_pixel(cx, 20).a8, 255, "88: segmento g do dígito em %d" % cx)
	t.eq(Fixtures.number_mask(150, 20, 20).get_data(), Fixtures.number_mask(99, 20, 20).get_data(), "limitado a 0..99")


## Valores de referência calculados com Python (fórmula WCAG 2.x), não com
## este código.
func test_t08_contrast_reference_values(t) -> void:
	var cases := [
		["#FFFFFF", "#000000", 21.0], ["#777777", "#FFFFFF", 4.478], ["#F8F7F8", "#F2F2F2", 1.048],
		["#F10409", "#0E1726", 4.072], ["#F10409", "#F2F2F2", 3.94], ["#0198F6", "#7A7A7A", 1.395],
		["#EFEEED", "#7A7A7A", 3.704],
	]
	for c in cases:
		var r := Recolor.contrast_ratio(Color(c[0]), Color(c[1]))
		t.is_true(absf(r - c[2]) < 0.002, "%s × %s = %.3f (esperado %.3f)" % [c[0], c[1], r, c[2]])
	var cov := {"primary": 0.1, "secondary": 0.05}
	var bull := Recolor.symbol_contrast(Color("#F8F7F8"), Color("#F8F7F8"), false, Color("#F2F2F2"), cov)
	t.eq(bull["verdict"], "invisivel", "touro branco em fundo claro")
	var eagle_light := Recolor.symbol_contrast(Color("#F8F6F5"), Color("#F10409"), true, Color("#F2F2F2"), cov)
	t.eq([eagle_light["verdict"], eagle_light["weak"]], ["atencao", ["primary"]], "águia em fundo claro: branco some, vermelho fica")
	var eagle_dark := Recolor.symbol_contrast(Color("#F8F6F5"), Color("#F10409"), true, Color("#0E1726"), cov)
	t.eq(eagle_dark["verdict"], "ok", "águia em fundo escuro")
	var peaks := Recolor.symbol_contrast(Color("#EFEEED"), Color("#0198F6"), true, Color("#7A7A7A"), cov)
	t.eq([peaks["verdict"], peaks["weak"]], ["atencao", ["secondary"]], "picos em fundo médio: azul fraco")


func test_t09_over_composition(t) -> void:
	var base := Color(1, 1, 1, 1)
	t.is_true(_close(Recolor.over(base, Color(0, 0, 0, 0.5)), Color(0.5, 0.5, 0.5, 1), 1e-6), "preto 50% sobre branco")
	t.is_true(_close(Recolor.over(base, Color(1, 0, 0, 0)), base, 1e-6), "decalque transparente não muda nada")
	t.is_true(_close(Recolor.over(Color(0, 0, 0, 0), Color(0, 1, 0, 0.25)), Color(0, 1, 0, 0.25), 1e-6), "sobre transparente: cor e alfa do topo")


func test_t10_finish_parameters(t) -> void:
	var m := Recolor.finish("matte")
	var g := Recolor.finish("gloss")
	var k := Recolor.finish("metallic")
	t.is_true(m["roughness"] > k["roughness"] and k["roughness"] > g["roughness"], "rugosidade: fosco > metálico > brilhante")
	t.is_true(k["metallic"] > 0.5 and m["metallic"] == 0.0 and g["metallic"] == 0.0, "só o metálico é metálico")
	for f in Recolor.FINISHES:
		for key in ["metallic", "roughness", "specular"]:
			var v: float = Recolor.finish(f)[key]
			t.is_true(v >= 0.0 and v <= 1.0, "%s.%s em [0, 1]" % [f, key])


## Isolamento: nada de produção referencia o laboratório; ativos e evidências
## fora da importação; testes fora do PCK/APK pelos presets.
func test_t11_isolation_from_production(t) -> void:
	for dir in ["res://core", "res://ui", "res://simulation", "res://modules", "res://persistence", "res://data", "res://localization"]:
		t.eq(_grep_dir(dir, "vis_customization"), [], "nenhuma referência em %s" % dir)
	for sub in ["prod003", "prod004", "evidence"]:
		t.is_true(FileAccess.file_exists(LAB + sub + "/.gdignore"), ".gdignore em %s" % sub)
		t.eq(Array(DirAccess.get_files_at(LAB + sub)).filter(func(f: String) -> bool: return f.ends_with(".import")), [], "nenhum .import em %s" % sub)
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	t.eq(presets.count('exclude_filter="docs/*, tests/*, tools/*, .github/*"'), 2, "os dois presets excluem tests/*")


## PROD-004: proveniência, formato e convenção das máscaras RGB 1024; zonas.
func test_t12_prod004_livery_masks(t) -> void:
	var csv := FileAccess.get_file_as_string(Assets.PROD004_DIR + "PROVENIENCIA.csv").strip_edges().split("\n")
	t.eq(csv.size(), 1 + Assets.LIVERIES.size(), "cabeçalho + 3 máscaras")
	for line in csv.slice(1):
		var f := line.split(",")
		t.eq(FileAccess.get_sha256(Assets.PROD004_DIR + f[0]), f[3], "SHA-256 igual ao manifesto PROD-004: %s" % f[0])
	for i in Assets.LIVERIES.size():
		var m := Assets.load_rgba(Assets.livery_png(i))
		t.eq(m.get_size(), Vector2i(1024, 1024), "1024 px: %s" % Assets.LIVERIES[i]["id"])
		var bad := 0
		var cover := [0, 0, 0]
		for y in 1024:
			for x in 1024:
				var p := m.get_pixel(x, y)
				bad += int(absi(p.r8 + p.g8 + p.b8 - 255) > 1 or p.a8 != 255)
				cover[0] += int(p.r8 > 0)
				cover[1] += int(p.g8 > 0)
				cover[2] += int(p.b8 > 0)
		t.eq(bad, 0, "R+G+B = 255 (±1) e opaca: %s" % Assets.LIVERIES[i]["id"])
		t.is_true(cover[0] > 0 and cover[1] > 0 and cover[2] > 0, "as três cores presentes: %s" % Assets.LIVERIES[i]["id"])
	var r := Assets.zone_rect("top", "number")
	t.is_true(absf(r.x - 0.08) < 1e-6 and absf(r.y - 1.42 / 3.0) < 1e-6 and absf(r.z - 0.12) < 1e-6 and absf(r.w - 0.16 / 3.0) < 1e-6, "zona do número no topo em UV da textura")
	r = Assets.zone_rect("right", "team_symbol")
	t.is_true(absf(r.y - 2.12 / 3.0) < 1e-6 and absf(r.w - 0.30 / 3.0) < 1e-6, "zona do símbolo na lateral direita")


static func _grep_dir(dir: String, needle: String) -> Array:
	var hits: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return hits
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "tscn", "tres", "json", "gdshader"]:
			if FileAccess.get_file_as_string(dir.path_join(f)).contains(needle):
				hits.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		hits.append_array(_grep_dir(dir.path_join(d), needle))
	return hits
