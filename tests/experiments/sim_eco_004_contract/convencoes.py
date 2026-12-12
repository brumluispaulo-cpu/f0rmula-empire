"""SIM-ECO-004 — convenções de interface assumidas pela suíte de contrato.

O §7 da ESPECIFICACAO.md fixa nomes, assinaturas e retornos. Até a rev. 1.2 ele
não fixava a codificação de alguns argumentos, e cada escolha da suíte recebeu
um identificador C-NN (README). A rev. 1.3 (§11, L07, L14 e L15) fixou essas
enumerações; os valores abaixo seguem a L15 e cada C-NN indica se foi
confirmada ou alterada por ela. A suíte não escolhe regra de jogo: só a forma
de passar os dados.

Este módulo não importa o modelo sob teste.
"""

from __future__ import annotations

import unicodedata

# C-01 Categorias: códigos do §0.
CATEGORIAS = ("B", "S", "G")

# C-02 Perfis da IA (D28), grafia do §1/D28 sem acento.
PERFIS = ("inovadora", "conservadora", "agressiva", "formadora", "comercial", "equilibrada")

# C-03 Funções de pessoal (D13) e seus atributos, grafia do §3.1. Nomes das
# funções confirmados pela L15 (rev. 1.3).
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

# C-04 retirement_prob(kind, age, reserve_or_free, top5): kind pela L15;
# reserve_or_free é bool (L07, rev. 1.3; substitui o status textual das rev.
# 1.0–1.2). A regra "com contrato vigente só se idade ≥ 40" fica com o chamador.
KIND_PILOTO = "piloto"
KIND_FUNCIONARIO = "funcionario"
RESERVA_OU_LIVRE = True    # reserva ou sem contrato → ×1,3
TITULAR = False            # demais casos

# C-05 Agressividade: nível inteiro 1..5 (tabelas D20 e D31 em ordem crescente).
NIVEIS_AGRESSIVIDADE = (1, 2, 3, 4, 5)

# C-06 Clima para fatigue_per_minute: "normal", "calor", "chuva".
CLIMA_NORMAL, CLIMA_CALOR, CLIMA_CHUVA = "normal", "calor", "chuva"

# C-07 Modalidade de projeto (D30): "rapido", "normal", "prolongado".
MODALIDADES = ("rapido", "normal", "prolongado")

# C-08 Tipo de teste (D25): "sc" (simulador/computacional), "tunel", "pista".
TESTES = ("sc", "tunel", "pista")

# C-09 Pneus (D32): dicionários composto -> jogos; chaves fixadas pela L14.
SECOS = ("macio", "medio", "duro")
CHUVA = ("intermediario", "chuva")

# C-10 Obrigações (D27), forma da L15: {"tipo", "valor" (centavos), "vencimento" (dia)}.
TIPOS_OBRIGACAO = ("salario", "manutencao", "fornecedor", "parcela", "multa")
ORDEM_TIPO = {"salario": 0, "manutencao": 1, "fornecedor": 1, "parcela": 2, "multa": 3}

# C-11 Carro (D10/D31), forma da L15: {componente: {atributo: valor,
# "confiabilidade", "durabilidade", "complexidade", "condicao"}}, nomes do
# catálogo. opening_attributes devolve os três primeiros gerais; "condicao" é
# aceita (em [0, 100], SAT-11) mas não exigida, porque o §4.1 não a define na
# abertura.
ATRIBUTOS_GERAIS_COMPONENTE = ("confiabilidade", "durabilidade", "complexidade")
CONDICAO = "condicao"

# Instalações (L15).
INSTALACOES = ("sede", "fabrica", "garagem", "almoxarifado", "tunel", "supercomputador", "treinamento",
               "centro_aero", "centro_carroceria", "centro_potencia", "centro_hibrido",
               "centro_transmissao", "centro_chassi", "centro_auxiliares")

# C-12 Escalas: E, M, K, V de project_quality em 0..1 (o §4.2 já divide por 100);
# fatigue_pen de lap_delta em fração (0,05 = 5%); percentuais devolvidos por
# reducer_pct em inteiro 0..100; RNG = numpy.random.Generator.

# C-13 Textos devolvidos (fases, gravidades): até a rev. 1.2 comparados após
# normalização; a L15 (rev. 1.3) fixou as grafias e a comparação passou a ser
# exata. normalizar() fica só para mensagens de diagnóstico.
FASES = ("normal", "alerta", "restricao", "insolvencia")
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
    # §12.2 (rev. 1.4)
    "opening_balance": ("D05", "D01", "D07", "D08"),
    "initial_staff_counts": ("D18",),
    "market_top_up": ("D14",),
    "academy_transfer_fee": ("D19",),
    "sponsor_gp_payment": ("D22",),
    "profile_change": ("D28",),
    "regulated_limits": ("D23", "D30"),
    "fatigue_after_event": ("D20",),
}

DECISOES = tuple(f"D{n:02d}" for n in range(1, 34))

# Decisões sem função no §7. Até a rev. 1.3: D08, D14, D18 e D19 (P-CCD-01);
# o §12 da rev. 1.4 deu função a todas.
DECISOES_SEM_FUNCAO_NO_CONTRATO: tuple[str, ...] = ()
