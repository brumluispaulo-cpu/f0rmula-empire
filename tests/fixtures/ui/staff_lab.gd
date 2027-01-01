extends RefCounted
## FIXTURE DE TESTE (DEV-028A e DEV-028B) — o aplicativo inteiro com uma carreira do people_lab.gd,
## aberto nas áreas Pessoas e Mercado, e uma sessão que conta comandos, falha onde se
## pede e troca respostas.

const App := preload("res://tests/fixtures/time/time_app.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")


class Spy:
	extends "res://tests/fixtures/time/time_app.gd".Breaking
	var commands: Array = []
	var queries: Array = []
	var failing_commands: Array[String] = []
	## Consulta -> Callable(valor) que devolve a resposta trocada.
	var replace := {}

	func execute(command: Command) -> Result:
		commands.append(command.type)
		if failing_commands.has(command.type):
			return Result.failure(Result.INTERNAL_ERROR, {"reason": "probe_command_failure"})
		return super(command)

	func query(q: Query) -> Result:
		queries.append(q.type)
		var r := super(q)
		return Result.success(replace[q.type].call(r.value)) if r.is_ok and replace.has(q.type) else r

	func count(type: String) -> int:
		return commands.count(type)


var app: RefCounted  # time_app.gd
var home: Control
var spy: Spy
var h: RefCounted


## `s`: carreira pronta; null cria uma nova em 1/1.
static func open(s: RefCounted = null, size: Vector2i = Vector2i(1280, 720), profile: int = Tokens.Profile.NORMAL, language: String = "pt_BR") -> RefCounted:
	var lab := new()
	lab.app = await App.created(11, size, profile, language)
	lab.h = lab.app.h
	await lab.app.menu()
	lab.spy = Spy.new(s if s != null else P.career())
	lab.app.app._ctx.swap_session(lab.spy, "career:lab")
	lab.app.app.navigate(App.Router.Route.MANAGER_HOME)
	await lab.h.settle(2)
	lab.home = lab.app.app.screen
	return lab


func panel() -> Control:
	return home.panel


## `tab`: a aba, quando não é a primeira da área.
func go(area: String, item: String = "", tab: String = "") -> Control:
	home._open_shortcut(area, tab if tab != "" else "staff" if area == "people" else "hiring", item)
	await h.settle(3)
	return home.panel


func settle(frames: int = 3) -> void:
	await h.settle(frames)


## Filho visível com esse nome, ou null.
func node(node_name: String) -> Control:
	return home.panel.find_child(node_name, true, false) as Control


func text(control: Control = null) -> String:
	return "\n".join(lines(control))


## Textos visíveis, de cima para baixo.
func lines(control: Control = null) -> Array:
	var out: Array = []
	_collect(control if control != null else home.panel, out)
	return out


func _collect(n: Node, out: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if (n is Label or n is Button or n is LineEdit) and not str(n.get(&"text")).is_empty():
		out.append(str(n.get(&"text")))
	for c in n.get_children():
		_collect(c, out)


## Toca numa linha de lista do painel pelo código dela.
func tap(id: String) -> void:
	row(id).pressed.emit()
	await h.settle(6)


func row(id: String) -> Button:
	for l in home.panel.lists:
		for r in l.rows():
			if r.item_id == id:
				return r
	return null


func press(node_name: String) -> void:
	(node(node_name) as Variant).activated.emit()
	await h.settle(3)


func pick(id: String) -> void:
	for option in home.panel.picker.options():
		if option.item_id == id:
			option.pressed.emit()
	await h.settle(3)


func back() -> void:
	app.app.handle_back()
	await h.settle(8)


func dialog() -> Control:
	return app.app.dialog


func confirm() -> void:
	await app.confirm()


func close() -> void:
	app.close()


## Carreira com caixa e teto de sobra, em 3/1.
static func rich(research: Array = []) -> RefCounted:
	var s := P.career(research)
	C.go_to(s, D.at(1, 3, 2))
	return s


## Uma equipe com dois titulares e um reserva, em 3/1, e mais ninguém.
static func with_drivers() -> RefCounted:
	var s := rich()
	P.hire_driver(s, P.TITULAR)
	P.hire_driver(s, P.TITULAR, 1, P.ELITE)
	P.hire_driver(s, P.RESERVE)
	return s


## Encerrada por dívida.
static func ended() -> RefCounted:
	var s := rich()
	P.hire(s, P.MECHANIC)
	K.owe(s, "folha", 100000000000, D.at(1, 6))
	var turn := D.turn(s)
	while turn.is_ok and turn.value["stoppedBy"] != "career_ended":
		turn = D.turn(s)
	return s


# --- Por toque e por teclado, como uma pessoa ------------------------------------

## A mesma tela numa carreira criada e gravada no slot 1, sem dublê.
static func open_saved(seed_value: int) -> RefCounted:
	var lab := new()
	lab.app = await App.created(seed_value)
	lab.h = lab.app.h
	lab.home = lab.app.app.screen
	return lab


## Rola até o controle e o aciona: toque no centro ou, com `keyboard`, Tab até ele e Enter.
func use(control: Control, keyboard: bool = false) -> void:
	if keyboard:
		for i in 400:
			if control.has_focus():
				break
			h.key_action(&"ui_focus_next")
			await h.settle(1)
		h.key_action(&"ui_accept")
	else:
		var scroll: ScrollContainer = home.shell.content_scroll
		if scroll.is_ancestor_of(control):
			scroll.ensure_control_visible(control)
			await h.settle(2)
		h.click(control)
	await h.settle(8)


func use_row(id: String, keyboard: bool = false) -> void:
	await use(row(id), keyboard)


func use_button(node_name: String, keyboard: bool = false) -> void:
	await use((node(node_name) as Variant).button, keyboard)


func session() -> RefCounted:
	return app.app.session
