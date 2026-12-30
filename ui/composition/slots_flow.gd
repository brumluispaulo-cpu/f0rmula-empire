extends RefCounted
## Tela de slots, salvar e estado do salvamento (DEV-027A §4.1). Parte do
## controlador raiz. O SaveCoordinator guarda o slot e o último salvamento; a
## tela só pede. Descartar progresso NÃO salvo pede confirmação.

const Result := preload("res://core/contracts/result.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Slots := preload("res://ui/screens/slots/slots_screen.gd")
const Context := preload("res://ui/composition/app_context.gd")
const Confirmations := preload("res://ui/composition/confirmations.gd")
const CareerFlow := preload("res://ui/composition/career_flow.gd")
const SlotStore := preload("res://persistence/saves/local_slot_store.gd")

## Ações de confirmação que esta parte executa.
const ACTIONS: Array[String] = ["use", "load", "delete", "save_elsewhere"]

var _ctx: Context
var _confirmations: Confirmations
var _career: CareerFlow
var _navigate: Callable
var _show_error: Callable


func _init(context: Context, confirmations: Confirmations, career: CareerFlow, navigate: Callable, show_error: Callable) -> void:
	_ctx = context
	_confirmations = confirmations
	_career = career
	_navigate = navigate
	_show_error = show_error


func confirmed(action: String, payload: Dictionary) -> void:
	match action:
		"use":
			if _ctx.router.current == Router.Route.SLOTS:
				_career.start_new(payload["slot"])
		"load":
			if _ctx.router.current == Router.Route.SLOTS:
				_career.load_from_slot(payload["slot"], payload["generation"], payload["chosen"])
		"delete":
			if _ctx.router.current == Router.Route.SLOTS:
				_delete_slot(payload["slot"])
		"save_elsewhere":
			if _ctx.saves.available():
				_ctx.saves.save(_ctx.session, payload["slot"])
				push_save_status()


func save_now() -> void:
	if _ctx.advancing or _ctx.session == null or not _ctx.saves.available():
		return
	var r := _ctx.saves.save(_ctx.session)
	push_save_status()
	if not r.is_ok and r.context.get("reason") in ["slot_incompatible", "slot_unknown_copy"]:
		_offer_free_slot()


## O slot da sessão tem uma cópia de outra versão, que não se apaga: oferece um
## slot vazio (DEV-026A §4.8). Sem vazio, fica o motivo já mostrado.
func _offer_free_slot() -> void:
	var free := _ctx.saves.free_slot()
	if free.is_empty() or _confirmations.is_open():
		return
	var n := SlotStore.slot_index(free)
	_confirmations.open_text("save_elsewhere", Text.t("save.elsewhere_title"), Text.t("save.elsewhere_message") % [SlotStore.slot_index(_ctx.saves.slot), n],
			Text.t("save.elsewhere_confirm") % n, {"slot": free})


func push_save_status() -> void:
	if _ctx.screen != null and _ctx.screen.has_method("set_save_status"):
		_ctx.screen.set_save_status(_ctx.saves.status(_ctx.session))


func on_slot_action(action: String, slot_id: String) -> void:
	if _ctx.creating or _ctx.advancing or _confirmations.is_open() or _ctx.router.current != Router.Route.SLOTS or _ctx.router.is_busy():
		return
	var info := _ctx.saves.slot_info(slot_id)
	if info.is_empty():
		return
	var n := SlotStore.slot_index(slot_id)
	var dirty := _ctx.saves.is_dirty(_ctx.session)
	match action:
		"use":
			if info["state"] != "empty":  # C03: cartão desatualizado (slot preenchido por fora)
				refresh_slots()
				_show_error.call(Text.t("slots.no_longer_empty"))
				return
			if dirty:
				_confirmations.open_text("use", Text.t("menu.unsaved_title"), Text.t("menu.unsaved_message"),
						Text.t("menu.discard_confirm"), {"slot": slot_id})
			else:
				_career.start_new(slot_id)
		"load", "recover", "load_older":
			_ask_load(action, info, n, dirty)
		"delete":
			var msg := Text.t("slots.delete_message")
			if slot_id == _ctx.saves.slot and _ctx.session != null:
				msg += "\n\n" + Text.t("slots.delete_active")
			_confirmations.open_text("delete", Text.t("slots.delete_title") % n, msg, Text.t("slots.delete_confirm"), {"slot": slot_id})


func _ask_load(action: String, info: Dictionary, n: int, dirty: bool) -> void:
	var loads: bool = info["state"] == "ok" or (info["locked"] and info["newestLoads"])
	var gen: int = 0 if info["state"] == "ok" else info["loadGeneration"]
	if (action == "load") != loads or (action != "load" and gen <= 0):
		return
	var parts := _ctx.saves.load_notices(info)
	var chosen := not parts.is_empty()
	if action != "load":
		parts.append(Text.t("slots.recover_warning") % [Text.t("slots.state_" + info["state"]).to_lower(), gen])
	if dirty:
		parts.append(Text.t("menu.unsaved_message"))
	if parts.is_empty():
		_career.load_from_slot(info["slot"], gen)
		return
	_confirmations.open_text("load", Text.t("slots.load_title") % n, "\n\n".join(parts), Text.t("slots.load_confirm"),
			{"slot": info["slot"], "generation": gen, "chosen": chosen})


## Exclusão confirmada. Se era o slot da sessão viva, a sessão só é
## encerrada depois do commit lógico da exclusão.
func _delete_slot(slot_id: String) -> void:
	var r: Result = _ctx.saves.store.delete_slot(slot_id)
	var committed: bool = r.is_ok or r.context.get("committed") == true
	if not committed:
		_show_error.call(Text.t("slots.delete_failed"))
		return
	if slot_id == _ctx.saves.slot:
		_ctx.end_session()
		_navigate.call(Router.Route.MAIN_MENU)
		if not r.is_ok:
			_career.menu_error("slots.delete_incomplete")
		return
	refresh_slots()
	if not r.is_ok:
		_show_error.call(Text.t("slots.delete_incomplete"))


func refresh_slots() -> void:
	if _ctx.screen is Slots:
		var c := _ctx.saves.slot_cards(_ctx.slots_mode, _ctx.session)
		(_ctx.screen as Slots).setup(_ctx.slots_mode, c["cards"], c["message"])
		_ctx.screen.set_insets(_ctx.insets)
		(_ctx.screen as Slots).focus_first()
