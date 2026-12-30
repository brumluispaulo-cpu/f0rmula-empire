extends RefCounted
## Fluxo da carreira (DEV-027A §4.1): menu principal, nova carreira, continuar,
## carregar e a troca da sessão viva. Parte do controlador raiz.
##
## - Nova carreira: gera careerId e seed com a fonte de entropia local e compõe a
##   sessão ANTES de descartar a antiga; qualquer falha mantém a antiga e a rota.
## - Carregar valida a candidata (restauração completa) antes de substituir a viva.
## - A sessão só troca pelas funções do contexto. Telas são reconhecidas pelo tipo;
##   navegar e mostrar erro chegam como chamadas do controlador.

const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Text := preload("res://ui/screens/app_text.gd")
const MainMenu := preload("res://ui/screens/main_menu/main_menu_screen.gd")
const TeamCreation := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const Context := preload("res://ui/composition/app_context.gd")
const Confirmations := preload("res://ui/composition/confirmations.gd")
const CareerComposition := preload("res://ui/composition/career_composition.gd")
const IdentityGenerator := preload("res://ui/composition/career_identity_generator.gd")
const SaveCoordinator := preload("res://ui/composition/save_coordinator.gd")
const SlotStore := preload("res://persistence/saves/local_slot_store.gd")

## Ações de confirmação que esta parte executa.
const ACTIONS: Array[String] = ["discard"]

var new_career_requests := 0
var entropy: RefCounted = null
## (careerId, seed) -> Result(CareerSession)
var compose: Callable
## Relê os cartões dos slots; ligada pelo controlador (slots_flow depende desta parte).
var refresh_slots: Callable
var _ctx: Context
var _confirmations: Confirmations
var _navigate: Callable
var _show_error: Callable


func _init(context: Context, confirmations: Confirmations, navigate: Callable, show_error: Callable) -> void:
	_ctx = context
	_confirmations = confirmations
	_navigate = navigate
	_show_error = show_error


func confirmed(action: String, _payload: Dictionary) -> void:
	match action:
		"discard":
			if _ctx.router.current == Router.Route.MAIN_MENU:
				start_new()


## Disponibilidade do menu a partir de uma leitura atual da sessão.
func menu_availability() -> Dictionary:
	var a := _menu_continue()
	a["load"] = _ctx.saves.available()
	a["notice"] = Text.t("menu.saves_notice" if _ctx.saves.available() else "app.not_saved")
	return a


func _menu_continue() -> Dictionary:
	if _ctx.session == null:
		return _continue_from_saves()
	var st := state()
	if not st.is_ok:
		return {"continue": false, "continueReason": Text.t("menu.continue_unreadable"), "readFailed": true}
	if st.value.get("phase") == "team_created":
		return {"continue": true, "continueReason": Text.t("menu.continue_created") % st.value["team"]["name"]}
	return {"continue": true, "continueReason": Text.t("menu.continue_draft")}


func state() -> Result:
	var q := Query.create(H.QRY_GET_STATE)
	if not q.is_ok:
		return q
	var r: Result = _ctx.session.query(q.value)
	if r.is_ok and typeof(r.value) != TYPE_DICTIONARY:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "state_unreadable"})
	return r


func on_menu_action(id: String) -> void:
	if _ctx.creating or _ctx.advancing or _confirmations.is_open() or _ctx.router.current != Router.Route.MAIN_MENU or _ctx.router.is_busy():
		return
	match id:
		"continue":
			continue_career()
		"new":
			if _ctx.saves.available():
				_ctx.slots_mode = "new"
				_navigate.call(Router.Route.SLOTS)
			elif _ctx.session == null:
				start_new()
			else:
				_confirmations.open("discard", "menu.discard_title", "menu.discard_message", "menu.discard_confirm")
		"credits":
			_navigate.call(Router.Route.CREDITS)
		"load":
			_ctx.slots_mode = "load"
			_navigate.call(Router.Route.SLOTS)
		"retry_read":
			refresh_menu()
		"settings":
			_ctx.settings_draft = {}
			_ctx.prefs.last_error = ""
			_navigate.call(Router.Route.SETTINGS)
		# load, settings e tutorial: bloqueados; nunca chegam aqui e são ignorados.


## Retoma a sessão viva: rascunho -> criação; equipe criada -> Início.
func continue_career() -> void:
	if _ctx.session == null:
		# C03: relê o alvo; se mudou (inválido, incerto, sumiu), avisa e
		# atualiza o menu em vez de voltar em silêncio.
		var target := _ctx.saves.last_info()
		if target.get("reason") == "career_in_two_slots":
			_ctx.slots_mode = "load"
			_navigate.call(Router.Route.SLOTS)
		elif target.get("state") == "found" and target["info"]["state"] == "ok":
			load_from_slot(target["info"]["slot"], 0)
		else:
			_continue_failed()
		return
	var st := state()
	if not st.is_ok:
		_continue_failed()
		return
	var r: Result = _navigate.call(Router.Route.MANAGER_HOME if st.value.get("phase") == "team_created" else Router.Route.TEAM_CREATION)
	if not r.is_ok:
		_continue_failed()


## C04: Continuar falhou com o menu antes legível. Relê a disponibilidade na
## própria rota (mostra "Tentar ler novamente" se a leitura segue falhando);
## a sessão é mantida.
func _continue_failed() -> void:
	refresh_menu()
	menu_error("reason.state_unreadable")


## C04: Início depois da criação. A guarda relê a fase; se a navegação for
## recusada, a tela de criação mostra o motivo e "Tentar novamente" (só
## navegação; a confirmação nunca é reenviada).
func go_home_from_creation() -> void:
	if _ctx.router.current != Router.Route.TEAM_CREATION:
		return
	var r: Result = _navigate.call(Router.Route.MANAGER_HOME)
	if not r.is_ok and _ctx.screen is TeamCreation:
		(_ctx.screen as TeamCreation).show_transition_failed()


## Prepara a sessão nova; só depois descarta a antiga. Falha: mantém tudo.
func start_new(slot_id: String = "") -> void:
	if _ctx.creating or _ctx.advancing:
		return
	_ctx.creating = true
	new_career_requests += 1
	if _ctx.session != null and _ctx.career_id == null:
		_ctx.creating = false
		menu_error("reason.identity_failed")  # sem identidade confiável: recusa
		return
	if not slot_id.is_empty() and _ctx.saves.store.inspect(slot_id).value["state"] != "empty":
		_ctx.creating = false  # C03: o slot deixou de estar vazio desde a escolha
		refresh_slots.call()
		_show_error.call(Text.t("slots.no_longer_empty"))
		return
	var avoid: Array = _ctx.saves.known_ids()  # C03: IDs de todos os slots legíveis
	if _ctx.career_id != null and not avoid.has(_ctx.career_id):
		avoid.append(_ctx.career_id)
	var identity := IdentityGenerator.generate(entropy, avoid)
	if not identity.is_ok:
		_ctx.creating = false
		menu_error("reason.identity_failed")
		return
	var composed: Result = compose.call(identity.value["careerId"], identity.value["seed"])
	if not composed.is_ok or composed.value == null:
		_ctx.creating = false
		menu_error("reason.compose_failed")
		return
	var previous := _ctx.swap_session(composed.value, identity.value["careerId"])
	_ctx.saves.bind_new(slot_id)  # slot reservado só em memória
	var r: Result = _navigate.call(Router.Route.TEAM_CREATION)
	if not r.is_ok:
		_ctx.restore_session(previous)  # nada foi montado: a carreira anterior continua
		menu_error("reason.compose_failed")
	_ctx.creating = false


## Relê a disponibilidade e reconstrói o menu na mesma rota (C03). Não
## recria a sessão nem envia comandos.
func refresh_menu() -> void:
	if _ctx.screen is MainMenu:
		(_ctx.screen as MainMenu).setup(menu_availability())
		_ctx.screen.set_insets(_ctx.insets)
		(_ctx.screen as MainMenu).focus_first()


## Erro na rota atual (menu ou slots), sem trocar de tela (C06).
func menu_error(key: String) -> void:
	_show_error.call("%s: %s" % [Text.t("app.error"), Text.t(key)])


## "Continuar" sem sessão viva: o slot do commit mais recente, se válido.
func _continue_from_saves() -> Dictionary:
	var target := _ctx.saves.last_info()
	if target.get("state", "none") == "none":
		return {"continue": false, "continueReason": Text.t("menu.continue_no_saves" if _ctx.saves.available() else "menu.continue_none")}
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


## Carrega e valida a candidata ANTES de substituir a sessão viva. Qualquer
## falha (leitura, validação, navegação) mantém a sessão e o slot anteriores.
func load_from_slot(slot_id: String, generation: int, chosen: bool = false) -> void:
	if _ctx.advancing:
		return
	var r: Result = _ctx.saves.store.load_slot(slot_id, generation, chosen)
	var opened := CareerComposition.open(r.value["validated"]) if r.is_ok else r
	r = r if opened.is_ok else opened
	if not r.is_ok:
		_show_error.call(Text.t("slots.load_failed") % Text.reason(r.context.get("reason", "")))
		return
	var previous := _ctx.swap_session(opened.value, r.value["validated"].career_id())
	_ctx.saves.bind_loaded(slot_id, r.value["envelope"], r.value["generation"], r.value["validated"], _ctx.session)
	var st := state()
	var to: int = Router.Route.MANAGER_HOME if st.is_ok and st.value.get("phase") == "team_created" else Router.Route.TEAM_CREATION
	var nav: Result = _navigate.call(to)
	if not nav.is_ok:
		_ctx.restore_session(previous)
		_show_error.call(Text.t("slots.load_failed") % Text.reason(nav.context.get("reason", "")))
