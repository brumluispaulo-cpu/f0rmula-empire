extends RefCounted
## Paleta das amostras de cor da criação de equipe (UX-COR-01, BUG-COR-02).
## A UX-COR-01 deixou a paleta "a definir na especificação"; esta é a
## proposta técnica desta entrega, sujeita ao aceite do criador
## (PEND-COR-02-01). São 24 cores de equipe, escolhidas pelo jogador: não são
## cores da interface (ui_tokens.gd) nem regra de jogo. Cada valor já está no
## formato gravado, #RRGGBB maiúsculo, e o domínio continua validando qualquer
## #RRGGBB (a paleta não restringe o campo avançado). O nome de cada amostra
## fica em localization/ (`team_creation.swatch.<id>`).

const PALETTE: Array[Dictionary] = [
	{"id": "white", "hex": "#FFFFFF"},
	{"id": "silver", "hex": "#C0C6CF"},
	{"id": "gray", "hex": "#6B7280"},
	{"id": "black", "hex": "#000000"},
	{"id": "red", "hex": "#D7192D"},
	{"id": "maroon", "hex": "#7A1022"},
	{"id": "orange", "hex": "#F26B1D"},
	{"id": "amber", "hex": "#FFB000"},
	{"id": "yellow", "hex": "#FFE11A"},
	{"id": "lime", "hex": "#9BE23A"},
	{"id": "green", "hex": "#1FA34A"},
	{"id": "racing_green", "hex": "#0B4A2E"},
	{"id": "teal", "hex": "#12A39B"},
	{"id": "cyan", "hex": "#23C4E8"},
	{"id": "sky_blue", "hex": "#5AA9F2"},
	{"id": "blue", "hex": "#1E5BD8"},
	{"id": "navy", "hex": "#0E1F4D"},
	{"id": "purple", "hex": "#6A2DBE"},
	{"id": "lilac", "hex": "#B48CF2"},
	{"id": "magenta", "hex": "#D6247F"},
	{"id": "pink", "hex": "#F49AC1"},
	{"id": "brown", "hex": "#7A4A23"},
	{"id": "gold", "hex": "#C9A227"},
	{"id": "cream", "hex": "#EFE2C4"},
]


## ID da amostra com esse valor, ou "" se a cor não está na paleta.
static func id_of(hex: Variant) -> String:
	for item: Dictionary in PALETTE:
		if item["hex"] == hex:
			return item["id"]
	return ""
