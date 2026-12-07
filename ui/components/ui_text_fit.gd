extends RefCounted
## Ajuste de largura para textos com quebra automática (DEV-003).
## No Godot, um Label/Button com autowrap tem largura mínima ~0 e colapsa
## (uma letra por linha) dentro de contêineres que encolhem (HFlow, SHRINK).
## `natural_width` mede o texto com a fonte e o tamanho efetivos do Theme do
## controle; os componentes usam min(natural, teto) como largura mínima, de
## modo que textos curtos ficam em uma linha e textos longos quebram no teto.

## Largura do texto em uma linha com a fonte efetiva do controle.
static func natural_width(control: Control, text: String, font_name: StringName = &"font",
		size_name: StringName = &"font_size") -> float:
	if text.is_empty():
		return 0.0
	var font := control.get_theme_font(font_name)
	var size := control.get_theme_font_size(size_name)
	if font == null:
		return 0.0
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return ceilf(widest) + 2.0


## Largura mínima recomendada: natural limitada ao teto (e ao piso informado).
static func fitted_width(control: Control, text: String, cap: float, floor_width: float = 0.0) -> float:
	return maxf(floor_width, minf(natural_width(control, text), cap))
