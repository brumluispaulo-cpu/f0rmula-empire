extends RefCounted
## TEC-002.1 — informações técnicas do aparelho para o diagnóstico (só na prévia).
## Lista FECHADA de campos técnicos. Nunca incluídos: OS.get_unique_id(),
## números de série, contas, nome do aparelho dado pelo usuário, caminhos,
## variáveis de ambiente, argumentos de linha de comando, rede ou localização.
## O idioma registrado é só o código da língua (ex.: "pt").

const ALLOWED_KEYS: Array[String] = ["sistema", "versao_sistema", "modelo", "processador", "nucleos", "memoria_fisica_mb",
		"memoria_disponivel_mb", "tela_px", "janela_px", "area_segura_px", "dpi", "escala", "taxa_atualizacao_hz",
		"orientacao", "renderizador", "gpu", "gpu_fabricante", "api_grafica", "idioma", "godot", "build_debug",
		"versao_projeto", "previa", "inicializacao_ms"]


static func collect() -> Dictionary:
	var mem := OS.get_memory_info()
	var safe := DisplayServer.get_display_safe_area()
	var info := {
		"sistema": OS.get_name(),
		"versao_sistema": OS.get_version(),
		"modelo": OS.get_model_name(),
		"processador": OS.get_processor_name(),
		"nucleos": OS.get_processor_count(),
		"memoria_fisica_mb": int(mem.get("physical", -1) / 1048576) if mem.get("physical", -1) > 0 else -1,
		"memoria_disponivel_mb": int(mem.get("available", -1) / 1048576) if mem.get("available", -1) > 0 else -1,
		"tela_px": _v(DisplayServer.screen_get_size()),
		"janela_px": _v(DisplayServer.window_get_size()),
		"area_segura_px": [safe.position.x, safe.position.y, safe.size.x, safe.size.y],
		"dpi": DisplayServer.screen_get_dpi(),
		"escala": DisplayServer.screen_get_scale(),
		"taxa_atualizacao_hz": snappedf(DisplayServer.screen_get_refresh_rate(), 0.01),
		"orientacao": DisplayServer.screen_get_orientation(),
		"renderizador": str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method")),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_fabricante": RenderingServer.get_video_adapter_vendor(),
		"api_grafica": RenderingServer.get_video_adapter_api_version(),
		"idioma": OS.get_locale_language(),
		"godot": Engine.get_version_info().get("string", ""),
		"build_debug": OS.is_debug_build(),
		"versao_projeto": str(ProjectSettings.get_setting("application/config/version")),
		"previa": "TEC-002.1",
		"inicializacao_ms": Time.get_ticks_msec(),
	}
	return info


static func _v(v: Vector2i) -> Array:
	return [v.x, v.y]
