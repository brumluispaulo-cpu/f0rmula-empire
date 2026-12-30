extends RefCounted
## FIXTURE DE TESTE (DEV-030A) — o aplicativo inteiro com um save, uma equipe criada e o
## avanço do tempo pela tela, com falha opcional num passo.

const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const PrefStore := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const FaultyFs := preload("res://tests/fixtures/saves/faulty_fs.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiLoading := preload("res://ui/components/ui_loading.gd")
const Router := preload("res://ui/navigation/app_router.gd")


## A mesma sessão por dentro, com o passo número `break_at` do calendário recusado
## (0 = nenhum), consultas que falham e um aviso antes de cada passo.
class Breaking:
	extends "res://core/application/career/career_session.gd"
	var steps := 0
	var break_at := 0
	var failing_queries: Array[String] = []
	var before_step := Callable()
	var blocked := false

	func _init(real: RefCounted) -> void:
		_app = real._app
		_catalog_version = real._catalog_version
		_index = real._index
		_modules = real._modules
		_cross_check = real._cross_check

	func is_blocked() -> bool:
		return blocked or super()

	func heal() -> void:
		failing_queries.clear()

	func execute(command: Command) -> Result:
		if command.type == "calendar:step":
			steps += 1
			if before_step.is_valid():
				before_step.call()
			if steps == break_at:
				return Result.failure(Result.INTERNAL_ERROR, {"reason": "probe_step_failure"})
		return super(command)

	func query(q: Query) -> Result:
		if failing_queries.has(q.type):
			return Result.failure(Result.INTERNAL_ERROR, {"reason": "probe_query_failure"})
		return super(q)


var h
var fx
var app
var root := ""
var store


## slots: número -> snapshot gravado antes de abrir. `load_slot`: qual abrir (0 = nenhum).
static func open(slots: Dictionary = {}, load_slot: int = 0, size: Vector2i = Vector2i(1280, 720), profile: int = Fx.Tokens.Profile.NORMAL,
		language: String = "pt_BR") -> RefCounted:
	var a := new()
	a.root = SF.new_root()
	a.store = SF.store(a.root)
	for n: int in slots:
		a.store.write_snapshot("slot:%d" % n, slots[n])
	a.h = Fx.Harness.create(size, profile)
	a.fx = Fx.new(null, a.store)
	a.app = a.fx.app
	var prefs := PrefStore.new(FaultyFs.new(), a.root + "/preferences")
	var chosen := Prefs.defaults()
	chosen["language"] = language
	chosen["textSize"] = ["small", "normal", "large"][profile]
	prefs.save_prefs(chosen)
	a.app.configure_preferences(prefs, null)
	a.h.host.add_child(a.app)
	await a.h.settle(4)
	if load_slot > 0:
		await a.load_slot(load_slot)
	return a


## Com uma equipe criada no slot 1 e aberta.
static func created(seed_value: int = 11, size: Vector2i = Vector2i(1280, 720), profile: int = Fx.Tokens.Profile.NORMAL,
		language: String = "pt_BR") -> RefCounted:
	return await open({1: SF.created_snapshot(seed_value)}, 1, size, profile, language)


func load_slot(n: int) -> void:
	await fx.menu_press(h, "load")
	app.screen.buttons["load|slot:%d" % n].activated.emit()
	await h.settle(3)
	if app.dialog.is_open():
		await confirm()


func confirm() -> void:
	app.dialog.confirm_button.activated.emit()
	await h.settle(3)


func menu() -> void:
	app.navigate(Router.Route.MAIN_MENU)
	await h.settle(3)


## Troca a sessão por uma que falha no passo `at`, a mesma por dentro.
func break_step(at: int) -> Breaking:
	var s := Breaking.new(app.session)
	s.break_at = at
	app._ctx.session = s
	app.screen.session = s
	app.screen.panel.session = s
	return s


func now() -> Dictionary:
	return D.position(app.session)


func snapshot() -> Dictionary:
	return app.session.capture_snapshot().value


func advancing() -> bool:
	return app._ctx.advancing


func loading() -> UiLoading:
	for c in app.get_children():
		if c is UiLoading and not c.is_queued_for_deletion():
			return c
	return null


## Toca no rodapé e espera o fim. `mode`: "turn" ou "month".
func advance(mode: String = "turn") -> Dictionary:
	(app.screen.turn_button if mode == "turn" else app.screen.month_button).activated.emit()
	await finish()
	return app._ctx.last_advance


func finish() -> void:
	for i in 2000:
		if not advancing():
			break
		await h.host.get_tree().process_frame
	await h.settle(2)


## Toca e segura o avanço parado entre dois passos, com `steps` já dados.
func hold(mode: String, steps: int = 1) -> void:
	var s: RefCounted = break_step(0)
	(app.screen.turn_button if mode == "turn" else app.screen.month_button).activated.emit()
	for i in 600:
		if s.steps >= steps:
			break
		await h.host.get_tree().process_frame
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await h.settle(3)


func resume() -> void:
	app.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await finish()


func labels(node: Node = null) -> Array:
	return Fx.Harness.find_all(node if node != null else app.screen, "Label").filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(
			func(l: Label) -> String: return l.text)


func text(node: Node = null) -> String:
	return "\n".join(labels(node))


## O mesmo save, com `hours` por turno, `turns` vezes, sem tela.
static func twin(snapshot_value: Dictionary, turns: int = 1, hours: int = 72) -> RefCounted:
	var s: RefCounted = Composition.restore(snapshot_value).value
	for i in turns:
		D.turn(s, hours)
	return s


func close() -> void:
	h.dispose()
	SF.wipe(root)
