extends RefCounted
## Monta a tela de cada rota e liga os sinais às partes do controlador raiz
## (DEV-027A §4.1). A sessão é injetada; nada é criado aqui. As ligações morrem
## com a tela.

const Router := preload("res://ui/navigation/app_router.gd")
const MainMenu := preload("res://ui/screens/main_menu/main_menu_screen.gd")
const Credits := preload("res://ui/screens/credits/credits_screen.gd")
const TeamCreation := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const ManagerHome := preload("res://ui/screens/manager_home/manager_home_screen.gd")
const Slots := preload("res://ui/screens/slots/slots_screen.gd")
const Settings := preload("res://ui/screens/settings/settings_screen.gd")
const Context := preload("res://ui/composition/app_context.gd")
const Confirmations := preload("res://ui/composition/confirmations.gd")
const CareerFlow := preload("res://ui/composition/career_flow.gd")
const SlotsFlow := preload("res://ui/composition/slots_flow.gd")
const TimeFlow := preload("res://ui/composition/time_flow.gd")
const SettingsFlow := preload("res://ui/composition/settings_flow.gd")

var _ctx: Context
var _confirmations: Confirmations
var _career: CareerFlow
var _slots: SlotsFlow
var _settings: SettingsFlow
var _time: TimeFlow
var _back_to_menu: Callable


func _init(context: Context, confirmations: Confirmations, career: CareerFlow, slots: SlotsFlow, settings: SettingsFlow, time: TimeFlow, back_to_menu: Callable) -> void:
	_ctx = context
	_confirmations = confirmations
	_career = career
	_slots = slots
	_settings = settings
	_time = time
	_back_to_menu = back_to_menu


func build(route: int) -> Control:
	match route:
		Router.Route.MAIN_MENU:
			var m := MainMenu.new()
			m.setup(_career.menu_availability())
			m.action_requested.connect(_career.on_menu_action)
			return m
		Router.Route.CREDITS:
			var c := Credits.new()
			c.setup()
			c.main_menu_requested.connect(_back_to_menu)
			return c
		Router.Route.TEAM_CREATION:
			if _ctx.session == null:
				return null
			var t := TeamCreation.new()
			t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			t.setup(_ctx.session)
			t.team_created.connect(func(_s: Dictionary) -> void: _career.go_home_from_creation())
			t.home_requested.connect(_career.go_home_from_creation)
			t.main_menu_requested.connect(_back_to_menu)
			t.save_requested.connect(_slots.save_now)
			t.changed.connect(_slots.push_save_status)
			t.set_save_status(_ctx.saves.status(_ctx.session))
			return t
		Router.Route.MANAGER_HOME:
			if _ctx.session == null:
				return null
			var hm := ManagerHome.new()
			hm.last_advance = _ctx.last_advance
			hm.setup(_ctx.session, _ctx.areas, _ctx.area_router, _ctx.names)
			hm.main_menu_requested.connect(_back_to_menu)
			hm.save_requested.connect(_slots.save_now)
			hm.advance_requested.connect(_time.advance)
			hm.state_changed.connect(_slots.push_save_status)
			hm.confirm_requested.connect(_confirmations.open_for_panel)
			hm.set_save_status(_ctx.saves.status(_ctx.session))
			return hm
		Router.Route.SLOTS:
			var sl := Slots.new()
			var c := _ctx.saves.slot_cards(_ctx.slots_mode, _ctx.session)
			sl.setup(_ctx.slots_mode, c["cards"], c["message"])
			sl.action_requested.connect(_slots.on_slot_action)
			sl.main_menu_requested.connect(_back_to_menu)
			return sl
		Router.Route.SETTINGS:
			var se := Settings.new()
			se.setup(_ctx.prefs.confirmed, _ctx.settings_draft, _settings.status_lines(), _ctx.prefs.can_reapply(),
					_ctx.prefs.available() and _ctx.prefs.offers_temporary())
			se.apply_requested.connect(_settings.apply_requested)
			se.temporary_requested.connect(_settings.temporary_requested)
			se.reset_requested.connect(_settings.reset_requested)
			se.back_requested.connect(_settings.back)
			return se
	return null
