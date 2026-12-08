extends RefCounted
## TEC-002.1 — informações técnicas do aparelho para o diagnóstico (só na prévia).
## Lista FECHADA de campos técnicos. Nunca incluídos: OS.get_unique_id(),
## números de série, contas, nome do aparelho dado pelo usuário, caminhos,
## variáveis de ambiente, argumentos de linha de comando, rede ou localização.
## O idioma registrado é só o código da língua (ex.: "pt").

const ALLOWED_KEYS: Array[String] = ["sistema", "versao_sistema", "modelo", "processador", "nucleos", "memoria_fisica_mb",
		"memoria_disponivel_mb", "tela_px", "janela_px", "area_segura_px", "dpi", "escala", "taxa_atualizacao_hz",
		"orientacao", "renderizador", "gpu", "gpu_fabricante", "api_grafica", "idioma", "godot", "build_debug",
		"versao_projeto", "previa", "inicializacao_ms", "compilacao"]
## Metadados gravados pela ferramenta de build SÓ na cópia compilada (perfil
## tec002-preview): versão efetiva do APK e fonte. Nunca existem no repositório.
const BUILD_META_PATH := "res://preview/tec002_dev006/diagnostics/build_meta.json"
const BUILD_META_KEYS := {"perfil": "^[a-z0-9-]{1,40}$", "pacote": "^[a-z0-9_.]{1,80}$",
		"versao_nome": "^[A-Za-z0-9._-]{1,40}$", "versao_codigo": "^[0-9]{1,9}$", "commit": "^([0-9a-f]{40}|desconhecido)$",
		"arvore": "^(limpa|suja)$", "fonte_manifesto_sha256": "^[0-9a-f]{64}$"}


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
		"compilacao": build_meta(),
		"inicializacao_ms": Time.get_ticks_msec(),
	}
	return info


static func _v(v: Vector2i) -> Array:
	return [v.x, v.y]


## Versão efetiva e fonte da compilação, validadas campo a campo. Sem o
## arquivo (execução no editor ou build sem metadados): {"disponivel": false}.
static func build_meta(path: String = BUILD_META_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"disponivel": false}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"disponivel": false, "motivo": "ilegível"}
	var out := {"disponivel": true}
	for k: String in BUILD_META_KEYS:
		var v := str((json.data as Dictionary).get(k, "")).trim_suffix(".0")
		out[k] = v if RegEx.create_from_string(BUILD_META_KEYS[k]).search(v) != null else "[inválido]"
	return out


## Memória do processo (RAM residente atual e pico), lida de /proc/self/status
## (Linux e Android). Diferente da memória estática do Godot. -1 se indisponível.
static func process_memory_mb() -> Dictionary:
	var out := {"rss_mb": -1.0, "pico_mb": -1.0}
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line := f.get_line()
		for pair in [["VmRSS:", "rss_mb"], ["VmHWM:", "pico_mb"]]:
			if line.begins_with(pair[0]):
				var kb := line.trim_prefix(pair[0]).strip_edges().trim_suffix("kB").strip_edges().to_int()
				if kb > 0:
					out[pair[1]] = snappedf(kb / 1024.0, 0.1)
	return out
