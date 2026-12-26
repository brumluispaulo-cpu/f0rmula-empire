extends SceneTree
## Banco isolado para importação, capturas e custo em 24 carros.

const SHADER := preload("res://pintura.gdshader")
const LAB := "res://tests/experiments/vis_car_models/"
const CATEGORIES := ["bronze", "silver", "gold"]
const VARIANTS := ["merged", "modular"]
const PAINT := "car_livery"
const BAND_NAMES := ["left", "top", "right"]
const UNIFORMS := {
	"number": "number", "team_symbol": "symbol", "sponsor_main": "sponsor",
	"sponsor_nose": "sponsor_nose",
}

var _zones: Dictionary
var _textures: Dictionary
var _stage: Node3D
var _camera: Camera3D
var _output: String
var _mode: String


func _initialize() -> void:
	call_deferred("_run")


func _texture(path: String) -> ImageTexture:
	var image := Image.load_from_file(path)
	assert(image != null and not image.is_empty(), path)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _model(category: String, variant: String, corrected: bool) -> Node3D:
	var template := "res://glb/empire_%s_corr_%s.glb" if corrected else LAB + "glb/empire_%s_lab_%s.glb"
	var path := template % [category, variant]
	var state := GLTFState.new()
	var document := GLTFDocument.new()
	var result := document.append_from_file(path, state)
	assert(result == OK, path)
	return document.generate_scene(state) as Node3D


func _material(category: String, corrected: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("continuity_on", corrected)
	mat.set_shader_parameter("mask_rgb", _textures["mask_fixed" if corrected else "mask_original"])
	mat.set_shader_parameter("decal_number", _textures["number_fixed" if corrected else "number"])
	mat.set_shader_parameter("decal_symbol", _textures["symbol_fixed" if corrected else "symbol"])
	mat.set_shader_parameter("decal_sponsor", _textures["sponsor"])
	mat.set_shader_parameter("decals_on", true)
	mat.set_shader_parameter("color_1", Color("#192847"))
	mat.set_shader_parameter("color_2", Color("#e1ad45"))
	mat.set_shader_parameter("color_3", Color("#ece9db"))
	for band: int in range(BAND_NAMES.size()):
		var band_name: String = BAND_NAMES[band]
		var records: Dictionary = _zones[category][band_name]
		for key: String in records:
			var r: Array = records[key]["copia" if corrected else "antes"]
			var parameter: String = UNIFORMS[key] + "_" + band_name
			mat.set_shader_parameter(parameter, Vector4(r[0], (band + r[1]) / 3.0, r[2], (band + r[3]) / 3.0))
	return mat


func _install_mat(model: Node3D, mat: ShaderMaterial, corrected: bool) -> int:
	var vertices := 0
	for child: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		for i: int in range(mesh_node.mesh.get_surface_count()):
			if mesh_node.mesh.surface_get_material(i).resource_name != PAINT:
				continue
			var arrays: Array = mesh_node.mesh.surface_get_arrays(i)
			vertices += arrays[Mesh.ARRAY_VERTEX].size()
			if corrected:
				assert(arrays[Mesh.ARRAY_TEX_UV2].size() == arrays[Mesh.ARRAY_VERTEX].size())
				assert(arrays[Mesh.ARRAY_COLOR].size() == arrays[Mesh.ARRAY_VERTEX].size())
			mesh_node.set_surface_override_material(i, mat)
	assert(vertices > 0)
	return vertices


func _clear() -> void:
	for child: Node in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()


func _warm(frames: int) -> void:
	for i: int in range(frames):
		await process_frame
		await RenderingServer.frame_post_draw


func _capture() -> void:
	_camera.size = 5.8
	for category: String in CATEGORIES:
		for corrected: bool in [false, true]:
			_clear()
			var model := _model(category, "merged", corrected)
			_stage.add_child(model)
			_install_mat(model, _material(category, corrected), corrected)
			var label := "depois" if corrected else "antes"
			for side: int in [-1, 1]:
				_camera.look_at_from_position(Vector3(side * 6.0, 3.0, 3.1), Vector3(0, .36, 0))
				await _warm(4)
				var image := root.get_texture().get_image()
				var path := "%s/%s_%s_%s.png" % [_output, category, side, label]
				assert(image.save_png(path) == OK, path)


func _bench() -> void:
	_camera.size = 30.0
	_camera.look_at_from_position(Vector3(16.0, 26.0, 19.0), Vector3.ZERO)
	for variant: String in VARIANTS:
		for corrected: bool in [false, true]:
			if _mode in ["antes", "depois"] and corrected != (_mode == "depois"):
				continue
			_clear()
			var model := _model("gold", variant, corrected)
			var mat := _material("gold", corrected)
			_stage.add_child(model)
			var paint_vertices := _install_mat(model, mat, corrected)
			for i: int in range(1, 24):
				var clone := model.duplicate() as Node3D
				_stage.add_child(clone)
			for i: int in range(_stage.get_child_count()):
				(_stage.get_child(i) as Node3D).position = Vector3((i % 6 - 2.5) * 3.1, 0, (floori(i / 6.0) - 1.5) * 5.15)
			await _warm(10)
			var samples: Array[float] = []
			var calls := 0
			for i: int in range(35):
				var start := Time.get_ticks_usec()
				await _warm(1)
				samples.append((Time.get_ticks_usec() - start) / 1000.0)
				calls = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			samples.sort()
			print(JSON.stringify({"modo": "depois" if corrected else "antes", "variante": variant,
				"carros": 24, "draw_calls": calls, "verts_pintura_por_carro": paint_vertices,
				"mediana_ms": samples[17], "p95_ms": samples[33],
				"texturas_motor_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
				"buffers_motor_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)}))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_mode = args[0] if not args.is_empty() else "capturas"
	_output = args[1] if args.size() > 1 else "/tmp"
	_zones = JSON.parse_string(FileAccess.get_file_as_string("res://zonas.json"))
	_textures = {"sponsor": _texture(LAB + "decals/decal_sponsor_generic.png")}
	if _mode != "depois":
		_textures["mask_original"] = _texture("res://original.png")
		_textures["number"] = _texture(LAB + "decals/decal_number_07.png")
		_textures["symbol"] = _texture("res://artwork/prod_003_team_symbols/png_256/team_symbol_01_lion_256.png")
	if _mode != "antes":
		_textures["mask_fixed"] = _texture("res://masks/livery_06_horizon_mask_rgb_1024.png")
		_textures["number_fixed"] = _texture("res://decals/number_contornos.png")
		_textures["symbol_fixed"] = _texture("res://decals/team_symbol_contornos.png")
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var scene := Node3D.new()
	root.add_child(scene)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#303640")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#eeeef5")
	world.environment.ambient_light_energy = .72
	scene.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-57, -35, 0)
	light.light_energy = 1.1
	scene.add_child(light)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	scene.add_child(_camera)
	_stage = Node3D.new()
	scene.add_child(_stage)
	for category: String in CATEGORIES:
		for variant: String in VARIANTS:
			var original := _model(category, variant, false)
			var corrected := _model(category, variant, true)
			var a := _install_mat(original, null, false)
			var b := _install_mat(corrected, null, true)
			assert(b >= a)
			print("importacao ", category, " ", variant, " vertices_pintura=", a, "->", b)
			original.free()
			corrected.free()
	if _mode == "capturas":
		await _capture()
	else:
		await _bench()
	quit()
