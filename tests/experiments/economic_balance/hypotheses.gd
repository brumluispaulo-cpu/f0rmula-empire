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
	"tv_enabled": true, "prizes_enabled": true, "investor_renewal_pct": 100,
}
const SENSITIVITY := {
	"sem_patrocinio": {"sponsor_probability": 0},
	"renovacao_baixa": {"investor_probability": 45},
	"aporte_menor": {"investor_renewal_pct": 35},
	"projetos_caros": {"project_scale_pct": 175},
	"receitas_publicas_indexadas": {"public_indexed": true},
}
const STRESS := {"sponsor_probability": 0, "investor_probability": 0}
const STRESS_YEARS := 30
