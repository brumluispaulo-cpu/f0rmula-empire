extends RefCounted
## VIS-LAB-001 — FIXTURES EXPERIMENTAIS. Não são artes do jogo.
##
## Não existem ainda malhas, UV nem máscaras de pintura, capacete ou números
## aprovados (ART-004B, ART-005A e ART-010 os listam como pendentes). Estas
## fixtures procedurais só servem para exercitar a técnica:
## - `livery_mask`: carro visto de cima (ícone do mapa 2D) ou faixa UV para
##   o corpo 3D, com três regiões de cor e peças fixas de carbono. Os nomes
##   lembram o catálogo ART-004B, mas os desenhos NÃO são os aprovados.
## - `number_mask`: número de corrida em sete segmentos (sem fonte).
## Determinísticas: mesmos parâmetros, mesmos bytes.

const DESIGNS := ["fixture_classico", "fixture_diagonal", "fixture_tricolor"]
const SS := 4  # superamostragem por eixo: bordas com cobertura fracionária

## Segmentos a..g de cada dígito (a = topo, sentido horário, g = meio).
const SEGMENTS := {
	0: "abcdef", 1: "bc", 2: "abdeg", 3: "abcdg", 4: "bcfg",
	5: "acdfg", 6: "acdefg", 7: "abc", 8: "abcdefg", 9: "abcdfg",
}


## Região (0 = sem cobertura, 1..3 = cor, 4 = carbono) num ponto normalizado.
static func _region(design: int, u: float, v: float, silhouette: bool) -> int:
	if silhouette:
		var du := absf(u - 0.5)
		var wheel := (absf(du - 0.34) < 0.07) and (absf(v - 0.22) < 0.07 or absf(v - 0.80) < 0.08)
		if wheel:
			return 4
		var front_wing := v >= 0.03 and v <= 0.10 and du < 0.42
		var rear_wing := v >= 0.89 and v <= 0.97 and du < 0.36
		var nose := v >= 0.06 and v < 0.38 and du < 0.06 + 0.14 * (v - 0.06) / 0.32
		var body := v >= 0.38 and v < 0.90 and du < 0.24 - 0.10 * maxf(0.0, v - 0.75) / 0.15
		if not (front_wing or rear_wing or nose or body):
			return 0
		if front_wing or rear_wing:
			return 3 if design != 2 else 4
	match design:
		0:
			return 2 if absf(u - 0.5) < 0.05 else 1
		1:
			if v > 0.78:
				return 3
			return 2 if (u + v) > 0.85 and (u + v) < 1.10 else 1
		_:
			if v < 0.40:
				return 1
			return 2 if v < 0.70 else 3


## Máscara RGBA8: R, G, B = pesos das cores 1..3 (somam 255 onde pintável),
## A = cobertura. `silhouette = false` cobre tudo (textura UV do corpo 3D).
static func livery_mask(design: int, width: int, height: int, silhouette: bool = true) -> Image:
	var img := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var n := float(SS * SS)
	for y in height:
		for x in width:
			var counts := [0, 0, 0, 0, 0]
			for sy in SS:
				for sx in SS:
					var u := (x + (sx + 0.5) / SS) / width
					var v := (y + (sy + 0.5) / SS) / height
					counts[_region(design, u, v, silhouette)] += 1
			var covered: int = SS * SS - counts[0]
			if covered == 0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var paint: int = counts[1] + counts[2] + counts[3]
			var r := 0
			var g := 0
			var b := 0
			# Texel misto pintura/carbono: os pesos descrevem só a pintura; o
			# carbono vale só onde não há pintura alguma (limite da fixture).
			if paint > 0:
				# Arredondamento acumulado: nunca negativo e zero onde não há a cor.
				r = roundi(255.0 * counts[1] / paint)
				g = roundi(255.0 * (counts[1] + counts[2]) / paint) - r
				b = 255 - r - g
			img.set_pixel(x, y, Color8(r, g, b, roundi(255.0 * covered / n)))
	return img


## Número de corrida: branco, alfa = cobertura, dígitos em sete segmentos.
static func number_mask(number: int, width: int, height: int) -> Image:
	var text := str(clampi(number, 0, 99))
	var img := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var digits := text.length()
	for y in height:
		for x in width:
			var hits := 0
			for sy in SS:
				for sx in SS:
					var u := (x + (sx + 0.5) / SS) / width
					var v := (y + (sy + 0.5) / SS) / height
					var cell := mini(int(u * digits), digits - 1)
					var cu := u * digits - cell
					if _segment_hit(int(text[cell]), cu, v):
						hits += 1
			img.set_pixel(x, y, Color(1, 1, 1, float(hits) / (SS * SS)))
	return img


static func _segment_hit(digit: int, u: float, v: float) -> bool:
	var on: String = SEGMENTS[digit]
	var t := 0.13  # espessura
	var l := 0.15
	var r := 0.85
	var h := {
		"a": Rect2(l, 0.05, r - l, t), "g": Rect2(l, 0.5 - t / 2, r - l, t), "d": Rect2(l, 0.95 - t, r - l, t),
		"f": Rect2(l, 0.05, t, 0.45), "b": Rect2(r - t, 0.05, t, 0.45),
		"e": Rect2(l, 0.5, t, 0.45), "c": Rect2(r - t, 0.5, t, 0.45),
	}
	for seg in on:
		if (h[seg] as Rect2).has_point(Vector2(u, v)):
			return true
	return false
