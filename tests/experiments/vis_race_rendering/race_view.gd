extends Node3D
## VIS-LAB-003 — apresentação 3D dos carros (EXPERIMENTAL). Só LÊ o estado da
## simulação pelos snapshots do relógio e interpola; nunca escreve nela.
## Estratégias de desenho comparadas:
##   individual        — GLB modular carregado por carro, materiais próprios por carro
##   compartilhado     — malha mesclada, 3 materiais compartilhados, dados por instance uniform
##   compartilhado_lod — o mesmo, com LODs gerados (seleção automática do Godot)
##   multimesh         — um MultiMesh por categoria: 3 chamadas para todos os carros
##   multimesh_lod     — dois MultiMesh (LOD0 e LOD1), carros redistribuídos por quadro
##                       conforme o tamanho na tela (lod_px)

const Assets := preload("res://tests/experiments/vis_race_rendering/race_assets.gd")
const RaceTrack := preload("res://tests/experiments/vis_race_rendering/race_track.gd")
const RaceClock := preload("res://tests/experiments/vis_race_rendering/race_clock.gd")

const STRATEGIES: Array[String] = ["individual", "compartilhado", "compartilhado_lod", "multimesh", "multimesh_lod"]
const Y_CAR := 0.03  # carro apoiado sobre o asfalto
const LOD_TINT := Color(1.0, 0.45, 0.45)

var track: RaceTrack
var category := ""
var strategy := ""
var count := 0
var data: Array[Vector4] = []
var lod_px := 40.0  # comprimento do carro na tela (px) abaixo do qual entra o LOD1
var car_length := 5.0
var node_xf := Transform3D.IDENTITY
var tris := {}  # {lod0, lod1}
var setup_ms := 0.0
var update_us := 0.0  # custo do último update (CPU, GDScript)
var near_count := 0

var _cars: Array[Node3D] = []
var _mm_near: MultiMeshInstance3D
var _mm_far: MultiMeshInstance3D
var _blob: MultiMeshInstance3D
var _materials: Array[ShaderMaterial] = []
var _far_materials: Array[ShaderMaterial] = []


func setup(p_track: RaceTrack, p_category: String, p_count: int, p_strategy: String, textures: Dictionary,
		blob_shadows := false) -> void:
	var t0 := Time.get_ticks_usec()
	track = p_track
	category = p_category
	count = p_count
	strategy = p_strategy
	data = Assets.car_data(count)
	var info := Assets.category_mesh(category)
	node_xf = info["node_transform"]
	car_length = info["length_m"]
	var rects := Assets.decal_rects(info["frame"])
	var base: ArrayMesh = info["mesh"]
	tris = {"lod0": Assets.mesh_tris(base), "lod1": 0}
	match strategy:
		"individual":
			_setup_individual(textures, rects)
		"compartilhado", "compartilhado_lod":
			var lv := Assets.make_material(textures, rects, Assets.DS_INSTANCE_UNIFORM, true)
			var ac := Assets.make_material(textures, rects, Assets.DS_INSTANCE_UNIFORM, false)
			_materials.assign([lv, ac])
			var mesh := base
			if strategy == "compartilhado_lod":
				var lods := Assets.build_lods(base)
				mesh = lods["auto"]
				tris["lod1"] = lods["tris1"]
			mesh = Assets.with_materials(mesh, lv, ac)
			for i in count:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.set_instance_shader_parameter("car_data", data[i])
				add_child(mi)
				_cars.append(mi)
		"multimesh", "multimesh_lod":
			var lv := Assets.make_material(textures, rects, Assets.DS_MULTIMESH, true)
			var ac := Assets.make_material(textures, rects, Assets.DS_MULTIMESH, false)
			_materials.assign([lv, ac])
			_mm_near = _make_mm(Assets.with_materials(base, lv, ac))
			if strategy == "multimesh_lod":
				var lods := Assets.build_lods(base)
				tris["lod1"] = lods["tris1"]
				var lv1 := lv.duplicate() as ShaderMaterial
				var ac1 := ac.duplicate() as ShaderMaterial
				_far_materials.assign([lv1, ac1])
				_mm_far = _make_mm(Assets.with_materials(lods["lod1"], lv1, ac1))
			else:
				for i in count:
					_mm_near.multimesh.set_instance_custom_data(i, _custom(data[i]))
		_:
			push_error("estratégia desconhecida: " + strategy)
	if blob_shadows:
		_setup_blobs(info["mesh"].get_aabb())
	setup_ms = (Time.get_ticks_usec() - t0) / 1000.0


func _setup_individual(textures: Dictionary, rects: Dictionary) -> void:
	for i in count:
		var res := Assets.load_glb(Assets.glb_path(category, "modular"))
		var root: Node3D = res["root"]
		var lv := Assets.make_material(textures, rects, Assets.DS_MATERIAL, true)
		var ac := Assets.make_material(textures, rects, Assets.DS_MATERIAL, false)
		lv.set_shader_parameter("car_data_mat", data[i])
		ac.set_shader_parameter("car_data_mat", data[i])
		_materials.append_array([lv, ac])
		for mi in Assets.mesh_instances(root):
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				var name := m.resource_name if m != null else ""
				if name == "car_livery":
					mi.set_surface_override_material(s, lv)
				elif name == "car_accent":
					mi.set_surface_override_material(s, ac)
		add_child(root)
		_cars.append(root)


func _make_mm(mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	return mmi


## INSTANCE_CUSTOM: (pintura, número, símbolo, linha da paleta).
static func _custom(d: Vector4) -> Color:
	return Color(d.x, d.y, d.z, d.w)


## Sombra falsa: um quadrado com gradiente radial sob cada carro, num MultiMesh
## (1 chamada de desenho, sem mapa de sombras).
func _setup_blobs(aabb: AABB) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = tex
	var quad := PlaneMesh.new()
	quad.size = Vector2(aabb.size.x * 1.25, aabb.size.z * 1.1)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = count
	_blob = MultiMeshInstance3D.new()
	_blob.multimesh = mm
	_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blob)


func set_shadow_casting(on: bool) -> void:
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in _cars:
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = mode
		else:
			for mi in Assets.mesh_instances(c):
				mi.cast_shadow = mode
	for mm in [_mm_near, _mm_far]:
		if mm != null:
			mm.cast_shadow = mode


## 0 = normal; 1 = cor 1 sem luz (verificação); 2 = LOD1 tingido de vermelho.
func set_debug(mode: int) -> void:
	for m in _materials:
		m.set_shader_parameter("debug_mode", 1 if mode == 1 else 0)
	for m in _far_materials:
		m.set_shader_parameter("debug_mode", mode)
		m.set_shader_parameter("lod_tint", LOD_TINT)


## Transform do carro i no quadro atual (estado interpolado).
func car_transform(clock: RaceClock, i: int) -> Transform3D:
	var st := clock.render_state(i)
	return track.transform_at(st.x, st.y, Y_CAR) * node_xf


## Atualiza os carros. camera e viewport_h só são usados pelo LOD manual.
func update_cars(clock: RaceClock, camera: Camera3D, viewport_h: float) -> void:
	var t0 := Time.get_ticks_usec()
	match strategy:
		"individual", "compartilhado", "compartilhado_lod":
			for i in count:
				_cars[i].transform = car_transform(clock, i)
		"multimesh":
			var mm := _mm_near.multimesh
			for i in count:
				mm.set_instance_transform(i, car_transform(clock, i))
		"multimesh_lod":
			_update_lod(clock, camera, viewport_h)
	if _blob != null:
		for i in count:
			var xf := car_transform(clock, i)
			xf.origin.y = Y_CAR + 0.02
			_blob.multimesh.set_instance_transform(i, Transform3D(xf.basis, xf.origin))
	update_us = Time.get_ticks_usec() - t0


## Comprimento do carro na tela, em pixels (perspectiva ou ortogonal).
func screen_length_px(camera: Camera3D, pos: Vector3, viewport_h: float) -> float:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return car_length / camera.size * viewport_h
	var dist := maxf(camera.global_position.distance_to(pos), 0.01)
	return car_length / (2.0 * dist * tan(deg_to_rad(camera.fov) / 2.0)) * viewport_h


func _update_lod(clock: RaceClock, camera: Camera3D, viewport_h: float) -> void:
	var near := _mm_near.multimesh
	var far := _mm_far.multimesh
	var n_near := 0
	var n_far := 0
	for i in count:
		var xf := car_transform(clock, i)
		if screen_length_px(camera, xf.origin, viewport_h) >= lod_px:
			near.set_instance_transform(n_near, xf)
			near.set_instance_custom_data(n_near, _custom(data[i]))
			n_near += 1
		else:
			far.set_instance_transform(n_far, xf)
			far.set_instance_custom_data(n_far, _custom(data[i]))
			n_far += 1
	near.visible_instance_count = n_near
	far.visible_instance_count = n_far
	near_count = n_near


## Posições atuais (para câmeras e verificações).
func positions(clock: RaceClock) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in count:
		out.append(car_transform(clock, i).origin)
	return out
