extends RefCounted
## Confirmação do controlador raiz (DEV-027A §4.1; C03 da DEV-007). Cada uma fica
## presa à tela montada, à sessão, à área e à aba em que foi aberta: trocar qualquer
## uma delas, mesmo indo e voltando, ou cancelar a invalida. Ação, dados e vínculo ficam só aqui.
## Quem executa é a parte que pediu, pela tabela de `register()`.

const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Context := preload("res://ui/composition/app_context.gd")

## Confirmação pedida pelo painel de uma área: o próprio pedido traz o que executar.
const PANEL_ACTION := "panel"

var dialog: UiDialog = null
var _ctx: Context
var _owners: Dictionary = {}  # ação -> Callable(ação, dados)
var _dialog_action := ""
var _dialog_payload: Dictionary = {}
## Vínculo da confirmação aberta: {mount, session, place}. Ver `_dialog_valid()`.
var _dialog_binding: Dictionary = {}


func _init(context: Context) -> void:
	_ctx = context
	register([PANEL_ACTION] as Array[String], _run_panel)


func attach(node: UiDialog) -> void:
	dialog = node
	dialog.confirmed.connect(_on_dialog_confirmed)
	dialog.cancelled.connect(_on_dialog_cancelled)


## Cada ação tem um só dono.
func register(actions: Array[String], run: Callable) -> void:
	for action in actions:
		if _owners.has(action):
			push_error("Confirmação com dois donos: %s" % action)
		_owners[action] = run


func has_owner(action: String) -> bool:
	return _owners.has(action)


func is_open() -> bool:
	return dialog != null and dialog.is_open()


func _on_dialog_cancelled() -> void:
	_dialog_action = ""
	_dialog_binding = {}


## Confirmação vinculada à tela e à sessão em que foi aberta (C03).
func open(action: String, title: String, message: String, confirm: String) -> void:
	open_text(action, Text.t(title), Text.t(message), Text.t(confirm), {})


func open_text(action: String, title: String, message: String, confirm: String, payload: Dictionary) -> void:
	if _ctx.advancing:
		return  # nada se confirma no meio de um avanço
	if not _owners.has(action):
		push_error("Confirmação sem dono: %s" % action)
		return
	_dialog_action = action
	_dialog_payload = payload
	_dialog_binding = {"mount": _ctx.mount_serial, "session": _ctx.session, "place": _ctx.area_router.serial}
	dialog.open(title, message, confirm, Text.t("app.cancel"), true)


## Saída com progresso não salvo: diz o que se perde, com as datas do jogo (DEV-030A
## §4.8). `savedOn` só guarda save confirmado.
func open_quit() -> void:
	var status := _ctx.saves.status(_ctx.session)
	var uncertain := _ctx.saves.indeterminate  # `state` mostra só a situação mais forte
	var message := Text.t("menu.quit_uncertain" if uncertain else "menu.quit_never")
	if status["savedOn"] != null:
		var career: Result = _ctx.session.query(Query.create(H.QRY_GET_STATE).value)
		message = Text.t("menu.quit_changed_uncertain" if uncertain else "menu.quit_changed") % [
				Text.date_short(career.value) if career.is_ok else "—", Text.date_short(status["savedOn"])]
	open_text("quit", Text.t("menu.quit_title"), message, Text.t("menu.quit_confirm"), {})


## Pedido de painel. `texts`: {"title", "message", "confirm"}, já traduzidos.
func open_for_panel(texts: Dictionary, on_confirm: Callable) -> void:
	if not is_open():
		open_text(PANEL_ACTION, texts["title"], texts["message"], texts["confirm"], {"run": on_confirm})


func _run_panel(_action: String, payload: Dictionary) -> void:
	(payload["run"] as Callable).call()


func close() -> void:
	_dialog_action = ""
	_dialog_binding = {}
	if dialog.is_open():
		dialog.cancel()


func _dialog_valid() -> bool:
	return not _ctx.advancing and not _dialog_binding.is_empty() and _dialog_binding["mount"] == _ctx.mount_serial \
			and is_same(_dialog_binding["session"], _ctx.session) \
			and _dialog_binding["place"] == _ctx.area_router.serial


func _on_dialog_confirmed() -> void:
	var action := _dialog_action
	var payload := _dialog_payload
	var valid := _dialog_valid()
	_dialog_action = ""
	_dialog_binding = {}
	_dialog_payload = {}
	if not valid:
		return  # confirmação atrasada: outra tela, sessão, área ou aba
	(_owners[action] as Callable).call(action, payload)
