extends RefCounted
## UX-INV-01 (0.1.1) — acesso aos investidores por reputação na criação da
## equipe. Regra aprovada no DESIGN-001 (PR nº 44) e nas DECISOES-VIGENTES
## rev. 1.2 (PR nº 78), consolidada no GDD 1.4.0 §12.1 (PR nº 118):
## reputação 0–100, inicial 10; Competitivo acessível ao iniciante;
## Ambicioso exige 30; Elite exige 50. Conservador e Moderado não têm limiar
## aprovado e ficam acessíveis na criação (UX-INV-01 bloqueia só Ambicioso e
## Elite). Decisão do criador (21/12/2026): limiares no domínio, sem alterar
## o catálogo nem o `catalogVersion`. Mesma regra para jogador e IA. Puro.
## Desde a DEV-015 (D5) a reputação e os limiares ficam em décimos de ponto.

## Teto da escala de reputação, em décimos (0,0 a 100,0 pontos).
const MAX_REPUTATION := 1000

const REQUIRED_REPUTATION := {
	"investor_profile:ambitious": 300,
	"investor_profile:elite": 500,
}


## Reputação exigida pelo perfil, em décimos (0 = sem requisito).
static func required_reputation(profile_id: String) -> int:
	return int(REQUIRED_REPUTATION.get(profile_id, 0))


## {investorId: reputação exigida} das ofertas com requisito, na ordem dada.
static func requirements(offers: Array) -> Dictionary:
	var out := {}
	for o: Dictionary in offers:
		var need := required_reputation(o["profileId"])
		if need > 0:
			out[o["id"]] = need
	return out


## IDs das ofertas cuja exigência passa da reputação atual.
static func locked_ids(offers: Array, reputation: int) -> Array:
	var out: Array = []
	for o: Dictionary in offers:
		if reputation < required_reputation(o["profileId"]):
			out.append(o["id"])
	return out
