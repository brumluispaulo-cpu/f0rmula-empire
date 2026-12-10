extends RefCounted
## VIS-LAB-003 — iluminação, presets gráficos EXPERIMENTAIS e câmeras.
## Os presets "android_*" são hipóteses para medir em aparelho, não configuração
## aprovada do jogo. Tudo é aplicado em tempo de execução a um Viewport; nada
## muda o project.godot.

const RaceTrack := preload("res://tests/experiments/vis_race_rendering/race_track.gd")

## shadow: 0 = sem sombra dinâmica; senão o tamanho do atlas direcional.
## splits: 1 = ortogonal, 2 ou 4 = PSSM. blob = sombra falsa sob cada carro.
## mask/symbol = resolução das máscaras PROD-004 e dos símbolos carregados.
## lod_px = comprimento na tela abaixo do qual o carro usa o LOD1 (multimesh_lod).
const PRESETS := {
	"android_baixo": {"scale": 0.67, "msaa": 0, "shadow": 0, "splits": 1, "shadow_dist": 0.0, "blob": true,
		"sky": false, "mask": 512, "symbol": 128, "lod_px": 60.0, "fps": 30},
	"android_medio": {"scale": 0.85, "msaa": 2, "shadow": 1024, "splits": 1, "shadow_dist": 140.0, "blob": false,
		"sky": false, "mask": 512, "symbol": 128, "lod_px": 40.0, "fps": 30},
	"android_alto": {"scale": 1.0, "msaa": 4, "shadow": 2048, "splits": 2, "shadow_dist": 260.0, "blob": false,
		"sky": true, "mask": 1024, "symbol": 256, "lod_px": 24.0, "fps": 60},
	"referencia": {"scale": 1.0, "msaa": 4, "shadow": 4096, "splits": 4, "shadow_dist": 400.0, "blob": false,
		"sky": true, "mask": 1024, "symbol": 256, "lod_px": 0.0, "fps": 0},
}
const PRESET_ORDER: Array[String] = ["android_baixo", "android_medio", "android_alto", "referencia"]
const CAMERAS: Array[String] = ["visao_geral", "superior_setor", "tv_alta", "isometrica", "perseguicao"]
const SKY_TOP := Color(0.30, 0.45, 0.70)
const SKY_HORIZON := Color(0.72, 0.80, 0.88)
const FLAT_BG := Color(0.55, 0.65, 0.78)


## Cria ambiente e sol dentro de `parent`. Devolve {env: WorldEnvironment, sun}.
static func make_lighting(parent: Node) -> Dictionary:
	var env := Environment.new()
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.1
	parent.add_child(sun)
	return {"env": we, "sun": sun}


## Cópia editável de um preset (os presets são constantes).
static func preset(name: String, overrides := {}) -> Dictionary:
	var p: Dictionary = (PRESETS[name] as Dictionary).duplicate()
	p.merge(overrides, true)
	return p


static func apply_preset(p: Dictionary, vp: Viewport, lighting: Dictionary) -> void:
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = p["scale"]
	vp.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}[p["msaa"]]
	var sun: DirectionalLight3D = lighting["sun"]
	sun.shadow_enabled = p["shadow"] > 0
	if p["shadow"] > 0:
		RenderingServer.directional_shadow_atlas_set_size(p["shadow"], true)
		sun.directional_shadow_mode = {1: DirectionalLight3D.SHADOW_ORTHOGONAL,
			2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS}[p["splits"]]
		sun.directional_shadow_max_distance = p["shadow_dist"]
	var env: Environment = (lighting["env"] as WorldEnvironment).environment
	if p["sky"]:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = SKY_TOP
		sky_mat.sky_horizon_color = SKY_HORIZON
		sky_mat.ground_horizon_color = SKY_HORIZON
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = FLAT_BG
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = SKY_HORIZON
		env.ambient_light_energy = 0.55
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED


## Posiciona a câmera. focus = posição do carro em foco, focus_dir = direção dele.
static func place_camera(cam: Camera3D, mode: String, track: RaceTrack, focus: Vector3, focus_dir: Vector3,
		aspect: float) -> void:
	match mode:
		"visao_geral":
			var r := track.bounds()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.keep_aspect = Camera3D.KEEP_HEIGHT
			cam.size = maxf(r.size.y, r.size.x / aspect) * 1.04
			var c := r.get_center()
			cam.near = 1.0
			cam.far = 2000.0
			cam.look_at_from_position(Vector3(c.x, 800.0, c.y), Vector3(c.x, 0.0, c.y), Vector3.FORWARD)
		"superior_setor":
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.keep_aspect = Camera3D.KEEP_HEIGHT
			cam.size = 120.0
			cam.near = 1.0
			cam.far = 2000.0
			cam.look_at_from_position(focus + Vector3(0, 600.0, 0), focus, Vector3.FORWARD)
		"tv_alta":
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 38.0
			cam.near = 0.5
			cam.far = 2500.0
			var back := -focus_dir * 70.0 + Vector3(0, 58.0, 0) + Vector3.UP.cross(focus_dir) * 38.0
			cam.look_at_from_position(focus + back, focus + focus_dir * 25.0, Vector3.UP)
		"isometrica":
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.keep_aspect = Camera3D.KEEP_HEIGHT
			cam.size = 110.0
			cam.near = 1.0
			cam.far = 3000.0
			cam.look_at_from_position(focus + Vector3(1.0, 1.15, 1.0).normalized() * 600.0, focus, Vector3.UP)
		"perseguicao":
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = 60.0
			cam.near = 0.2
			cam.far = 1500.0
			cam.look_at_from_position(focus - focus_dir * 11.0 + Vector3(0, 3.6, 0),
				focus + focus_dir * 8.0 + Vector3(0, 0.8, 0), Vector3.UP)
