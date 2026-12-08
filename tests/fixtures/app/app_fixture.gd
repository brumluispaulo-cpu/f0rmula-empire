extends RefCounted
## Montagem do controlador raiz para testes e prévias (DEV-007): entropia
## roteirizada, composição real (CareerComposition) com espião de chamadas e
## falha opcional, e saída registrada em vez de encerrar o processo.

const AppRoot := preload("res://ui/composition/app_root.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const Entropy := preload("res://tests/fixtures/app/scripted_entropy.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

var app: Control
var entropy: RefCounted
var compose_calls: Array = []
var quit_calls := 0
var fail_compose := false
## Se definido, envolve cada sessão composta (ex.: FlakySession).
var wrap: Callable = Callable()


## store: serviço de slots (DEV-008); null = sem armazenamento (DEV-007).
func _init(source: RefCounted = null, store = null) -> void:
	entropy = source if source != null else Entropy.for_careers(8)
	app = AppRoot.new()
	app.configure(entropy, _compose, func() -> void: quit_calls += 1, false, store)


func _compose(career_id: Variant, rng_seed: Variant) -> Result:
	compose_calls.append([career_id, rng_seed])
	if fail_compose:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "probe_compose_failure"})
	var r := Composition.create_new(career_id, rng_seed)
	if r.is_ok and wrap.is_valid():
		return Result.success(wrap.call(r.value))
	return r


## Abre o controlador raiz num harness: [h, fixture].
static func open(size: Vector2i = Vector2i(1280, 720), profile: int = Tokens.Profile.NORMAL,
		source: RefCounted = null, store = null) -> Array:
	var h = Harness.create(size, profile)
	var fx = new(source, store)
	h.host.add_child(fx.app)
	await h.settle(4)
	return [h, fx]


## DEV-009: abre com preferências injetadas (store de preferências ou null =
## sem armazenamento; effects = PlatformEffects real, espião ou null).
static func open_with_prefs(pref_store, effects, size: Vector2i = Vector2i(1280, 720),
		profile: int = Tokens.Profile.NORMAL, source: RefCounted = null, store = null) -> Array:
	var h = Harness.create(size, profile)
	var fx = new(source, store)
	fx.app.configure_preferences(pref_store, effects)
	h.host.add_child(fx.app)
	await h.settle(4)
	return [h, fx]


func menu_press(h, id: String) -> void:
	app.screen.buttons[id].activated.emit()
	await h.settle(3)


## Nova carreira pelo menu (confirma o descarte se houver sessão).
func new_career(h) -> void:
	await menu_press(h, "new")
	if app.dialog.is_open():
		app.dialog.confirm_button.activated.emit()
		await h.settle(4)


## Rascunho completo direto na sessão (a UI de criação já tem testes no
## DEV-006) e confirmação pela tela real, com o diálogo.
func create_team(h, investor: int = 0, research: Array = []) -> void:
	await new_career(h)
	F.set_draft(app.session, F.ready_patch(F.options(app.session), investor, research))
	await confirm_current(h)


## Confirma, pela tela de criação real, o rascunho já completo da sessão.
func confirm_current(h) -> void:
	app.screen._reload()
	app.screen.go_to_step(app.screen.Step.SUMMARY)
	await h.settle(3)
	app.screen.confirm_button.activated.emit()
	await h.settle(2)
	app.screen.dialog.confirm_button.activated.emit()
	await h.settle(5)
