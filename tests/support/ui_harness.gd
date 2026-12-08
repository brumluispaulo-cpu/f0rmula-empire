extends RefCounted
## Utilitário de testes de UI (DEV-003): monta componentes REAIS numa
## SubViewport com o tamanho lógico pedido, aplica o perfil de texto, aguarda o
## layout dos Containers estabilizar (frames reais do SceneTree) e mede
## retângulos. Não desenha nem prova estética: geometria e contratos apenas.

const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")

var viewport: SubViewport
var host: Control


static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Cria a SubViewport (tamanho lógico) com um host em tela cheia e o perfil.
static func create(size: Vector2i, profile: int = Tokens.Profile.NORMAL) -> RefCounted:
	var h := new()
	h.viewport = SubViewport.new()
	h.viewport.size = size
	h.viewport.gui_disable_input = false
	tree().root.add_child(h.viewport)
	h.host = Control.new()
	h.host.name = "Host"
	h.host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ThemeFactory.apply_profile(h.host, profile)
	h.viewport.add_child(h.host)
	return h


## Aguarda frames suficientes para os Containers e as medições adiadas assentarem.
func settle(frames: int = 4) -> void:
	for i in frames:
		await tree().process_frame


func resize(size: Vector2i) -> void:
	viewport.size = size


func set_profile(profile: int) -> void:
	ThemeFactory.apply_profile(host, profile)


func dispose() -> void:
	if is_instance_valid(viewport):
		viewport.queue_free()


## Retângulo do controle em coordenadas da viewport.
static func rect(c: Control) -> Rect2:
	return c.get_global_rect()


## Verdadeiro se `inner` está inteiramente dentro de `outer` (tolerância 0,5).
static func contains(outer: Rect2, inner: Rect2) -> bool:
	return outer.grow(0.5).encloses(inner)


## Verdadeiro se dois retângulos se sobrepõem com área > 1 unidade².
static func overlaps(a: Rect2, b: Rect2) -> bool:
	var i := a.intersection(b)
	return i.size.x > 1.0 and i.size.y > 1.0


## Controles visíveis (na árvore) de um tipo, recursivamente.
static func find_all(root: Node, type_name: String) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.is_class(type_name) and (n as CanvasItem).is_visible_in_tree():
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out


## Envia clique real (mouse) no centro do controle, via fila de entrada da viewport.
func click(c: Control) -> void:
	var center := c.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = center
		e.global_position = center
		viewport.push_input(e)


## Envia uma ação de teclado (pressiona e solta) para a viewport.
func key_action(action: StringName) -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		viewport.push_input(e)


## Digita texto com eventos de tecla reais (unicode) no controle focado.
func type_text(text: String) -> void:
	for i in text.length():
		for pressed in [true, false]:
			var e := InputEventKey.new()
			e.pressed = pressed
			e.unicode = text.unicode_at(i)
			e.keycode = KEY_NONE
			viewport.push_input(e)


## TEC-002-P05: digita um caractere por quadro, como uma pessoa (o LineEdit
## emite text_changed adiado; com tudo no mesmo quadro o defeito do cursor
## ficava mascarado). Usa só eventos de tecla reais.
func type_text_per_frame(text: String) -> void:
	for i in text.length():
		type_text(text.substr(i, 1))
		await settle(1)


## Tecla física (com modificadores) no controle focado, um quadro depois.
func key(keycode: Key, shift: bool = false, ctrl: bool = false) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.pressed = pressed
		e.keycode = keycode
		e.physical_keycode = keycode
		e.shift_pressed = shift
		e.ctrl_pressed = ctrl
		e.command_or_control_autoremap = ctrl
		viewport.push_input(e)
	await settle(1)
