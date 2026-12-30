extends Control
## Controlador raiz do aplicativo (DEV-007 §3; dividido na DEV-027A §4.1). Cena
## principal do projeto.
##
## Aqui: entrada na árvore, dependências injetadas, navegação, voltar e sair,
## margens, troca de tela, erro na tela atual e reconstrução. O resto fica nas
## partes, que nunca importam este arquivo:
## - `app_context.gd`: único dono da sessão viva, da rota e das travas;
## - `career_flow.gd`: menu, nova carreira, continuar, carregar;
## - `slots_flow.gd`: tela de slots e salvar;
## - `settings_flow.gd`: configurações;
## - `time_flow.gd`: avançar o tempo;
## - `confirmations.gd`: confirmação presa à tela e à sessão;
## - `screen_factory.gd`: monta a tela de cada rota.
##
## - Uma sessão por processo, sem autoload. Telas não criam sessão.
## - Navega por AppRouter (rotas e transições explícitas, sem reentrância) e
##   monta uma tela por rota.
## - Guarda de fase (C01): criação só com sessão em `setup_pending` e Início
##   só com `team_created`, ambos lidos da sessão no momento da navegação;
##   um sinal da tela não substitui essa leitura. Menu e créditos não exigem
##   leitura (voltar ao menu nunca é bloqueado).
## - Voltar do sistema/Escape: o diálogo aberto intercepta primeiro; na
##   criação volta um passo; no menu gerencial, primeiro o painel e as áreas;
##   do Início e dos créditos volta ao menu; no menu
##   pede confirmação de saída se houver carreira em memória.
## - Navegar não envia comandos, não muda o estado, a sequência nem o RNG da
##   carreira. Idioma e tamanho do texto refazem só a tela montada.
##
## Testes injetam a fonte de entropia, a composição e a ação de saída com
## `configure()` antes de entrar na árvore; preferências e efeitos com
## `configure_preferences()` (sem isso: sem armazenamento e sem efeitos).

signal route_changed(route_id: String)

const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiDialog := preload("res://ui/components/ui_confirm_dialog.gd")
const Result := preload("res://core/contracts/result.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const MainMenu := preload("res://ui/screens/main_menu/main_menu_screen.gd")
const Slots := preload("res://ui/screens/slots/slots_screen.gd")
const Settings := preload("res://ui/screens/settings/settings_screen.gd")
const Context := preload("res://ui/composition/app_context.gd")
const Confirmations := preload("res://ui/composition/confirmations.gd")
const CareerFlow := preload("res://ui/composition/career_flow.gd")
const SlotsFlow := preload("res://ui/composition/slots_flow.gd")
const SettingsFlow := preload("res://ui/composition/settings_flow.gd")
const TimeFlow := preload("res://ui/composition/time_flow.gd")
const ScreenFactory := preload("res://ui/composition/screen_factory.gd")
const CareerComposition := preload("res://ui/composition/career_composition.gd")
const OsEntropySource := preload("res://ui/composition/os_entropy_source.gd")
const SaveCoordinator := preload("res://ui/composition/save_coordinator.gd")
const PreferencesCoordinator := preload("res://ui/composition/preferences_coordinator.gd")
const PlatformEffects := preload("res://ui/composition/platform_effects.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const SlotStore := preload("res://persistence/saves/local_slot_store.gd")
const LocalSaveFs := preload("res://persistence/saves/local_save_fs.gd")
const PreferencesStore := preload("res://persistence/preferences/preferences_store.gd")

## Ação de confirmação que este arquivo executa.
const ACTIONS: Array[String] = ["quit"]

var _ctx: Context = Context.new()
var confirmations: Confirmations = Confirmations.new(_ctx)
var career: CareerFlow = CareerFlow.new(_ctx, confirmations, navigate, _screen_error)
var slots: SlotsFlow = SlotsFlow.new(_ctx, confirmations, career, navigate, _screen_error)
var settings: SettingsFlow = SettingsFlow.new(_ctx, confirmations, self, navigate, _rebuild_current)
var time: TimeFlow = TimeFlow.new(_ctx, confirmations, self, slots.push_save_status, request_quit)
var _factory: ScreenFactory = ScreenFactory.new(_ctx, confirmations, career, slots, settings, time, _back_to_menu)

## Só leitura: o dono é o contexto (`dialog`, as confirmações).
var router: Router:
	get: return _ctx.router
var session: RefCounted:
	get: return _ctx.session
var saves: SaveCoordinator:
	get: return _ctx.saves
var prefs: PreferencesCoordinator:
	get: return _ctx.prefs
var screen: Control:
	get: return _ctx.screen
var dialog: UiDialog:
	get: return confirmations.dialog
var new_career_requests: int:
	get: return career.new_career_requests

var _quit: Callable
var _system_exit := false
var _configured := false
var _prefs_configured := false


func _init() -> void:
	career.refresh_slots = slots.refresh_slots
	confirmations.register(CareerFlow.ACTIONS, career.confirmed)
	confirmations.register(SlotsFlow.ACTIONS, slots.confirmed)
	confirmations.register(SettingsFlow.ACTIONS, settings.confirmed)
	confirmations.register(ACTIONS, func(_action: String, _payload: Dictionary) -> void: _quit.call())


## Dependências (antes de `_ready`). Produção usa os padrões de `_ready`.
## compose: (careerId, seed) -> Result(CareerSession); quit: () -> void.
## store: serviço de slots (null = sem armazenamento, comportamento DEV-007).
func configure(entropy: RefCounted, compose: Callable, quit: Callable, system_exit: bool = false, store: RefCounted = null) -> void:
	career.entropy = entropy
	career.compose = compose
	_quit = quit
	_system_exit = system_exit
	_ctx.saves = SaveCoordinator.new(store)
	_configured = true


## Preferências (DEV-009): store = PreferencesStore ou null (sem
## armazenamento); effects = PlatformEffects ou null (nenhum efeito global).
func configure_preferences(pref_store: RefCounted, effects: RefCounted) -> void:
	_ctx.prefs = PreferencesCoordinator.new(pref_store)
	settings.effects = effects
	_prefs_configured = true


## Registro de áreas do menu gerencial; sem isso, o de produção (area_panels.gd).
func configure_areas(registry: Array) -> void:
	_ctx.use_areas(registry)


func _ready() -> void:
	if not _configured:
		configure(OsEntropySource.new(), CareerComposition.create_new, func() -> void: get_tree().quit(), true,
				SlotStore.new(LocalSaveFs.new(), SlotStore.DEFAULT_ROOT, CareerComposition.slot_validator(),
						CareerComposition.slot_index()))
		if not _prefs_configured:
			configure_preferences(PreferencesStore.new(), PlatformEffects.new())
	if _system_exit:
		# Intercepta fechar/voltar para confirmar perda da carreira em memória.
		# Encerramento forçado pelo sistema não pode ser impedido.
		get_tree().auto_accept_quit = false
		get_tree().quit_on_go_back = false
		if OS.has_feature("mobile"):
			_ctx.insets = SafeArea.from_display()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var effective := _ctx.prefs.startup()  # só lê; nunca grava
	LocalizationSetup.install(effective["language"])
	if settings.effects != null:
		settings.effects.apply(effective)
	if get_parent() == get_tree().root or _prefs_configured:
		# cena principal (ou preferências injetadas); prévias herdam o perfil do host
		ThemeFactory.apply_profile(self, SettingsFlow.PROFILE_OF[effective["textSize"]])
	var node := UiDialog.new()
	add_child(node)
	confirmations.attach(node)
	dialog.set_insets(_ctx.insets)
	_mount(Router.Route.MAIN_MENU)


func set_insets(insets: Dictionary) -> void:
	_ctx.insets = insets
	if dialog != null:
		dialog.set_insets(insets)
	time.set_insets(insets)
	if _ctx.screen != null:
		_ctx.screen.set_insets(insets)


func current_route_id() -> String:
	return Router.id_of(_ctx.router.current)


## Navegação validada pelo AppRouter. Falha: rota e tela inalteradas.
func navigate(to: int) -> Result:
	if _ctx.advancing:
		return _route_refused("advancing", to)
	var guard := _guard(to)
	if not guard.is_ok:
		return guard
	var r := _ctx.router.go(to)
	if not r.is_ok:
		return r
	var ok := _mount(to)
	_ctx.router.finish(to, ok)
	if ok:
		route_changed.emit(Router.id_of(to))
	return r if ok else Result.failure(Result.INVALID_STATE, {"reason": "route_unavailable", "field": "route"})


## C01: rota de carreira só com a fase lida agora da sessão. Falha não muda
## rota, tela, sessão nem RNG (só uma consulta de leitura).
func _guard(to: int) -> Result:
	if to == Router.Route.SLOTS and not _ctx.saves.available():
		return _route_refused("storage_unavailable", to)
	var need := {Router.Route.TEAM_CREATION: "setup_pending", Router.Route.MANAGER_HOME: "team_created"}
	if not need.has(to):
		return Result.success(null)
	if _ctx.session == null:
		return _route_refused("no_session", to)
	var st := career.state()
	if not st.is_ok:
		return _route_refused("state_unreadable", to)
	if st.value.get("phase") != need[to]:
		return _route_refused("phase_mismatch", to)
	return Result.success(null)


func _route_refused(reason: String, to: int) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "route", "to": Router.id_of(to)})


## Voltar do sistema (Android) ou Escape.
func handle_back() -> void:
	if _ctx.advancing:
		time.handle_back()
		return
	if dialog.is_open():
		confirmations.close()
		return
	if _ctx.creating or _ctx.router.is_busy():
		return
	match _ctx.router.current:
		Router.Route.MAIN_MENU:
			request_quit()
		Router.Route.TEAM_CREATION, Router.Route.MANAGER_HOME:
			if not _ctx.screen.handle_back():
				navigate(Router.Route.MAIN_MENU)
		Router.Route.SETTINGS:
			settings.back()
		_:
			navigate(Router.Route.MAIN_MENU)


## Saída pedida pelo jogador ou pelo sistema: confirma perda se houver sessão.
func request_quit() -> void:
	if _ctx.advancing:
		time.quit_when_done()
		return
	if dialog.is_open():
		return
	if not _ctx.saves.is_dirty(_ctx.session):
		_quit.call()  # nada a perder: sem sessão ou sessão salva e intacta
		return
	confirmations.open_quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		time.set_paused(what == NOTIFICATION_APPLICATION_PAUSED)
		return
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
	var next: Control = _factory.build(route)
	if next == null:
		return false
	_ctx.mount_serial += 1
	if dialog != null and dialog.is_open():
		confirmations.close()  # nenhuma confirmação sobrevive à troca de tela
	if _ctx.screen != null:
		remove_child(_ctx.screen)
		_ctx.screen.queue_free()
	_ctx.screen = next
	add_child(_ctx.screen)
	move_child(_ctx.screen, 0)  # diálogo do raiz sempre por cima
	_ctx.screen.set_insets(_ctx.insets)
	_ctx.screen.focus_first.call_deferred()
	return true


func _back_to_menu() -> void:
	navigate(Router.Route.MAIN_MENU)


func _screen_error(text: String) -> void:
	if _ctx.screen is Slots:
		(_ctx.screen as Slots).show_error(text)
	elif _ctx.screen is MainMenu:
		(_ctx.screen as MainMenu).show_error(text)


## Reconstrói só a apresentação da rota atual (mesma rota, sem navegar):
## invalida confirmações abertas, preserva rolagem e o foco quando possível.
func _rebuild_current() -> void:
	var scroll := 0
	if _ctx.screen != null and "shell" in _ctx.screen and _ctx.screen.shell != null:
		scroll = _ctx.screen.shell.content_scroll.scroll_vertical
	if not _mount(_ctx.router.current):
		return
	if "shell" in _ctx.screen and _ctx.screen.shell != null:
		_ctx.screen.shell.content_scroll.set_deferred(&"scroll_vertical", scroll)
	if _ctx.screen is Settings and not _ctx.settings_focus.is_empty():
		(_ctx.screen as Settings).focus_key.call_deferred(_ctx.settings_focus)
