extends Node
## TEC-002.1 — diagnóstico local de utilização da prévia do DEV-006.
##
## RESTRITO A VERSÕES DE TESTE: `allowed()` só é verdadeiro no APK experimental
## (feature de exportação `tec002_preview`) e nunca num template de release.
## O código existe só na branch experimental; nada da produção o referencia.
##
## Registra localmente (diag_store.gd): navegação entre etapas, ações (toques
## em botões, com o rótulo; edição de campos, só com o número de caracteres),
## operações da sessão com tempos de resposta (diag_session.gd), erros, avisos
## e exceções (diag_logger.gd), FPS, tempo de quadro, travamentos, memória,
## ciclo de vida do app e informações técnicas do aparelho (diag_device.gd).
## Sem rede, servidor ou telemetria: o relatório só sai do aparelho quando o
## jogador toca em "Compartilhar relatório" (diag_report.gd).

const Store := preload("res://preview/tec002_dev006/diagnostics/diag_store.gd")
const Privacy := preload("res://preview/tec002_dev006/diagnostics/diag_privacy.gd")
const DiagLogger := preload("res://preview/tec002_dev006/diagnostics/diag_logger.gd")
const DiagSession := preload("res://preview/tec002_dev006/diagnostics/diag_session.gd")
const Device := preload("res://preview/tec002_dev006/diagnostics/diag_device.gd")
const Report := preload("res://preview/tec002_dev006/diagnostics/diag_report.gd")

const FEATURE := "tec002_preview"
const METRICS_INTERVAL_S := 10.0
const HITCH_MS := 250.0
## Textos fixos da prévia e do painel (rótulos conhecidos; os da tela real vêm
## da tabela de textos e dos catálogos). Sincronia conferida por teste.
const FIXED_LABELS: Array[String] = ["Reiniciar prévia", "Diagnóstico", "Reiniciar a prévia?", "Descartar e reiniciar",
		"Cancelar", "Compartilhar relatório (ZIP)", "Limpar registros", "Fechar", "Limpar os registros de diagnóstico?"]
## Tabelas de textos da interface (rótulos conhecidos). Carregadas só se
## existirem: a do DEV-007 (app_text.gd) entra sem mudar este código.
const TEXT_SOURCES: Array[String] = ["res://ui/screens/team_creation/team_creation_text.gd", "res://ui/screens/app_text.gd"]

var store = Store.new()
var privacy = Privacy.new()
var logger = DiagLogger.new()
var device: Dictionary = {}
var active := false
var preview: Node = null  # preview_main.gd (lê screen/step; nunca altera)
## Intermediário da sessão atual (só o mais recente: reiniciar a prévia não acumula sessões).
var session_proxy = null

var _last_step := -1
var _last_screen: Node = null
var _dialog_open := false
var _refresh_failed := false
var _pending_action: Dictionary = {}
var _window_s := 0.0
var _frames := 0
var _frame_max_ms := 0.0
var _taps := 0
var _last_hitch_ms := 0
var _field_edits: Dictionary = {}
var _tree: SceneTree = null
var _last_route := ""


## Verdadeiro só no APK experimental de teste.
static func allowed() -> bool:
	return OS.has_feature(FEATURE) and not OS.has_feature("template_release")


## Inicia o registro em `dir`. Devolve false (e fica inativo) se o armazenamento falhar.
func start(dir: String, preview_root: Node) -> bool:
	preview = preview_root
	if not store.open(dir):
		return false
	for src in TEXT_SOURCES:
		privacy.add_known_labels(_text_table(src))
	privacy.add_known_labels(FIXED_LABELS)
	logger.setup(store, privacy)
	OS.add_logger(logger)
	active = true
	device = Device.collect()
	store.append("inicio", {"aparelho": device})
	if not store.previous_launch.is_empty() and not store.previous_launch.get("encerramento_limpo", false):
		store.append("abertura_anterior_sem_encerramento", {"abertura": store.previous_launch.get("abertura"),
				"ultimo_ciclo": store.previous_launch.get("ultimo_ciclo"), "utc": store.previous_launch.get("utc"),
				"interpretacao": Report.classify(store.previous_launch)})
	_tree = get_tree()
	_tree.node_added.connect(_hook)
	_hook_tree(_tree.root)
	return true


## Encerramento limpo: grava "fim" e remove o logger.
func shutdown() -> void:
	if not active:
		return
	_flush_metrics()  # amostra final, ainda com o registro ativo (C02)
	active = false
	OS.remove_logger(logger)
	store.close()
	if _tree != null and _tree.node_added.is_connected(_hook):
		_tree.node_added.disconnect(_hook)


## Saída da árvore (fechamento do app ou da cena): encerramento limpo.
func _exit_tree() -> void:
	shutdown()


## Intermediário de diagnóstico sobre a sessão real (só mede e registra).
func wrap_session(real_session):
	if session_proxy != null:
		_flush_metrics()  # estatísticas da sessão anterior não se perdem
	session_proxy = DiagSession.new(real_session, store, privacy)
	return session_proxy


func record(kind: String, data: Dictionary = {}) -> void:
	if active:
		store.append(kind, data)


func build_report() -> Dictionary:
	_flush_metrics()
	record("relatorio_gerado", {})
	return Report.build_zip(store, Device.collect())


func clear_records() -> bool:
	return store.clear()


func status() -> Dictionary:
	var data: Dictionary = store.read_events()
	return {"eventos": (data["eventos"] as Array).size(), "bytes": store.total_bytes(), "capacidade": store.capacity_bytes(),
			"abertura": store.launch_number, "anterior": store.previous_launch,
			"erro": "" if store.enabled else store.error,
			"erro_estado": store.state_error, "legado_bytes": store.legacy_bytes()}


# --- coleta ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if not active:
		return
	var ms := delta * 1000.0
	_frames += 1
	_window_s += delta
	_frame_max_ms = maxf(_frame_max_ms, ms)
	var now := Time.get_ticks_msec()
	if ms >= HITCH_MS and now - _last_hitch_ms > 1000:
		_last_hitch_ms = now
		store.append("travamento", {"quadro_ms": snappedf(ms, 0.1)})
	if not _pending_action.is_empty():
		var a := _pending_action
		_pending_action = {}
		store.append("acao", {"controle": a["controle"], "resposta_ms": snappedf((Time.get_ticks_usec() - int(a["t0"])) / 1000.0, 0.1)})
	_watch_screen()
	if _window_s >= METRICS_INTERVAL_S:
		_flush_metrics()


func _watch_screen() -> void:
	if preview == null:
		return
	var screen: Node = preview.get("screen")
	# DEV-007: um AppRoot (a própria prévia ou a tela montada nela) expõe a
	# rota atual e a tela que ele montou. Observado sem alterar o AppRoot.
	for host: Object in [preview, screen]:
		if host != null and host.has_method("current_route_id"):
			_watch_route(host)
			if host != preview:
				screen = host.get("screen")
	if screen == null:
		return
	if screen != _last_screen:
		_last_screen = screen
		_last_step = -1
		_dialog_open = false
		_refresh_failed = false
		record("tela", {"tela": _screen_id(screen)})
		_learn_catalog_labels(screen.get("options") if "options" in screen else null)
		if screen.has_signal("team_created"):
			screen.team_created.connect(func(_s): record("equipe_criada", {}))
	# Telas sem etapas, diálogo ou falha de atualização (menu, créditos,
	# painel do DEV-007) simplesmente não geram esses eventos.
	if "step" in screen and typeof(screen.get("step")) == TYPE_INT:
		var step: int = screen.get("step")
		if step != _last_step:
			_learn_catalog_labels(screen.get("options") if "options" in screen else null)
			record("navegacao", {"de": _step_name(_last_step), "para": _step_name(step)})
			_last_step = step
	var dialog: Node = screen.get("dialog") if "dialog" in screen else null
	var open: bool = dialog != null and dialog.has_method("is_open") and dialog.is_open()
	if open != _dialog_open:
		_dialog_open = open
		var title := ""
		if open and "title_label" in dialog and dialog.get("title_label") != null:
			title = privacy.label(str(dialog.title_label.text))
		record("dialogo", {"aberto": open, "titulo": title})
	var failed: bool = "refresh_failed" in screen and screen.get("refresh_failed") == true
	if failed != _refresh_failed:
		_refresh_failed = failed
		record("erro_tela" if failed else "tela_recuperada", {"motivo": "refresh_failed" if failed else "releitura ok"})


func _watch_route(host: Object) -> void:
	var route: String = privacy.safe_route(str(host.call("current_route_id")))
	if route != _last_route:
		record("rota", {"de": _last_route if not _last_route.is_empty() else "-", "para": route})
		_last_route = route


## Identificação da tela: nome do script de um arquivo que existe no projeto.
func _screen_id(screen: Node) -> String:
	var sc: Script = screen.get_script()
	if sc == null:
		return screen.get_class()
	var path: String = privacy.safe_path(sc.resource_path)
	return path.get_file().get_basename() if path.begins_with("res://") else Privacy.OMITTED


## Valores de uma tabela TEXT, se o script existir; senão nada.
static func _text_table(path: String) -> Array:
	if not ResourceLoader.exists(path):
		return []
	var sc := load(path) as Script
	if sc == null:
		return []
	var table: Variant = sc.get_script_constant_map().get("TEXT")
	return (table as Dictionary).values() if typeof(table) == TYPE_DICTIONARY else []


## Nomes dos itens dos catálogos exibidos na tela (namePtBr): textos do jogo,
## não do jogador; passam a ser rótulos conhecidos.
func _learn_catalog_labels(v: Variant, depth: int = 0) -> void:
	if depth > 6:
		return
	if typeof(v) == TYPE_DICTIONARY:
		var d: Dictionary = v
		if typeof(d.get("namePtBr")) == TYPE_STRING:
			privacy.add_known_labels([d["namePtBr"]])
		for k in d:
			_learn_catalog_labels(d[k], depth + 1)
	elif typeof(v) == TYPE_ARRAY:
		for e in v:
			_learn_catalog_labels(e, depth + 1)


func _step_name(step: int) -> String:
	return ["identidade", "investidor", "infraestrutura", "resumo"][step] if step >= 0 and step < 4 else "-"


func _flush_metrics() -> void:
	if not active or _frames == 0:
		return
	var proc := Device.process_memory_mb()
	var data := {
		"janela_s": snappedf(_window_s, 0.01),
		"fps": snappedf(_frames / maxf(_window_s, 0.001), 0.1),
		"fps_motor": Engine.get_frames_per_second(),
		"quadro_medio_ms": snappedf(_window_s * 1000.0 / _frames, 0.01),
		"quadro_max_ms": snappedf(_frame_max_ms, 0.1),
		# Memória estática do Godot (alocador do motor) ≠ RAM do processo (C03).
		"memoria_godot_estatica_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"memoria_godot_estatica_pico_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0, 0.1),
		"memoria_processo_mb": proc["rss_mb"],
		"memoria_processo_pico_mb": proc["pico_mb"],
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"nos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"toques": _taps,
		"operacoes": session_proxy.take_stats() if session_proxy != null else {},
	}
	store.append("metricas", data)
	_window_s = 0.0
	_frames = 0
	_frame_max_ms = 0.0
	_taps = 0


func _input(event: InputEvent) -> void:
	# Só a contagem de toques; nenhuma posição é registrada.
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
		_taps += 1


func _hook_tree(node: Node) -> void:
	_hook(node)
	for c in node.get_children():
		_hook_tree(c)


func _hook(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_on_pressed):
		node.pressed.connect(_on_pressed.bind(node))
	elif node is LineEdit and not node.focus_exited.is_connected(_on_field_exit):
		node.text_changed.connect(_on_field_changed.bind(node))
		node.focus_exited.connect(_on_field_exit.bind(node))


func _on_pressed(button: BaseButton) -> void:
	if not active or not is_instance_valid(button):
		return
	var label := ""
	if button is Button:
		label = (button as Button).text
	if label.is_empty():
		label = str(button.tooltip_text)
	label = privacy.label(label)  # só textos conhecidos da interface
	_pending_action = {"controle": label if not label.is_empty() else "[sem rótulo]", "t0": Time.get_ticks_usec()}


## Edição de campo livre: conta edições, nunca o conteúdo.
func _on_field_changed(_text: String, field: LineEdit) -> void:
	_field_edits[field.get_instance_id()] = int(_field_edits.get(field.get_instance_id(), 0)) + 1


func _on_field_exit(field: LineEdit) -> void:
	if not active or not is_instance_valid(field):
		return
	var edits := int(_field_edits.get(field.get_instance_id(), 0))
	_field_edits.erase(field.get_instance_id())
	if edits == 0:
		return
	record("campo_editado", {"campo": privacy.label(field.placeholder_text), "edicoes": edits,
			"caracteres": field.text.length()})


func _notification(what: int) -> void:
	if not active:
		return
	var names := {
		NOTIFICATION_APPLICATION_PAUSED: "pausa", NOTIFICATION_APPLICATION_RESUMED: "retomada",
		NOTIFICATION_APPLICATION_FOCUS_OUT: "foco_perdido", NOTIFICATION_APPLICATION_FOCUS_IN: "foco_recuperado",
		NOTIFICATION_WM_GO_BACK_REQUEST: "voltar_android", NOTIFICATION_WM_CLOSE_REQUEST: "pedido_fechamento",
		NOTIFICATION_OS_MEMORY_WARNING: "aviso_memoria", NOTIFICATION_CRASH: "falha_fatal",
	}
	if names.has(what):
		if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_CRASH:
			_flush_metrics()
		store.append("ciclo", {"evento": names[what]})
		store.mark_lifecycle(names[what], false)
