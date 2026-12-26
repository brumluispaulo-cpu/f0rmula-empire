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
## - Guarda de fase (C01): criação só com sessão em `setup_pending` e Início
##   só com `team_created`, ambos lidos da sessão no momento da navegação;
##   um sinal da tela não substitui essa leitura. Menu e créditos não exigem
##   leitura (voltar ao menu nunca é bloqueado).
## - Identidade confiável (C02): o careerId da sessão viva é guardado pelo
##   próprio controlador quando ele a compõe; colisões são verificadas contra
##   esse valor, nunca contra uma leitura que pode falhar.
## - Diálogo raiz (C03): cada confirmação fica vinculada à tela montada e à
##   sessão em que foi aberta; trocar de tela ou cancelar a invalida.
## - Salvamentos (DEV-008): SaveCoordinator guarda o slot e o último
##   salvamento da sessão; telas só pedem "Salvar" e recebem o estado. Nova
##   carreira e Carregar passam pela tela de slots; descarte de progresso
##   NÃO salvo pede confirmação (sessão salva e intacta não). Carregar valida
##   a candidata (restauração completa) antes de substituir a sessão viva.
##   Sem armazenamento disponível, vale o comportamento do DEV-007.
## - Voltar do sistema/Escape: o diálogo aberto intercepta primeiro; na
##   criação volta um passo; no Início e nos créditos volta ao menu; no menu
##   pede confirmação de saída se houver carreira em memória.
## - Nada é salvo, lido de disco (além do catálogo pela composição) ou
##   enviado pela rede. Navegar não envia comandos, não muda o estado, a
##   sequência nem o RNG da carreira.
##
## - Configurações (DEV-009): PreferencesCoordinator guarda as preferências
##   efetivas e o arquivo próprio (user://preferences/), separado dos saves;
##   a tela só edita um rascunho. Idioma e tamanho do texto reconstroem só a
##   apresentação (a tela montada é refeita; sessão, slot, rascunho da
##   criação, sequência e RNG não são tocados). Limite de quadros e volumes
##   passam pelo adaptador PlatformEffects. Aplicar, cancelar, trocar idioma,
##   abrir ou fechar nunca gravam salvamento de carreira.
##
## Testes injetam a fonte de entropia, a composição e a ação de saída com
## `configure()` antes de entrar na árvore; preferências e efeitos com
## `configure_preferences()` (sem isso: sem armazenamento e sem efeitos).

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
const SaveCoordinator := preload("res://ui/composition/save_coordinator.gd")
const SlotStore := preload("res://persistence/saves/local_slot_store.gd")
const LocalSaveFs := preload("res://persistence/saves/local_save_fs.gd")
const Slots := preload("res://ui/screens/slots/slots_screen.gd")
const Settings := preload("res://ui/screens/settings/settings_screen.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const PreferencesCoordinator := preload("res://ui/composition/preferences_coordinator.gd")
const PreferencesStore := preload("res://persistence/preferences/preferences_store.gd")
const PlatformEffects := preload("res://ui/composition/platform_effects.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const PROFILE_OF := {"small": Tokens.Profile.SMALL, "normal": Tokens.Profile.NORMAL, "large": Tokens.Profile.LARGE}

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
## Vínculo da confirmação aberta: {mount, session}. Ver `_dialog_valid()`.
var _dialog_binding: Dictionary = {}
## Contador de telas montadas: invalida confirmações abertas em outra tela.
var _mount_serial := 0
## careerId da sessão viva, registrado na composição (C02).
var _session_career_id: Variant = null
var _insets: Dictionary = SafeArea.zero()
var saves: SaveCoordinator = SaveCoordinator.new()
var _slots_mode := "load"
var _dialog_payload: Dictionary = {}
var prefs: PreferencesCoordinator = PreferencesCoordinator.new()
var _effects = null  # PlatformEffects ou null (testes sem efeitos)
var _prefs_configured := false
## Rascunho e foco da tela de Configurações preservados ao reconstruí-la.
var _settings_draft: Dictionary = {}
var _settings_focus := ""


## Dependências (antes de `_ready`). Produção usa os padrões de `_ready`.
## compose: (careerId, seed) -> Result(CareerSession); quit: () -> void.
## store: serviço de slots (null = sem armazenamento, comportamento DEV-007).
func configure(entropy: Object, compose: Callable, quit: Callable, system_exit: bool = false, store = null) -> void:
	_entropy = entropy
	_compose = compose
	_quit = quit
	_system_exit = system_exit
	saves = SaveCoordinator.new(store)
	_configured = true


## Preferências (DEV-009): store = PreferencesStore ou null (sem
## armazenamento); effects = PlatformEffects ou null (nenhum efeito global).
func configure_preferences(pref_store, effects) -> void:
	prefs = PreferencesCoordinator.new(pref_store)
	_effects = effects
	_prefs_configured = true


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
			_insets = SafeArea.from_display()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var effective := prefs.startup()  # só lê; nunca grava
	LocalizationSetup.install(effective["language"])
	if _effects != null:
		_effects.apply(effective)
	if get_parent() == get_tree().root or _prefs_configured:
		# cena principal (ou preferências injetadas); prévias herdam o perfil do host
		ThemeFactory.apply_profile(self, PROFILE_OF[effective["textSize"]])
	dialog = UiDialog.new()
	add_child(dialog)
	dialog.confirmed.connect(_on_dialog_confirmed)
	dialog.cancelled.connect(func() -> void:
		_dialog_action = ""
		_dialog_binding = {})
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
	var guard := _guard(to)
	if not guard.is_ok:
		return guard
	var r := router.go(to)
	if not r.is_ok:
		return r
	var ok := _mount(to)
	router.finish(to, ok)
	if ok:
		route_changed.emit(Router.id_of(to))
	return r if ok else Result.failure(Result.INVALID_STATE, {"reason": "route_unavailable", "field": "route"})


## C01: rota de carreira só com a fase lida agora da sessão. Falha não muda
## rota, tela, sessão nem RNG (só uma consulta de leitura).
func _guard(to: int) -> Result:
	if to == Router.Route.SLOTS and not saves.available():
		return _route_refused("storage_unavailable", to)
	var need := {Router.Route.TEAM_CREATION: "setup_pending", Router.Route.MANAGER_HOME: "team_created"}
	if not need.has(to):
		return Result.success(null)
	if session == null:
		return _route_refused("no_session", to)
	var st := _state()
	if not st.is_ok:
		return _route_refused("state_unreadable", to)
	if st.value.get("phase") != need[to]:
		return _route_refused("phase_mismatch", to)
	return Result.success(null)


func _route_refused(reason: String, to: int) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "route", "to": Router.id_of(to)})


## Voltar do sistema (Android) ou Escape.
func handle_back() -> void:
	if dialog.is_open():
		_close_dialog()
		return
	if _creating or router.is_busy():
		return
	match router.current:
		Router.Route.MAIN_MENU:
			request_quit()
		Router.Route.TEAM_CREATION:
			if not screen.handle_back():
				navigate(Router.Route.MAIN_MENU)
		Router.Route.SETTINGS:
			_settings_back()
		_:
			navigate(Router.Route.MAIN_MENU)


## Saída pedida pelo jogador ou pelo sistema: confirma perda se houver sessão.
func request_quit() -> void:
	if dialog.is_open():
		return
	if not saves.is_dirty(session):
		_quit.call()  # nada a perder: sem sessão ou sessão salva e intacta
		return
	_open_dialog("quit", "menu.quit_title", "menu.quit_message", "menu.quit_confirm")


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
	_mount_serial += 1
	if dialog != null and dialog.is_open():
		_close_dialog()  # nenhuma confirmação sobrevive à troca de tela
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
			t.team_created.connect(func(_s: Dictionary) -> void: _go_home_from_creation())
			t.home_requested.connect(_go_home_from_creation)
			t.main_menu_requested.connect(_back_to_menu)
			t.save_requested.connect(_save_now)
			t.changed.connect(_push_save_status)
			t.set_save_status(saves.status(session))
			return t
		Router.Route.MANAGER_HOME:
			if session == null:
				return null
			var hm := ManagerHome.new()
			hm.setup(session)
			hm.main_menu_requested.connect(_back_to_menu)
			hm.save_requested.connect(_save_now)
			hm.set_save_status(saves.status(session))
			return hm
		Router.Route.SLOTS:
			var sl := Slots.new()
			var c := saves.slot_cards(_slots_mode, session)
			sl.setup(_slots_mode, c["cards"], c["message"])
			sl.action_requested.connect(_on_slot_action)
			sl.main_menu_requested.connect(_back_to_menu)
			return sl
		Router.Route.SETTINGS:
			var se := Settings.new()
			se.setup(prefs.confirmed, _settings_draft, _settings_status(), prefs.can_reapply(),
					prefs.available() and prefs.offers_temporary())
			se.apply_requested.connect(_settings_apply_requested)
			se.temporary_requested.connect(func(d: Dictionary) -> void:
				if not dialog.is_open() and router.current == Router.Route.SETTINGS:
					_open_dialog_text("settings_temp", Text.t("settings.temp_title"), Text.t("settings.temp_failed_message"),
							Text.t("settings.temp_confirm"), {"draft": d}))
			se.reset_requested.connect(func() -> void:
				_open_dialog("settings_reset", "settings.reset_title", "settings.reset_message", "settings.reset_confirm"))
			se.back_requested.connect(_settings_back)
			return se
	return null


func _back_to_menu() -> void:
	navigate(Router.Route.MAIN_MENU)


## Disponibilidade do menu a partir de uma leitura atual da sessão.
func _menu_availability() -> Dictionary:
	var a := _menu_continue()
	a["load"] = saves.available()
	a["notice"] = Text.t("menu.saves_notice" if saves.available() else "app.not_saved")
	return a


func _menu_continue() -> Dictionary:
	if session == null:
		return _continue_from_saves()
	var st := _state()
	if not st.is_ok:
		return {"continue": false, "continueReason": Text.t("menu.continue_unreadable"), "readFailed": true}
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
			if saves.available():
				_slots_mode = "new"
				navigate(Router.Route.SLOTS)
			elif session == null:
				_start_new()
			else:
				_open_dialog("discard", "menu.discard_title", "menu.discard_message", "menu.discard_confirm")
		"credits":
			navigate(Router.Route.CREDITS)
		"load":
			_slots_mode = "load"
			navigate(Router.Route.SLOTS)
		"retry_read":
			_refresh_menu()
		"settings":
			_settings_draft = {}
			prefs.last_error = ""
			navigate(Router.Route.SETTINGS)
		# load, settings e tutorial: bloqueados; nunca chegam aqui e são ignorados.


## Retoma a sessão viva: rascunho -> criação; equipe criada -> Início.
func _continue() -> void:
	if session == null:
		# C03: relê o alvo; se mudou (inválido, incerto, sumiu), avisa e
		# atualiza o menu em vez de voltar em silêncio.
		var target := saves.last_info()
		if target.get("reason") == "career_in_two_slots":
			_slots_mode = "load"
			navigate(Router.Route.SLOTS)
		elif target.get("state") == "found" and target["info"]["state"] == "ok":
			_load_from_slot(target["info"]["slot"], 0)
		else:
			_continue_failed()
		return
	var st := _state()
	if not st.is_ok:
		_continue_failed()
		return
	var r := navigate(Router.Route.MANAGER_HOME if st.value.get("phase") == "team_created" else Router.Route.TEAM_CREATION)
	if not r.is_ok:
		_continue_failed()


## C04: Continuar falhou com o menu antes legível. Relê a disponibilidade na
## própria rota (mostra "Tentar ler novamente" se a leitura segue falhando);
## a sessão é mantida.
func _continue_failed() -> void:
	_refresh_menu()
	_menu_error("reason.state_unreadable")


## C04: Início depois da criação. A guarda relê a fase; se a navegação for
## recusada, a tela de criação mostra o motivo e "Tentar novamente" (só
## navegação; a confirmação nunca é reenviada).
func _go_home_from_creation() -> void:
	if router.current != Router.Route.TEAM_CREATION:
		return
	var r := navigate(Router.Route.MANAGER_HOME)
	if not r.is_ok and screen is TeamCreation:
		(screen as TeamCreation).show_transition_failed()


## Prepara a sessão nova; só depois descarta a antiga. Falha: mantém tudo.
func _start_new(slot_id: String = "") -> void:
	if _creating:
		return
	_creating = true
	new_career_requests += 1
	if session != null and _session_career_id == null:
		_creating = false
		_menu_error("reason.identity_failed")  # sem identidade confiável: recusa
		return
	if not slot_id.is_empty() and saves.store.inspect(slot_id).value["state"] != "empty":
		_creating = false  # C03: o slot deixou de estar vazio desde a escolha
		_refresh_slots()
		_screen_error(Text.t("slots.no_longer_empty"))
		return
	var avoid: Array = saves.known_ids()  # C03: IDs de todos os slots legíveis
	if _session_career_id != null and not avoid.has(_session_career_id):
		avoid.append(_session_career_id)
	var identity := IdentityGenerator.generate(_entropy, avoid)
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
	var previous_id: Variant = _session_career_id
	var previous_binding := saves.binding()
	session = composed.value
	_session_career_id = identity.value["careerId"]
	saves.bind_new(slot_id)  # slot reservado só em memória
	var r := navigate(Router.Route.TEAM_CREATION)
	if not r.is_ok:
		session = previous  # nada foi montado: a carreira anterior continua
		_session_career_id = previous_id
		saves.restore_binding(previous_binding)
		_menu_error("reason.compose_failed")
	_creating = false


## Confirmação vinculada à tela e à sessão em que foi aberta (C03).
func _open_dialog(action: String, title: String, message: String, confirm: String) -> void:
	_open_dialog_text(action, Text.t(title), Text.t(message), Text.t(confirm), {})


func _open_dialog_text(action: String, title: String, message: String, confirm: String, payload: Dictionary) -> void:
	_dialog_action = action
	_dialog_payload = payload
	_dialog_binding = {"mount": _mount_serial, "session": session}
	dialog.open(title, message, confirm, Text.t("app.cancel"), true)


func _close_dialog() -> void:
	_dialog_action = ""
	_dialog_binding = {}
	if dialog.is_open():
		dialog.cancel()


func _dialog_valid() -> bool:
	return not _dialog_binding.is_empty() and _dialog_binding["mount"] == _mount_serial \
			and is_same(_dialog_binding["session"], session)


func _on_dialog_confirmed() -> void:
	var action := _dialog_action
	var payload := _dialog_payload
	var valid := _dialog_valid()
	_dialog_action = ""
	_dialog_binding = {}
	_dialog_payload = {}
	if not valid:
		return  # confirmação atrasada: outra tela ou outra sessão
	match action:
		"use":
			if router.current == Router.Route.SLOTS:
				_start_new(payload["slot"])
		"load":
			if router.current == Router.Route.SLOTS:
				_load_from_slot(payload["slot"], payload["generation"], payload["chosen"])
		"delete":
			if router.current == Router.Route.SLOTS:
				_delete_slot(payload["slot"])
		"save_elsewhere":
			if saves.available():
				saves.save(session, payload["slot"])
				_push_save_status()
		"discard":
			if router.current == Router.Route.MAIN_MENU:
				_start_new()
		"settings_discard":
			if router.current == Router.Route.SETTINGS:
				_settings_draft = {}
				navigate(Router.Route.MAIN_MENU)
		"settings_reset":
			if router.current == Router.Route.SETTINGS:
				# Confirmação explícita: autoriza guardar e substituir um arquivo inválido.
				_settings_apply(Prefs.defaults(), true)
		"settings_replace":
			if router.current == Router.Route.SETTINGS:
				_settings_apply(payload["draft"], true)
		"settings_temp":
			if router.current == Router.Route.SETTINGS:
				prefs.apply_temporary(payload["draft"])
				_settings_after_apply(true)
		"quit":
			_quit.call()


## Relê a disponibilidade e reconstrói o menu na mesma rota (C03). Não
## recria a sessão nem envia comandos.
func _refresh_menu() -> void:
	if screen is MainMenu:
		(screen as MainMenu).setup(_menu_availability())
		screen.set_insets(_insets)
		(screen as MainMenu).focus_first()


## Erro na rota atual (menu ou slots), sem trocar de tela (C06).
func _menu_error(key: String) -> void:
	_screen_error("%s: %s" % [Text.t("app.error"), Text.t(key)])


# --- DEV-008: salvamentos e slots ------------------------------------------

## "Continuar" sem sessão viva: o slot do commit mais recente, se válido.
func _continue_from_saves() -> Dictionary:
	var target := saves.last_info()
	if target.get("state", "none") == "none":
		return {"continue": false, "continueReason": Text.t("menu.continue_no_saves" if saves.available() else "menu.continue_none")}
	if target.get("reason") == "career_in_two_slots":  # DEV-026A §4.8: a escolha é na tela de slots
		return {"continue": true, "continueReason": Text.t("menu.continue_two_slots")}
	if target["state"] == "uncertain":  # C02: nunca escolher sozinho
		return {"continue": false, "continueReason": Text.t("menu.continue_uncertain")}
	var last: Dictionary = target["info"]
	var n := SlotStore.slot_index(last["slot"])
	if last["locked"] and last["newestLoads"]:
		return {"continue": false, "continueReason": Text.t("menu.continue_locked") % n}
	if last["state"] != "ok":
		return {"continue": false, "continueReason": Text.t("menu.continue_last_bad") % [n, Text.t("slots.state_" + last["state"]).to_lower()]}
	var lines := SaveCoordinator.summary_lines(last["summary"])
	return {"continue": true, "continueReason": Text.t("menu.continue_last") % [lines[0] if not lines.is_empty() else "", n]}


func _save_now() -> void:
	if session == null or not saves.available():
		return
	var r := saves.save(session)
	_push_save_status()
	if not r.is_ok and r.context.get("reason") in ["slot_incompatible", "slot_unknown_copy"]:
		_offer_free_slot()


## O slot da sessão tem uma cópia de outra versão, que não se apaga: oferece um
## slot vazio (DEV-026A §4.8). Sem vazio, fica o motivo já mostrado.
func _offer_free_slot() -> void:
	var free := saves.free_slot()
	if free.is_empty() or dialog.is_open():
		return
	var n := SlotStore.slot_index(free)
	_open_dialog_text("save_elsewhere", Text.t("save.elsewhere_title"), Text.t("save.elsewhere_message") % [SlotStore.slot_index(saves.slot), n],
			Text.t("save.elsewhere_confirm") % n, {"slot": free})


func _push_save_status() -> void:
	if screen != null and screen.has_method("set_save_status"):
		screen.set_save_status(saves.status(session))


func _on_slot_action(action: String, slot_id: String) -> void:
	if _creating or dialog.is_open() or router.current != Router.Route.SLOTS or router.is_busy():
		return
	var info := saves.slot_info(slot_id)
	if info.is_empty():
		return
	var n := SlotStore.slot_index(slot_id)
	var dirty := saves.is_dirty(session)
	match action:
		"use":
			if info["state"] != "empty":  # C03: cartão desatualizado (slot preenchido por fora)
				_refresh_slots()
				_screen_error(Text.t("slots.no_longer_empty"))
				return
			if dirty:
				_open_dialog_text("use", Text.t("menu.unsaved_title"), Text.t("menu.unsaved_message"),
						Text.t("menu.discard_confirm"), {"slot": slot_id})
			else:
				_start_new(slot_id)
		"load", "recover", "load_older":
			_ask_load(action, info, n, dirty)
		"delete":
			var msg := Text.t("slots.delete_message")
			if slot_id == saves.slot and session != null:
				msg += "\n\n" + Text.t("slots.delete_active")
			_open_dialog_text("delete", Text.t("slots.delete_title") % n, msg, Text.t("slots.delete_confirm"), {"slot": slot_id})


func _ask_load(action: String, info: Dictionary, n: int, dirty: bool) -> void:
	var loads: bool = info["state"] == "ok" or (info["locked"] and info["newestLoads"])
	var gen: int = 0 if info["state"] == "ok" else info["loadGeneration"]
	if (action == "load") != loads or (action != "load" and gen <= 0):
		return
	var parts := saves.load_notices(info)
	var chosen := not parts.is_empty()
	if action != "load":
		parts.append(Text.t("slots.recover_warning") % [Text.t("slots.state_" + info["state"]).to_lower(), gen])
	if dirty:
		parts.append(Text.t("menu.unsaved_message"))
	if parts.is_empty():
		_load_from_slot(info["slot"], gen)
		return
	_open_dialog_text("load", Text.t("slots.load_title") % n, "\n\n".join(parts), Text.t("slots.load_confirm"),
			{"slot": info["slot"], "generation": gen, "chosen": chosen})


## Carrega e valida a candidata ANTES de substituir a sessão viva. Qualquer
## falha (leitura, validação, navegação) mantém a sessão e o slot anteriores.
func _load_from_slot(slot_id: String, generation: int, chosen: bool = false) -> void:
	var r: Result = saves.store.load_slot(slot_id, generation, chosen)
	var opened := CareerComposition.open(r.value["validated"]) if r.is_ok else r
	r = r if opened.is_ok else opened
	if not r.is_ok:
		_screen_error(Text.t("slots.load_failed") % Text.reason(r.context.get("reason", "")))
		return
	var previous = session
	var previous_id: Variant = _session_career_id
	var previous_binding := saves.binding()
	session = opened.value
	_session_career_id = r.value["validated"].career_id()
	saves.bind_loaded(slot_id, r.value["envelope"], r.value["generation"], r.value["validated"], session)
	var st := _state()
	var to: int = Router.Route.MANAGER_HOME if st.is_ok and st.value.get("phase") == "team_created" else Router.Route.TEAM_CREATION
	var nav := navigate(to)
	if not nav.is_ok:
		session = previous
		_session_career_id = previous_id
		saves.restore_binding(previous_binding)
		_screen_error(Text.t("slots.load_failed") % Text.reason(nav.context.get("reason", "")))


## Exclusão confirmada. Se era o slot da sessão viva, a sessão só é
## encerrada depois do commit lógico da exclusão.
func _delete_slot(slot_id: String) -> void:
	var r: Result = saves.store.delete_slot(slot_id)
	var committed: bool = r.is_ok or r.context.get("committed") == true
	if not committed:
		_screen_error(Text.t("slots.delete_failed"))
		return
	if slot_id == saves.slot:
		session = null
		_session_career_id = null
		saves.clear()
		navigate(Router.Route.MAIN_MENU)
		if not r.is_ok:
			_menu_error("slots.delete_incomplete")
		return
	_refresh_slots()
	if not r.is_ok:
		_screen_error(Text.t("slots.delete_incomplete"))


func _refresh_slots() -> void:
	if screen is Slots:
		var c := saves.slot_cards(_slots_mode, session)
		(screen as Slots).setup(_slots_mode, c["cards"], c["message"])
		screen.set_insets(_insets)
		(screen as Slots).focus_first()


func _screen_error(text: String) -> void:
	if screen is Slots:
		(screen as Slots).show_error(text)
	elif screen is MainMenu:
		(screen as MainMenu).show_error(text)


# --- DEV-009: configurações --------------------------------------------------

## Linhas de situação da tela: [{text, status}]. Motivos sempre traduzidos.
## A falha da última tentativa aparece junto de uma incerteza anterior (C02).
func _settings_status() -> Array:
	var lines: Array = []
	for e: Dictionary in prefs.status_entries():
		lines.append({"text": Text.t(e["key"]), "status": e["level"]})
	if not prefs.last_error.is_empty():
		lines.append({"text": Text.t("settings.state_failed") % Text.reason(prefs.last_error), "status": "critical"})
	return lines


func _settings_apply_requested(draft: Dictionary) -> void:
	if dialog.is_open() or router.current != Router.Route.SETTINGS or router.is_busy():
		return
	if not prefs.available():
		_open_dialog_text("settings_temp", Text.t("settings.temp_title"), Text.t("settings.temp_message"),
				Text.t("settings.temp_confirm"), {"draft": draft})
	elif prefs.needs_replace_confirmation():
		_open_dialog_text("settings_replace", Text.t("settings.replace_title"), Text.t("settings.replace_message"),
				Text.t("settings.replace_confirm"), {"draft": draft})
	else:
		_settings_apply(draft, false)


## Grava e aplica. Falha antes do commit: nada muda e o rascunho continua na
## tela. Sucesso ou indeterminado DESTA tentativa: as preferências passam a
## valer (C02: uma incerteza anterior não decide pelo resultado atual).
func _settings_apply(draft: Dictionary, replace_invalid: bool) -> void:
	var r := prefs.apply(draft, replace_invalid)
	var applied: bool = r.is_ok or r.context.get("indeterminate") == true
	if not applied:
		_settings_draft = draft.duplicate()
	_settings_after_apply(applied)


func _settings_after_apply(applied: bool) -> void:
	if applied:
		_settings_draft = {}
		_apply_effective()
	if screen is Settings:
		_settings_focus = (screen as Settings).focused_key()
	_rebuild_current()


## Efeitos das preferências efetivas. Não toca sessão, slot, sequência nem RNG.
func _apply_effective() -> void:
	var p := prefs.confirmed
	LocalizationSetup.Locale.set_language(p["language"])
	ThemeFactory.apply_profile(self, PROFILE_OF[p["textSize"]])
	if _effects != null:
		_effects.apply(p)


## Reconstrói só a apresentação da rota atual (mesma rota, sem navegar):
## invalida confirmações abertas, preserva rolagem e o foco quando possível.
func _rebuild_current() -> void:
	var scroll := 0
	if screen != null and "shell" in screen and screen.shell != null:
		scroll = screen.shell.content_scroll.scroll_vertical
	if not _mount(router.current):
		return
	if "shell" in screen and screen.shell != null:
		screen.shell.content_scroll.set_deferred(&"scroll_vertical", scroll)
	if screen is Settings and not _settings_focus.is_empty():
		(screen as Settings).focus_key.call_deferred(_settings_focus)


func _settings_back() -> void:
	if dialog.is_open() or router.current != Router.Route.SETTINGS:
		return
	if screen is Settings and (screen as Settings).is_edited():
		_open_dialog("settings_discard", "settings.discard_title", "settings.discard_message", "settings.discard_confirm")
		return
	_settings_draft = {}
	navigate(Router.Route.MAIN_MENU)
