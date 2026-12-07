extends RefCounted

const Geometry := preload("res://tests/experiments/circuit_designer/circuit_geometry.gd")
const Fixtures := preload("res://tests/experiments/circuit_designer/circuit_fixtures.gd")
const Result := preload("res://core/contracts/result.gd")
const Context := preload("res://tests/support/test_context.gd")


func test_distance_position_and_orientation(t: Context) -> void:
	# Retângulo sintético com simetria de meia volta e pista suave.
	var document := {
		"schemaVersion": 1, "kind": "lab002-circuit", "name": "Retângulo",
		"loop_m": [[0, 0], [100, 0], [100, 60], [0, 60], [0, 0]],
		"sector_ends_mm": [],
		"pit": {"entry_control": 0, "exit_control": 1, "waypoints_m": [[30, 18], [70, 18]]},
	}
	var built := Geometry.build(document, 32, true)
	t.ok(built, "pista simétrica")
	if not built.is_ok:
		return
	var geometry: Geometry = built.value
	var start := geometry.pose_at(0)
	t.eq(Vector2(start.x, start.y), Vector2.ZERO, "linha no primeiro ponto")
	t.is_true(absf(angle_difference(start.z, -PI / 4.0)) < 0.00001, "orientação na direção do percurso")
	@warning_ignore("integer_division")
	var half := geometry.pose_at(geometry.length_mm() / 2)
	t.is_true(Vector2(half.x, half.y).distance_to(Vector2(100, 60)) < 0.002, "posição simétrica a meia volta")
	t.is_true(absf(angle_difference(start.z + PI, half.z)) < 0.001, "tangente oposta a meia volta")


func test_five_sector_crossings_and_lap_seam(t: Context) -> void:
	for i in range(Fixtures.IDS.size()):
		var track: Geometry = Fixtures.make(i, Fixtures.DEFAULT_SEED).value
		var ends := track.sector_ends_mm()
		var length := track.length_mm()
		t.eq(ends.size(), 5, "cinco setores")
		for sector in range(5):
			var end := ends[sector]
			t.eq(track.sector_at(end - 1), sector + 1, "1 mm antes")
			t.eq(track.sector_at(end), (sector + 1) % 5 + 1, "limite exato")
			t.eq(track.sector_at(length + end + 1), (sector + 1) % 5 + 1, "após cruzamento na segunda volta")
		var start := track.pose_at(0)
		var before := track.pose_at(length - 1)
		var after := track.pose_at(length + 1)
		t.eq(track.pose_at(length * 300), start, "linha coincide após 300 voltas")
		t.eq(track.pose_at(-1), before, "distância negativa envolve a volta")
		t.is_true(Vector2(before.x, before.y).distance_to(Vector2(after.x, after.y)) < 0.004,
			"continuidade espacial através da linha")
		t.is_true(absf(angle_difference(before.z, after.z)) < 0.001, "continuidade angular através da linha")


func test_import_export_and_generation(t: Context) -> void:
	for i in range(Fixtures.IDS.size()):
		var fixture: Geometry = Fixtures.make(i, Fixtures.DEFAULT_SEED).value
		var repeat: Geometry = Fixtures.make(i, Fixtures.DEFAULT_SEED).value
		var another: Geometry = Fixtures.make(i, Fixtures.DEFAULT_SEED + 1).value
		t.eq(fixture.json_text(), repeat.json_text(), "mesma semente gera bytes iguais")
		t.is_true(fixture.controls() != another.controls(), "outra semente muda os controles")
		var snapshot := fixture.document()
		snapshot["sector_ends_mm"][0] = str(int(snapshot["sector_ends_mm"][0]) + 123)
		var edited: Geometry = Geometry.build(snapshot).value
		var parsed := Geometry.parse(edited.json_text())
		t.ok(parsed, "parse do exportado")
		var restored: Geometry = Geometry.build(parsed.value).value
		t.eq(edited.json_text(), restored.json_text(), "round-trip canônico, inclusive setor não uniforme")
		t.eq(edited.pit_line(), restored.pit_line(), "round-trip dos boxes")
		var path: String = "res://tests/experiments/circuit_designer/circuits/" + Fixtures.IDS[i] + ".json"
		var disk := Geometry.load_json(path)
		t.ok(disk, "JSON do fixture em disco")
		var loaded: Geometry = Geometry.build(disk.value).value
		t.eq(loaded.json_text(), fixture.json_text(), "JSON em disco coincide com geração")
	t.fails(Fixtures.make(0, 0), Result.INVALID_ARGUMENT, "semente inválida")


func test_32_poses_and_density_accuracy(t: Context) -> void:
	for i in range(Fixtures.IDS.size()):
		var reference: Geometry = Fixtures.make(i, Fixtures.DEFAULT_SEED, 128).value
		var fine := reference.sampled_length_m(2048)
		t.is_true(absf(fine - reference.length_mm() / 1000.0) < 0.10, "referência a 128 amostras a menos de 10 cm da malha fina")
		var previous_error := INF
		for density in Geometry.DENSITIES:
			var track: Geometry = Geometry.build(reference.document(), density).value
			t.eq(track.length_mm(), reference.length_mm(), "comprimento lógico independente da densidade")
			t.eq(track.sector_ends_mm(), reference.sector_ends_mm(), "cinco limites invariantes")
			var error := absf(fine - track.sampled_length_m(density))
			t.is_true(error <= previous_error + 0.001, "comprimento da malha converge")
			previous_error = error
			var points: Dictionary = {}
			for car in range(32):
				@warning_ignore("integer_division")
				var distance := track.length_mm() * car / 32
				var pose := track.pose_at(distance)
				var expected := reference.pose_at(distance)
				t.is_true(pose.is_finite(), "posição e orientação finitas")
				t.is_true(Vector2(pose.x, pose.y).distance_to(Vector2(expected.x, expected.y)) < 3.0,
					"erro de posição abaixo de 3 m nos fixtures")
				t.eq(track.pose_at(distance + track.length_mm()), pose, "posição independe da volta")
				points[Vector2(pose.x, pose.y)] = true
			t.eq(points.size(), 32, "32 posições simultâneas distintas")


func test_rejects_invalid_loops_and_coordinates(t: Context) -> void:
	var track: Geometry = Fixtures.make(0, Fixtures.DEFAULT_SEED).value
	var document := track.document()
	document["loop_m"].pop_back()
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "traçado aberto")
	document = track.document()
	document["loop_m"][1] = document["loop_m"][0]
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "controles consecutivos iguais")
	document["loop_m"] = [[0, 0], [0, 0], [0, 0], [0, 0], [0, 0]]
	t.fails(Geometry.build(document, 32, true), Result.INVALID_ARGUMENT, "comprimento zero")
	document["loop_m"] = [[0, 0], [300, 300], [0, 300], [300, 0], [0, 0]]
	t.fails(Geometry.build(document, 32, true), Result.INVALID_ARGUMENT, "oito auto-intersectante")
	for invalid in [INF, NAN, 100_001, "10"]:
		document = track.document()
		document["loop_m"][1][0] = invalid
		t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "coordenada inválida")
	t.fails(Geometry.build(track.document(), 13), Result.INVALID_ARGUMENT, "densidade não suportada")


func test_rejects_invalid_sectors_pits_and_files(t: Context) -> void:
	var track: Geometry = Fixtures.make(0, Fixtures.DEFAULT_SEED).value
	var document := track.document()
	document.erase("sector_ends_mm")
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "setores ausentes")
	document = track.document()
	document["sector_ends_mm"].pop_back()
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "quatro limites")
	for invalid in ["0", "99999999999", "01", 123]:
		document = track.document()
		document["sector_ends_mm"][0] = invalid
		t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "setor fora da extensão ou tipo")
	document = track.document()
	document["sector_ends_mm"][2] = document["sector_ends_mm"][1]
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "limite repetido")
	document["sector_ends_mm"][2] = document["sector_ends_mm"][0]
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "sobreposição e ordem invertida")
	document = track.document()
	document["sector_ends_mm"][4] = str(track.length_mm() - 1)
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "fim fora da chegada")
	document = track.document()
	document["pit"]["exit_control"] = document["pit"]["entry_control"]
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "âncoras coincidentes")
	document = track.document()
	document["pit"]["entry_control"] = 999
	t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "âncora fora do traçado")
	for points in [[], [[0, -700], [0, 700]], [[100, -190], [-100, -110], [-100, -190], [100, -110]]]:
		document = track.document()
		document["pit"]["waypoints_m"] = points
		t.fails(Geometry.build(document), Result.INVALID_ARGUMENT, "boxes ausentes, cruzando pista ou cruzados")
	document = track.document()
	document["schemaVersion"] = 2
	t.fails(Geometry.build(document), Result.NOT_IMPLEMENTED, "versão desconhecida")
	t.fails(Geometry.parse("{\"kind\":"), Result.INVALID_ARGUMENT, "JSON truncado")
	t.fails(Geometry.parse("null"), Result.INVALID_ARGUMENT, "raiz não é objeto")
	t.fails(Geometry.parse(" ".repeat(Geometry.MAX_JSON_BYTES + 1)), Result.INVALID_ARGUMENT, "arquivo excede limite")
	t.fails(Geometry.load_json("res://nao_existe_lab002.json"), Result.NOT_FOUND, "arquivo ausente")


func test_json_syntax_and_decimal_geometry(t: Context) -> void:
	var invalid := [
		'{"name":1,"name":2}',
		'{"name":1,"n\\u0061me":2}',
		'{"pit":{"é":1,"\\u00e9":2}}',
		'{"a":[{"x":1,"x":2}]}',
		'{"x":1,}',
		'{"x":[1,]}',
		'{"x":1}garbage',
		'{"x":1} {"x":2}',
		'{"x":[1',
		'{"x":01}',
		'{"x":1.}',
		'{"x":"a\\q"}',
	]
	for source in invalid:
		t.fails(Geometry.parse(source), Result.INVALID_ARGUMENT, source)
	t.fails(Geometry.parse('{"x":"' + String.chr(9) + '"}'), Result.INVALID_ARGUMENT, "controle sem escape")
	t.fails(Geometry.parse('{"x":' + '['.repeat(40) + '0' + ']'.repeat(40) + '}'),
		Result.INVALID_ARGUMENT, "aninhamento excessivo")

	var parsed := Geometry.parse('{"value":-1.25e+1,"a":{"x":1},"b":{"x":2},"n":"açúcar 😀"}')
	t.ok(parsed, "expoente, Unicode e mesma chave em objetos distintos")
	if parsed.is_ok:
		t.eq(parsed.value["value"], -12.5, "preserva parte decimal e expoente")
	var original: Geometry = Fixtures.make(0, Fixtures.DEFAULT_SEED).value
	var document := original.document()
	document["loop_m"][1][0] += 0.25
	var modified := Geometry.build(document, 32, true)
	t.ok(modified, "constrói geometria com ponto fracionário")
	if modified.is_ok:
		var decoded := Geometry.parse(modified.value.json_text())
		t.ok(decoded, "JSON de geometria fracionária")
		if decoded.is_ok:
			t.eq(decoded.value["loop_m"][1][0], document["loop_m"][1][0], "round-trip fracionário")
			t.ok(Geometry.build(decoded.value), "reimporta geometria fracionária")
