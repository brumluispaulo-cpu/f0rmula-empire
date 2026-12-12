"""SIM-ECO-004 — convenções de interface assumidas pela suíte de contrato.

O §7 da ESPECIFICACAO.md (rev. 1.1; §7 inalterado desde a rev. 1.0) fixa nomes, assinaturas e retornos, mas não
fixa a codificação de alguns argumentos (nomes de funções de pessoal, níveis de
agressividade, clima etc.). Cada escolha abaixo tem um identificador C-NN,
listado no README, para conferência do coordenador. A suíte não escolhe regra
de jogo: só a forma de passar os dados.

Este módulo não importa o modelo sob teste.
"""

from __future__ import annotations

import unicodedata

# C-01 Categorias: códigos do §0.
CATEGORIAS = ("B", "S", "G")

# C-02 Perfis da IA (D28), grafia do §1/D28 sem acento.
PERFIS = ("inovadora", "conservadora", "agressiva", "formadora", "comercial", "equilibrada")

# C-03 Funções de pessoal (D13) e seus atributos, grafia do §3.1.
ATRIBUTOS_FUNCAO = {
    "engenheiro_projeto": (
        "aerodinamica", "carroceria", "potencia", "hibrido", "transmissao",
        "chassi_suspensao", "auxiliares", "inovacao", "precisao", "produtividade",
    ),
    "engenheiro_corrida": ("acerto", "estrategia", "analise_dados", "comunicacao"),
    "tecnico": ("precisao", "velocidade", "montagem", "reparo"),
    "mecanico": ("velocidade", "precisao", "trabalho_equipe", "manutencao"),
    "comercial": ("negociacao", "relacionamento", "imagem"),
    "administrativo": ("planejamento", "contratos"),
    "desenvolvimento": ("treinamento", "observacao", "mentoria"),
    # 16 atributos do GDD-CONSOLIDADO (main 1cff3aa, linha 141), sem acento.
    "piloto": (
        "velocidade", "classificacao", "consistencia", "ultrapassagem", "defesa",
        "frenagem", "reflexos", "controle_pneus", "gestao_combustivel",
        "gestao_energia", "chuva", "resistencia_fisica", "concentracao",
        "feedback_tecnico", "adaptabilidade", "aprendizado",
    ),
}
AREAS_ENGENHEIRO = ATRIBUTOS_FUNCAO["engenheiro_projeto"][:7]
FUNCOES_NAO_PILOTO = tuple(f for f in ATRIBUTOS_FUNCAO if f != "piloto")

# C-04 retirement_prob: kind e status.
KIND_PILOTO = "piloto"
KIND_FUNCIONARIO = "funcionario"
STATUS_TITULAR = "titular"            # contrato termina nesta temporada
STATUS_RESERVA = "reserva"            # reserva cujo contrato termina nesta temporada
STATUS_SEM_CONTRATO = "sem_contrato"
STATUS_CONTRATO_VIGENTE = "contrato_vigente"  # contrato continua na próxima temporada

# C-05 Agressividade: nível inteiro 1..5 (tabelas D20 e D31 em ordem crescente).
NIVEIS_AGRESSIVIDADE = (1, 2, 3, 4, 5)

# C-06 Clima para fatigue_per_minute: "normal", "calor", "chuva".
CLIMA_NORMAL, CLIMA_CALOR, CLIMA_CHUVA = "normal", "calor", "chuva"

# C-07 Modalidade de projeto (D30): "rapido", "normal", "prolongado".
MODALIDADES = ("rapido", "normal", "prolongado")

# C-08 Tipo de teste (D25): "sc" (simulador/computacional), "tunel", "pista".
TESTES = ("sc", "tunel", "pista")

# C-09 Pneus (D32): dicionários composto -> jogos.
SECOS = ("macio", "medio", "duro")
CHUVA = ("intermediario", "chuva")

# C-10 Obrigações (D27): lista de dicionários com a chave "tipo".
TIPOS_OBRIGACAO = ("salario", "manutencao", "fornecedor", "parcela", "multa")
ORDEM_TIPO = {"salario": 0, "manutencao": 1, "fornecedor": 1, "parcela": 2, "multa": 3}

# C-11 Carro (D10/D31): {componente: {atributo: valor}}, nomes do catálogo;
# opening_attributes devolve a mesma forma, com "confiabilidade",
# "durabilidade" e "complexidade" em cada componente.
ATRIBUTOS_GERAIS_COMPONENTE = ("confiabilidade", "durabilidade", "complexidade")

# C-12 Escalas: E, M, K, V de project_quality em 0..1 (o §4.2 já divide por 100);
# fatigue_pen de lap_delta em fração (0,05 = 5%); percentuais devolvidos por
# reducer_pct em inteiro 0..100; RNG = numpy.random.Generator.

# C-13 Textos devolvidos (fases, gravidades) comparados após normalização:
# minúsculas, sem acento, espaço/hífen -> "_".
FASES = ("alerta", "restricao", "insolvencia")
GRAVIDADES = ("leve", "moderado", "grave", "total")


def normalizar(texto: object) -> str:
    """Normaliza um rótulo textual devolvido pelo modelo (C-13)."""
    s = unicodedata.normalize("NFKD", str(texto))
    s = "".join(c for c in s if not unicodedata.combining(c))
    return s.strip().lower().replace(" ", "_").replace("-", "_")


# Funções do §7, com as decisões que cada uma cobre.
FUNCOES_CONTRATO = {
    "inflation": ("D21",),
    "opening_cash": ("D05", "D01", "D07"),
    "first_year_cap": ("D01", "D07"),
    "reducer_pct": ("D06",),
    "investor_settlement": ("D24",),
    "sponsor_schedule": ("D22",),
    "sponsor_final": ("D22",),
    "missing_components": ("D09",),
    "opening_attributes": ("D10",),
    "age_distribution": ("D02", "D11"),
    "facility_increments": ("D11",),
    "salary_reference": ("D15",),
    "market_value": ("D15",),
    "offer_score": ("D16",),
    "accepts": ("D16",),
    "retirement_prob": ("D17",),
    "fatigue_per_minute": ("D20",),
    "project_quality": ("D30",),
    "project_gain": ("D30",),
    "test_margin": ("D25",),
    "knowledge_after_regulation": ("D23",),
    "xp_needed": ("D23",),
    "theoretical_life": ("D29",),
    "express_order": ("D04", "D12"),
    "cancel_refund": ("D04", "D12"),
    "tyre_purchase_valid": ("D32",),
    "failure_hazard": ("D31",),
    "incident_severity": ("D33",),
    "insolvency_phase": ("D27",),
    "payment_order": ("D27",),
    "capability_scores": ("D31",),
    "lap_delta": ("D31",),
}

DECISOES = tuple(f"D{n:02d}" for n in range(1, 34))

# Decisões sem função no §7: a suíte não consegue testá-las contra o modelo.
# Registradas como pendência P-CCD-01 no README (D26-A exige teste para D01–D25).
DECISOES_SEM_FUNCAO_NO_CONTRATO = ("D08", "D14", "D18", "D19")
