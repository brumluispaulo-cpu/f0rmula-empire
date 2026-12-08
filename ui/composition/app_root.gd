extends Control
## Controlador raiz do aplicativo (DEV-007 §3). Cena principal do projeto.
##
## - Proprietário ÚNICO da sessão de carreira em memória (`session`): sem
##   autoload, sem serviço global. Uma sessão por processo nesta entrega.
## - Cria carreira nova só por ação do jogador: gera careerId e seed com a
##   fonte de entropia local (CareerIdentityGenerator + OsEntropySource) e
##   compõe a sessão pela CareerComposition. A sessão nova é preparada ANTES
##   de descartar a antiga; qualquer falha mantém a antiga e a rota.
## - Navega por AppRouter (rotas e transições explícitas, sem reentrância) e
##   monta uma tela por rota, injetando a sessão. Telas não criam sessão.
## - Voltar do sistema/Escape: o diálogo aberto intercepta primeiro; na
##   criação volta um passo; no Início e nos créditos volta ao menu; no menu
##   pede confirmação de saída se houver carreira em memória.
## - Nada é salvo, lido de disco (além do catálogo pela composição) ou
##   enviado pela rede. Navegar não envia comandos, não muda o estado, a
##   sequência nem o RNG da carreira.
##
## Testes injetam a fonte de entropia, a composição e a ação de saída com
## `configure()` antes de entrar na árvore.

signal route_changed(route_id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Text := preload("res://ui/screens/app_text.gd")
const MainMenu := preload("res://ui/screens/main_menu/main_menu_screen.gd")
const Credits := preload("res://ui/screens/credits/credits_screen.gd")
const TeamCreation := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const ManagerHome := preload("res://ui/screens/manager_home/manager_home_screen.gd")
const CareerComposition := preload("res://ui/composition/career_composition.gd")
const IdentityGenerator := preload("res://ui/composition/career_identity_generator.gd")
const OsEntropySource := preload("res://ui/composition/os_entropy_source.gd")

var router := Router.new()
var session = null  # CareerSession em memória (ou null)
var screen: Control = null
var dialog: UiDialog
var new_career_requests := 0
var _entropy: Object = null
var _compose: Callable
var _quit: Callable
var _system_exit := false
var _configured := false
var _creating := false
var _dialog_action := ""
var _insets: Dictionary = SafeArea.zero()


## Dependências (antes de `_ready`). Produção usa os padrões de `_ready`.
## compose: (careerId, seed) -> Result(CareerSession); quit: () -> void.
func configure(entropy: Object, compose: Callable, quit: Callable, system_exit: bool = false) -> void:
	_entropy = entropy
	_compose = compose
	_quit = quit
	_system_exit = system_exit
	_configured = true


func _ready() -> void:
	if not _configured:
		configure(OsEntropySource.new(), CareerComposition.create_new, func() -> void: get_tree().quit(), true)
	if _system_exit:
		# Intercepta fechar/voltar para confirmar perda da carreira em memória.
		# Encerramento forçado pelo sistema não pode ser impedido.
		get_tree().auto_accept_quit = false
		get_tree().quit_on_go_back = false
		if OS.has_feature("mobile"):
			_insets = SafeArea.from_display()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if get_parent() == get_tree().root:
		ThemeFactory.apply_profile(self, Tokens.DEFAULT_PROFILE)  # cena principal; prévias herdam o perfil do host
	dialog = UiDialog.new()
	add_child(dialog)
	dialog.confirmed.connect(_on_dialog_confirmed)
	dialog.set_insets(_insets)
	_mount(Router.Route.MAIN_MENU)


func set_insets(insets: Dictionary) -> void:
	_insets = insets
	if dialog != null:
		dialog.set_insets(insets)
	if screen != null:
		screen.set_insets(insets)


func current_route_id() -> String:
	return Router.id_of(router.current)


## Navegação validada pelo AppRouter. Falha: rota e tela inalteradas.
func navigate(to: int) -> Result:
	var r := router.go(to)
	if not r.is_ok:
		return r
	var ok := _mount(to)
	router.finish(to, ok)
	if ok:
		route_changed.emit(Router.id_of(to))
	return r if ok else Result.failure(Result.INVALID_STATE, {"reason": "route_unavailable", "field": "route"})


## Voltar do sistema (Android) ou Escape.
func handle_back() -> void:
	if dialog.is_open():
		_dialog_action = ""
		dialog.cancel()
		return
	if _creating or router.is_busy():
		return
	match router.current:
		Router.Route.MAIN_MENU:
			request_quit()
		Router.Route.TEAM_CREATION:
			if not screen.handle_back():
				navigate(Router.Route.MAIN_MENU)
		_:
			navigate(Router.Route.MAIN_MENU)


## Saída pedida pelo jogador ou pelo sistema: confirma perda se houver sessão.
func request_quit() -> void:
	if dialog.is_open():
		return
	if session == null:
		_quit.call()
		return
	_dialog_action = "quit"
	dialog.open(Text.t("menu.quit_title"), Text.t("menu.quit_message"), Text.t("menu.quit_confirm"),
			Text.t("app.cancel"), true)


func _notification(what: int) -> void:
	if not _system_exit:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		request_quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		handle_back()


## Monta a tela da rota. A sessão é injetada; nada é criado aqui.
func _mount(route: int) -> bool:
	var next: Control = _build_screen(route)
	if next == null:
		return false
	if screen != null:
		remove_child(screen)
		screen.queue_free()
	screen = next
	add_child(screen)
	move_child(screen, 0)  # diálogo do raiz sempre por cima
	screen.set_insets(_insets)
	screen.focus_first.call_deferred()
	return true


func _build_screen(route: int) -> Control:
	match route:
		Router.Route.MAIN_MENU:
			var m := MainMenu.new()
			m.setup(_menu_availability())
			m.action_requested.connect(_on_menu_action)
			return m
		Router.Route.CREDITS:
			var c := Credits.new()
			c.setup()
			c.main_menu_requested.connect(_back_to_menu)
			return c
		Router.Route.TEAM_CREATION:
			if session == null:
				return null
			var t := TeamCreation.new()
			t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			t.setup(session)
			t.team_created.connect(func(_s: Dictionary) -> void: navigate(Router.Route.MANAGER_HOME))
			t.main_menu_requested.connect(_back_to_menu)
			return t
		Router.Route.MANAGER_HOME:
			if session == null:
				return null
			var hm := ManagerHome.new()
			hm.setup(session)
			hm.main_menu_requested.connect(_back_to_menu)
			return hm
	return null


func _back_to_menu() -> void:
	navigate(Router.Route.MAIN_MENU)


## Disponibilidade do menu a partir de uma leitura atual da sessão.
func _menu_availability() -> Dictionary:
	if session == null:
		return {"continue": false, "continueReason": Text.t("menu.continue_none")}
	var st := _state()
	if not st.is_ok:
		return {"continue": false, "continueReason": Text.t("menu.continue_unreadable")}
	if st.value.get("phase") == "team_created":
		return {"continue": true, "continueReason": Text.t("menu.continue_created") % st.value["team"]["name"]}
	return {"continue": true, "continueReason": Text.t("menu.continue_draft")}


func _state() -> Result:
	var q := Query.create(H.QRY_GET_STATE)
	if not q.is_ok:
		return q
	var r: Result = session.query(q.value)
	if r.is_ok and typeof(r.value) != TYPE_DICTIONARY:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "state_unreadable"})
	return r


func _on_menu_action(id: String) -> void:
	if _creating or dialog.is_open() or router.current != Router.Route.MAIN_MENU or router.is_busy():
		return
	match id:
		"continue":
			_continue()
		"new":
			if session == null:
				_start_new()
			else:
				_dialog_action = "discard"
				dialog.open(Text.t("menu.discard_title"), Text.t("menu.discard_message"),
						Text.t("menu.discard_confirm"), Text.t("app.cancel"), true)
		"credits":
			navigate(Router.Route.CREDITS)
		# load, settings e tutorial: bloqueados; nunca chegam aqui e são ignorados.


## Retoma a sessão viva: rascunho -> criação; equipe criada -> Início.
func _continue() -> void:
	if session == null:
		return
	var st := _state()
	if not st.is_ok:
		_menu_error("reason.state_unreadable")
		return
	navigate(Router.Route.MANAGER_HOME if st.value.get("phase") == "team_created" else Router.Route.TEAM_CREATION)


## Prepara a sessão nova; só depois descarta a antiga. Falha: mantém tudo.
func _start_new() -> void:
	if _creating:
		return
	_creating = true
	new_career_requests += 1
	var live_id: Variant = null
	if session != null:
		var st := _state()
		live_id = st.value.get("careerId") if st.is_ok else null
	var identity := IdentityGenerator.generate(_entropy, live_id)
	if not identity.is_ok:
		_creating = false
		_menu_error("reason.identity_failed")
		return
	var composed: Result = _compose.call(identity.value["careerId"], identity.value["seed"])
	if not composed.is_ok or composed.value == null:
		_creating = false
		_menu_error("reason.compose_failed")
		return
	var previous = session
	session = composed.value
	var r := navigate(Router.Route.TEAM_CREATION)
	if not r.is_ok:
		session = previous  # nada foi montado: a carreira anterior continua
		_menu_error("reason.compose_failed")
	_creating = false


func _on_dialog_confirmed() -> void:
	var action := _dialog_action
	_dialog_action = ""
	match action:
		"discard":
			if router.current == Router.Route.MAIN_MENU:
				_start_new()
		"quit":
			_quit.call()


func _menu_error(key: String) -> void:
	if screen is MainMenu:
		(screen as MainMenu).show_error("%s: %s" % [Text.t("app.error"), Text.t(key)])
