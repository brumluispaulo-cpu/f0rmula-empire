extends RefCounted
## Escore de uma proposta, em inteiros (DEV-020 §4.5 e O-02). Puro. Com os pesos
## do catálogo, S vai de 0 a 100.000: 60% salário, 25% reputação e 15% duração.

const BP := 10000


## ⌊oferta × 10.000 ÷ pedido⌋, limitado. A parte inteira é testada
## antes de multiplicar: uma oferta enorme nunca transborda.
static func ratio_bp(offered: int, asking: int, limit_bp: int) -> int:
	var whole := offered / asking
	if whole > limit_bp / BP:
		return limit_bp
	return mini(whole * BP + (offered % asking) * BP / asking, limit_bp)


static func score(scoring: Dictionary, offered: int, asking: int, reputation_tenths: int, seasons: int) -> int:
	return scoring["perRatioBp"] * ratio_bp(offered, asking, scoring["ratioLimitBp"]) \
			+ scoring["perReputationTenth"] * reputation_tenths + scoring["perSeason"] * seasons
