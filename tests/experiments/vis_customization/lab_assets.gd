extends RefCounted
## VIS-LAB-001 — ativos reais usados e paletas de teste.
##
## Símbolos: subconjunto de 6 dos 30 da PROD-003 (PR nº 63, branch
## art/prod-003-simbolos-equipes @ 6eccee6, status "rascunho"), copiados sem
## alteração para prod003/ (com .gdignore: fora da importação e do PCK) e
## conferidos por SHA-256 contra o manifest.json da PROD-003
## (prod003/PROVENIENCIA.csv). Lidos com Image.load_from_file, sem importar.
## Paletas: valores de teste, NÃO são cores oficiais de equipes.

const DIR := "res://tests/experiments/vis_customization/prod003/"

## id, arquivo-base, duas cores?, cores de origem (manifest PROD-003).
const SYMBOLS := [
	{"id": "team_symbol:01_lion", "file": "team_symbol_01_lion", "two": false, "src": ["#F1B730"]},
	{"id": "team_symbol:02_eagle", "file": "team_symbol_02_eagle", "two": true, "src": ["#F8F6F5", "#F10409"]},
	{"id": "team_symbol:05_bull", "file": "team_symbol_05_bull", "two": false, "src": ["#F8F7F8"]},
	{"id": "team_symbol:07_checkered_flag", "file": "team_symbol_07_checkered_flag", "two": true, "src": ["#F9F9F9", "#F91302"]},
	{"id": "team_symbol:14_twin_peaks", "file": "team_symbol_14_twin_peaks", "two": true, "src": ["#EFEEED", "#0198F6"]},
	{"id": "team_symbol:24_dragon", "file": "team_symbol_24_dragon", "two": true, "src": ["#EF0506", "#E2E0DF"]},
]

## Pinturas: 3 dos 10 padrões da PROD-004 (PR nº 67, branch
## art/prod-004-pinturas @ 0c3c14b, status "rascunho", publicada durante este
## laboratório), máscaras RGB 1024 (R = primária, G = secundária,
## B = terciária, soma 255 ± 1) copiadas sem alteração para prod004/ e
## conferidas por SHA-256 contra o manifest.json (prod004/PROVENIENCIA.csv).
## Atlas 2D preliminar em 3 faixas (lateral esquerda, topo, lateral direita);
## sem UV aprovado: a PROD-004 não valida 3D. `fixture` = fixture equivalente.
const PROD004_DIR := "res://tests/experiments/vis_customization/prod004/"
const LIVERIES := [
	{"id": "livery:01_classic", "file": "livery_01_classic_mask_rgb_1024.png", "fixture": 0},
	{"id": "livery:05_diagonal", "file": "livery_05_diagonal_mask_rgb_1024.png", "fixture": 1},
	{"id": "livery:07_tricolor", "file": "livery_07_tricolor_mask_rgb_1024.png", "fixture": 2},
]
## Faixas do atlas e zonas preliminares de decalque (manifest PROD-004,
## decalZones, [u0, v0, u1, v1] normalizados por faixa).
const BANDS := {"left": 0, "top": 1, "right": 2}
const LIVERY_ZONES := {
	"left": {"number": [0.62, 0.42, 0.74, 0.90], "team_symbol": [0.51, 0.12, 0.58, 0.42]},
	"top": {"number": [0.08, 0.42, 0.20, 0.58], "team_symbol": [0.70, 0.38, 0.80, 0.62]},
	"right": {"number": [0.62, 0.42, 0.74, 0.90], "team_symbol": [0.51, 0.12, 0.58, 0.42]},
}

## Paletas de TESTE: pintura (c1, c2, c3), símbolo (p, s) e número.
const PALETTES := [
	{"name": "teste_vermelho", "c": ["#C8102E", "#F2F2F2", "#14213D"], "sym": ["#F2F2F2", "#14213D"], "num": "#F2F2F2"},
	{"name": "teste_amarelo", "c": ["#F2C200", "#111111", "#7A7A7A"], "sym": ["#111111", "#F2C200"], "num": "#111111"},
	{"name": "teste_verde", "c": ["#0B6E4F", "#F7F7F2", "#F28C28"], "sym": ["#F28C28", "#F7F7F2"], "num": "#F7F7F2"},
	{"name": "teste_azul", "c": ["#1F4E99", "#5BC0EB", "#F5F5F5"], "sym": ["#F5F5F5", "#5BC0EB"], "num": "#F5F5F5"},
]

## Fundos de contraste: interface escura, interface clara, cor média.
const BACKGROUNDS := {"escuro": "#0E1726", "claro": "#F2F2F2", "medio": "#7A7A7A"}


static func color_png(i: int) -> String:
	return DIR + SYMBOLS[i]["file"] + "_256.png"


static func mask_png(i: int) -> String:
	return DIR + SYMBOLS[i]["file"] + "_mask_256.png"


static func livery_png(i: int) -> String:
	return PROD004_DIR + LIVERIES[i]["file"]


## Zona de decalque no UV da textura inteira: (x, y, largura, altura).
static func zone_rect(band: String, kind: String) -> Vector4:
	var z: Array = LIVERY_ZONES[band][kind]
	var b := float(BANDS[band])
	return Vector4(z[0], (b + z[1]) / 3.0, z[2] - z[0], (z[3] - z[1]) / 3.0)


static func load_rgba(path: String) -> Image:
	var img := Image.load_from_file(path)
	if img != null and img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func c(hex: String) -> Color:
	return Color(hex)


static func palette(i: int) -> Dictionary:
	var p: Dictionary = PALETTES[posmod(i, PALETTES.size())]
	return {
		"name": p["name"], "c1": Color(p["c"][0]), "c2": Color(p["c"][1]), "c3": Color(p["c"][2]),
		"sp": Color(p["sym"][0]), "ss": Color(p["sym"][1]), "num": Color(p["num"]),
	}
