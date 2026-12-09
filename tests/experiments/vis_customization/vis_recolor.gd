extends RefCounted
## VIS-LAB-001 — referência de CPU da personalização gráfica (experimental).
##
## Funções puras, sem nó, sem IO e sem estado global. Servem de oráculo
## para os shaders e de base para medir o custo de pré-assar texturas.
##
## Convenções:
## - Máscara de símbolo (PROD-003): R = primary, G = secondary, A = cobertura
##   (alfa reto). Cor = (R·primary + G·secondary) / (R + G).
## - Máscara de pintura (fixture deste laboratório): R, G e B são os pesos das
##   cores 1, 2 e 3 (somam 1 onde há cobertura); A = cobertura. Peso total
##   zero com cobertura = peça não pintável (fibra de carbono, `CARBON`).
## - Cores em sRGB não linear, como na interface; a mistura dos pesos é feita
##   no mesmo espaço que o shader (a fração da cobertura de borda).

const FINISHES := ["matte", "gloss", "metallic"]
## Cor fixa das peças não pintáveis (pneus, asas de carbono) na fixture.
const CARBON := Color(0.10, 0.10, 0.11)
## Parâmetros PBR experimentais por acabamento (não são valores de produção).
const FINISH_PARAMS := {
	"matte": {"metallic": 0.0, "roughness": 0.9, "specular": 0.2},
	"gloss": {"metallic": 0.0, "roughness": 0.12, "specular": 0.7},
	"metallic": {"metallic": 0.85, "roughness": 0.3, "specular": 0.5},
}
## WCAG 2.x, critério 1.4.11 (componentes gráficos): 3:1.
const GRAPHIC_CONTRAST_MIN := 3.0


## Cor de um texel de símbolo. `two_color = false` usa só a cor primária
## (símbolos de uma camada ignoram a secundária).
static func symbol_texel(mask: Color, primary: Color, secondary: Color, two_color: bool) -> Color:
	var w := mask.r + mask.g
	var rgb := primary
	if two_color and w > 0.0:
		rgb = (primary * mask.r + secondary * mask.g) / w
	return Color(rgb.r, rgb.g, rgb.b, mask.a)


## Cor de um texel de pintura com três cores. Pesos normalizados pela soma
## (robusto a arredondamento de 8 bits).
static func livery_texel(mask: Color, c1: Color, c2: Color, c3: Color) -> Color:
	var w := mask.r + mask.g + mask.b
	var rgb := CARBON
	if w > 0.0:
		rgb = (c1 * mask.r + c2 * mask.g + c3 * mask.b) / w
	return Color(rgb.r, rgb.g, rgb.b, mask.a)


## Composição "over" com alfa reto: `top` sobre `base`.
static func over(base: Color, top: Color) -> Color:
	var a := top.a + base.a * (1.0 - top.a)
	if a <= 0.0:
		return Color(0, 0, 0, 0)
	var rgb := (Color(top.r, top.g, top.b) * top.a + Color(base.r, base.g, base.b) * base.a * (1.0 - top.a)) / a
	return Color(rgb.r, rgb.g, rgb.b, a)


## Luminância relativa (WCAG 2.x) de uma cor sRGB.
static func relative_luminance(c: Color) -> float:
	var ch := func(v: float) -> float:
		return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * ch.call(c.r) + 0.7152 * ch.call(c.g) + 0.0722 * ch.call(c.b)


static func contrast_ratio(a: Color, b: Color) -> float:
	var la := relative_luminance(a)
	var lb := relative_luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Contraste de um símbolo sobre um fundo: o MAIOR contraste entre as cores
## usadas e o fundo decide se a silhueta é visível; cada camada com contraste
## menor que o mínimo é listada como risco (detalhe que some no fundo).
## `coverage`: fração de área de cada camada ({"primary": x, "secondary": y}).
static func symbol_contrast(primary: Color, secondary: Color, two_color: bool, background: Color,
		coverage: Dictionary) -> Dictionary:
	var layers := {"primary": primary}
	if two_color:
		layers["secondary"] = secondary
	var best := 1.0
	var weak: Array = []
	var ratios := {}
	for slot: String in layers:
		var r := contrast_ratio(layers[slot], background)
		ratios[slot] = snappedf(r, 0.01)
		best = maxf(best, r)
		if r < GRAPHIC_CONTRAST_MIN and float(coverage.get(slot, 0.0)) > 0.0:
			weak.append(slot)
	var verdict := "ok"
	if best < GRAPHIC_CONTRAST_MIN:
		verdict = "invisivel"
	elif not weak.is_empty():
		verdict = "atencao"
	return {"ratios": ratios, "best": snappedf(best, 0.01), "weak": weak, "verdict": verdict}


## Fração de área de cada camada (pixels com cobertura, ponderados por alfa).
static func mask_coverage(mask: Image) -> Dictionary:
	var p := 0.0
	var s := 0.0
	var total := float(mask.get_width() * mask.get_height())
	for y in mask.get_height():
		for x in mask.get_width():
			var m := mask.get_pixel(x, y)
			var w := m.r + m.g
			if m.a > 0.0 and w > 0.0:
				p += m.a * m.r / w
				s += m.a * m.g / w
	return {"primary": p / total, "secondary": s / total}


## Pré-asse na CPU (alternativa ao shader): RGBA8 com alfa reto.
static func bake_symbol(mask: Image, primary: Color, secondary: Color, two_color: bool) -> Image:
	var out := Image.create_empty(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	for y in mask.get_height():
		for x in mask.get_width():
			out.set_pixel(x, y, symbol_texel(mask.get_pixel(x, y), primary, secondary, two_color))
	return out


static func finish(name: String) -> Dictionary:
	assert(name in FINISHES)
	return (FINISH_PARAMS[name] as Dictionary).duplicate()
