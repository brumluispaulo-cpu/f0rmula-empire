extends RefCounted
## Avisos de cor da identidade (DEV-006 §1). Puros e NÃO bloqueantes: não há
## regra de negócio aprovada de contraste entre as cores da equipe.
## - `colors_identical`: primária igual à secundária.
## - `colors_low_contrast`: razão de contraste < 3:1 entre as duas cores.
##   O 3:1 é a referência técnica de acessibilidade para elementos gráficos
##   (WCAG 2.x, critério 1.4.11), usada só como aviso.
## A legibilidade da interface não depende das cores do jogador.

const LOW_CONTRAST_RATIO := 3.0


static func warnings(primary: Variant, secondary: Variant) -> Array:
	if typeof(primary) != TYPE_STRING or typeof(secondary) != TYPE_STRING:
		return []
	if primary == secondary:
		return [{"reason": "colors_identical", "field": "draft.secondaryColor"}]
	if contrast_ratio(primary, secondary) < LOW_CONTRAST_RATIO:
		return [{"reason": "colors_low_contrast", "field": "draft.secondaryColor"}]
	return []


## Razão de contraste WCAG entre duas cores #RRGGBB.
static func contrast_ratio(a: String, b: String) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(hex: String) -> float:
	var r := _linear(hex.substr(1, 2).hex_to_int() / 255.0)
	var g := _linear(hex.substr(3, 2).hex_to_int() / 255.0)
	var b := _linear(hex.substr(5, 2).hex_to_int() / 255.0)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


static func _linear(c: float) -> float:
	return c / 12.92 if c <= 0.03928 else pow((c + 0.055) / 1.055, 2.4)
