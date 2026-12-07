extends RefCounted
## Hipóteses do experimento. Nenhum destes perfis é uma regra ou dificuldade do jogo.

const DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const HORIZONS := [1, 5, 10, 30, 100]
const REPLICATES := 2
const FIRST_SEED := 31003

# Política de contratação e seleção sintética por estratégia.
# Banda salarial 0..4, acréscimo artificial de desempenho, orçamento de projeto
# em pontos-base do teto, colchão de caixa em meses, crédito preferido,
# quantidade de engenheiros quando o centro de pesquisa estiver operacional.
const STRATEGIES := [
	{"id": "inexperiente", "band": 2, "skill": -24, "project_bp": 1700, "reserve": 1, "term": 36, "engineers": 2, "early_pay": false},
	{"id": "conservadora", "band": 0, "skill": -8, "project_bp": 600, "reserve": 5, "term": 24, "engineers": 1, "early_pay": true},
	{"id": "intermediaria", "band": 1, "skill": 0, "project_bp": 1200, "reserve": 3, "term": 24, "engineers": 2, "early_pay": true},
	{"id": "experiente", "band": 2, "skill": 12, "project_bp": 1600, "reserve": 3, "term": 12, "engineers": 3, "early_pay": true},
	{"id": "especialista", "band": 3, "skill": 22, "project_bp": 2200, "reserve": 4, "term": 12, "engineers": 4, "early_pay": true},
]

# Hipóteses comuns, ajustáveis separadamente dos parâmetros aprovados.
const BASE := {
	"sponsor_probability": 45, "investor_probability": 85, "investor_years": 3,
	"pilot_monthly_cents": 1_200_000, "roster_years": 2, "project_year_month": 2,
	"facility_month": 5, "facility_max_level": 3, "project_scale_pct": 100,
	"credit_min_reputation": 5, "service_share_pct": 25, "public_indexed": false,
	"tv_enabled": true, "prizes_enabled": true, "investor_renewal_pct": 100, "demand_bp": 0,
	"components_bp": 0, "extra_staff_bp": 0, "external_bp": 0,
}
const SENSITIVITY := {
	"sem_patrocinio": {"sponsor_probability": 0},
	"renovacao_baixa": {"investor_probability": 45},
	"aporte_menor": {"investor_renewal_pct": 35},
	"projetos_caros": {"project_scale_pct": 175},
	"receitas_publicas_indexadas": {"public_indexed": true},
}
const COST_CASES := {
	"demanda_60": {"demand_bp": 6000},
	"demanda_80": {"demand_bp": 8000},
	"demanda_95": {"demand_bp": 9500},
	"cesta_adicional": {"components_bp": 1200, "extra_staff_bp": 500, "external_bp": 300},
	"sem_renovacao_aporte": {"investor_probability": 0},
	"custos_e_choque": {"demand_bp": 9500, "components_bp": 1200, "extra_staff_bp": 500,
		"external_bp": 300, "sponsor_probability": 0, "investor_probability": 0},
}
const STRESS := {"sponsor_probability": 0, "investor_probability": 0}
const STRESS_YEARS := 30

const BOUNDS := {
	"sponsor_probability": [0, 100], "investor_probability": [0, 100], "investor_years": [1, 5],
	"pilot_monthly_cents": [0, 10_000_000], "roster_years": [1, 5], "project_year_month": [1, 12],
	"facility_month": [1, 12], "facility_max_level": [0, 3], "project_scale_pct": [0, 200],
	"credit_min_reputation": [0, 100], "service_share_pct": [0, 100], "investor_renewal_pct": [0, 100],
	"demand_bp": [0, 9500], "components_bp": [0, 2000], "extra_staff_bp": [0, 1000], "external_bp": [0, 1000],
}

static func valid(config: Dictionary) -> bool:
	if config.size() != BASE.size():
		return false
	for field in BASE:
		var value: Variant = config.get(field)
		if typeof(value) != typeof(BASE[field]):
			return false
		if field in BOUNDS and (value < BOUNDS[field][0] or value > BOUNDS[field][1]):
			return false
	return true
