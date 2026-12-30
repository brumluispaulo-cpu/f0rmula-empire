extends RefCounted
## Configurações (DEV-027A §4.1; DEV-009): rascunho, aplicação e efeitos. Parte
## do controlador raiz. Aplicar, cancelar, abrir ou fechar nunca tocam sessão,
## slot, sequência nem RNG.

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const Result := preload("res://core/contracts/result.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Settings := preload("res://ui/screens/settings/settings_screen.gd")
const Context := preload("res://ui/composition/app_context.gd")
const Confirmations := preload("res://ui/composition/confirmations.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")

const PROFILE_OF := {"small": Tokens.Profile.SMALL, "normal": Tokens.Profile.NORMAL, "large": Tokens.Profile.LARGE}
## Ações de confirmação que esta parte executa.
const ACTIONS: Array[String] = ["settings_discard", "settings_reset", "settings_replace", "settings_temp"]

var effects: RefCounted = null  # PlatformEffects ou null (testes sem efeitos)
var _ctx: Context
var _confirmations: Confirmations
var _host: Control  # quem recebe o tema
var _navigate: Callable
var _rebuild: Callable


func _init(context: Context, confirmations: Confirmations, host: Control, navigate: Callable, rebuild: Callable) -> void:
	_ctx = context
	_confirmations = confirmations
	_host = host
	_navigate = navigate
	_rebuild = rebuild


func confirmed(action: String, payload: Dictionary) -> void:
	if _ctx.advancing or _ctx.router.current != Router.Route.SETTINGS:
		return
	match action:
		"settings_discard":
			_ctx.settings_draft = {}
			_navigate.call(Router.Route.MAIN_MENU)
		"settings_reset":
			# Confirmação explícita: autoriza guardar e substituir um arquivo inválido.
			_apply(Prefs.defaults(), true)
		"settings_replace":
			_apply(payload["draft"], true)
		"settings_temp":
			_ctx.prefs.apply_temporary(payload["draft"])
			_after_apply(true)


func temporary_requested(draft: Dictionary) -> void:
	if not _confirmations.is_open() and _ctx.router.current == Router.Route.SETTINGS:
		_confirmations.open_text("settings_temp", Text.t("settings.temp_title"), Text.t("settings.temp_failed_message"),
				Text.t("settings.temp_confirm"), {"draft": draft})


func reset_requested() -> void:
	_confirmations.open("settings_reset", "settings.reset_title", "settings.reset_message", "settings.reset_confirm")


## Linhas de situação da tela: [{text, status}]. Motivos sempre traduzidos.
## A falha da última tentativa aparece junto de uma incerteza anterior (C02).
func status_lines() -> Array:
	var lines: Array = []
	for e: Dictionary in _ctx.prefs.status_entries():
		lines.append({"text": Text.t(e["key"]), "status": e["level"]})
	if not _ctx.prefs.last_error.is_empty():
		lines.append({"text": Text.t("settings.state_failed") % Text.reason(_ctx.prefs.last_error), "status": "critical"})
	return lines


func apply_requested(draft: Dictionary) -> void:
	if _ctx.advancing or _confirmations.is_open() or _ctx.router.current != Router.Route.SETTINGS or _ctx.router.is_busy():
		return
	if not _ctx.prefs.available():
		_confirmations.open_text("settings_temp", Text.t("settings.temp_title"), Text.t("settings.temp_message"),
				Text.t("settings.temp_confirm"), {"draft": draft})
	elif _ctx.prefs.needs_replace_confirmation():
		_confirmations.open_text("settings_replace", Text.t("settings.replace_title"), Text.t("settings.replace_message"),
				Text.t("settings.replace_confirm"), {"draft": draft})
	else:
		_apply(draft, false)


## Grava e aplica. Falha antes do commit: nada muda e o rascunho continua na
## tela. Sucesso ou indeterminado DESTA tentativa: as preferências passam a
## valer (C02: uma incerteza anterior não decide pelo resultado atual).
func _apply(draft: Dictionary, replace_invalid: bool) -> void:
	var r := _ctx.prefs.apply(draft, replace_invalid)
	var applied: bool = r.is_ok or r.context.get("indeterminate") == true
	if not applied:
		_ctx.settings_draft = draft.duplicate()
	_after_apply(applied)


func _after_apply(applied: bool) -> void:
	if applied:
		_ctx.settings_draft = {}
		_apply_effective()
	if _ctx.screen is Settings:
		_ctx.settings_focus = (_ctx.screen as Settings).focused_key()
	_rebuild.call()


## Efeitos das preferências efetivas. Não toca sessão, slot, sequência nem RNG.
func _apply_effective() -> void:
	var p := _ctx.prefs.confirmed
	LocalizationSetup.Locale.set_language(p["language"])
	ThemeFactory.apply_profile(_host, PROFILE_OF[p["textSize"]])
	if effects != null:
		effects.apply(p)


func back() -> void:
	if _ctx.advancing or _confirmations.is_open() or _ctx.router.current != Router.Route.SETTINGS:
		return
	if _ctx.screen is Settings and (_ctx.screen as Settings).is_edited():
		_confirmations.open("settings_discard", "settings.discard_title", "settings.discard_message", "settings.discard_confirm")
		return
	_ctx.settings_draft = {}
	_navigate.call(Router.Route.MAIN_MENU)
