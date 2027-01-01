extends RefCounted
## FIXTURE DE TESTE (DEV-027B) — o aplicativo inteiro com uma carreira do laboratório e a
## área Empresa aberta, e os gestos do jogador nela.

const App := preload("res://tests/fixtures/time/time_app.gd")
const Router := preload("res://ui/navigation/app_router.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const FacilitiesModule := preload("res://modules/facilities/facilities_module.gd")
const PeopleModule := preload("res://modules/people/people_module.gd")
const MarketModule := preload("res://modules/market/market_module.gd")
const AcademyModule := preload("res://modules/academy/academy_module.gd")
const CommercialSlice := preload("res://core/domain/commercial/commercial_slice.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const Harness := preload("res://tests/support/ui_harness.gd")

var a  # time_app.gd
## Comandos executados pela sessão, na ordem.
var commands: Array = []


## Como o do people_lab.gd, com os patrocinadores do catálogo de produção: eles têm nome.
static func registry() -> RefCounted:
	var staff := E.client("staff")
	staff["subscribes"] = {}
	var requests := EconomyModule.REQUESTS.duplicate()
	requests.assign(requests + staff["publishes"])
	var commercial: Dictionary = CommercialSlice.build({"items": C.items(S.SPONSOR_SLOTS)}, {"items": C.items(S.COMMERCIAL_REFERENCES)}, {"items": C.items(S.REPUTATION)},
			{"items": C.items(S.SPONSORS)}).value
	return D.registry([CommercialModule.descriptor(commercial, CommercialModule.REPUTATION_SOURCES), EconomyModule.descriptor(E.slice(), requests),
			FacilitiesModule.descriptor(P.L.slice()), P.alone(PeopleModule.descriptor(P.people_slice())), P.alone(MarketModule.descriptor(P.market_slice(), P.Production.random_source)),
			AcademyModule.descriptor(P.academy_slice()), staff])


static func career(research: Array = []) -> RefCounted:
	var s := M.session(registry())
	F.set_draft(s, F.ready_patch(F.options(s), 1, research))
	F.confirm(s)
	return s


static func copy(s: RefCounted) -> RefCounted:
	return M.restore(s.capture_snapshot().value, registry()).value


## A sessão de verdade, que anota os comandos e pode falhar em consultas.
class Watched:
	extends "res://tests/fixtures/time/time_app.gd".Breaking
	var log: Array

	func _init(real: RefCounted, commands: Array) -> void:
		super(real)
		log = commands

	func execute(command: Command) -> Result:
		log.append([command.type, command.payload()])
		return super(command)


static func open(session: RefCounted, tab: String = "finances", size: Vector2i = Vector2i(1280, 720), profile: int = Tokens.Profile.NORMAL,
		language: String = "pt_BR") -> RefCounted:
	var c := new()
	c.a = await App.created(11, size, profile, language)
	await c.show(session)
	c.home().open_area("company", tab)
	await c.settle()
	return c


## Troca a carreira aberta e volta ao Início.
func show(session: RefCounted) -> void:
	await a.menu()
	a.app._ctx.swap_session(session if session is Watched else Watched.new(session, commands), "career:lab")
	a.app.saves.bind_new("slot:2")
	a.app.navigate(Router.Route.MANAGER_HOME)
	await settle()


func home() -> Control:
	return a.app.screen


func panel() -> Control:
	return a.app.screen.panel


func session() -> RefCounted:
	return a.app.session


func settle(frames: int = 5) -> void:
	await a.h.settle(frames)


func tab(id: String) -> void:
	home().open_area("company", id)
	await settle()


func section(id: String) -> void:
	for option in panel().finance._picker.options():
		if option.item_id == id:
			option.pressed.emit()
	await settle()


## Nó à vista no painel, ou null.
func node(node_name: String) -> Control:
	for n: Control in panel().find_children(node_name, "", true, false):
		if n.is_visible_in_tree():
			return n
	return null


func press(node_name: String) -> void:
	node(node_name).activated.emit()
	await settle()


## Toca na linha `id` de qualquer lista à vista.
func tap(id: String) -> void:
	var found := row(id)
	found.grab_focus()
	found.pressed.emit()
	await settle()


func row(id: String) -> Button:
	for b: Button in Harness.find_all(panel(), "Button"):
		if b.is_visible_in_tree() and b.get(&"title_label") != null and b.item_id == id:
			return b
	return null


func row_text(id: String) -> String:
	var r := row(id)
	return " · ".join([r.title_label.text] + ([r.details_label.text] if r.details_label != null else []) + ([r.badge.text] if r.badge != null else []))


## Textos à vista no painel, na ordem da tela.
func texts(root: Node = null) -> Array:
	var out: Array = Harness.find_all(panel() if root == null else root, "Label").filter(func(l: Label) -> bool: return l.is_visible_in_tree() and not l.text.is_empty()).map(
			func(l: Label) -> String: return l.text)
	out.reverse()
	return out


func all_text() -> String:
	return "\n".join(texts())


func note() -> String:
	var n := node("Note")
	return "" if n == null else n.text


func dialog() -> Control:
	return a.app.dialog


## [título, mensagem, botão] do diálogo aberto, ou [].
func asked() -> Array:
	var d = dialog()
	return [d.title_label.text, d.message_label.text, d.confirm_button.text] if d.is_open() else []


func confirm() -> void:
	dialog().confirm_button.activated.emit()
	await settle()


func close() -> void:
	a.close()
