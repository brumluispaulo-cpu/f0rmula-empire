"""Presença do contrato §7, igualdade jogador/IA por assinatura, independência
da suíte e integridade dos catálogos congelados."""

from __future__ import annotations

import ast
import inspect
from pathlib import Path

import pytest

from convencoes import FUNCOES_CONTRATO

AQUI = Path(__file__).resolve().parent
CAPACIDADES = {"potencia_velocidade", "aceleracao", "aerodinamica", "frenagem", "aderencia_mecanica"}

ARGUMENTOS = {
    "inflation": ["t"], "opening_cash": ["category", "age", "season"],
    "first_year_cap": ["category", "age", "season"],
    "reducer_pct": ["free_cash", "cap", "first_contract", "opening_capital"],
    "investor_settlement": ["annual", "target", "position"], "sponsor_schedule": ["category", "value"],
    "sponsor_final": ["final_base", "target", "position"], "missing_components": ["category"],
    "opening_attributes": ["category", "rng"], "age_distribution": ["category", "rng"],
    "facility_increments": ["profile", "category", "age", "rng"],
    "salary_reference": ["role", "market_value", "season"],
    "market_value": ["role", "attrs", "age", "potential_est"],
    "offer_score": ["offer", "reference", "reputation", "years", "age", "reserve", "admin_bonus", "noise"],
    "accepts": ["best_score", "current_score_or_None"],
    "retirement_prob": ["kind", "age", "reserve_or_free", "top5"],
    "fatigue_per_minute": ["resistance", "weather", "aggression"],
    "project_quality": ["E", "M", "K", "modality", "V"],
    "project_gain": ["Q", "points", "limit", "current", "direction", "F"],
    "test_margin": ["m", "precision", "level", "kind"], "knowledge_after_regulation": ["K"],
    "xp_needed": ["K"], "theoretical_life": ["base_km", "durability", "category"],
    "express_order": ["category", "n_parts", "season"], "cancel_refund": ["price"],
    "tyre_purchase_valid": ["dry", "wet"],
    "failure_hazard": ["conf", "cond_min", "temp", "aggression"], "incident_severity": ["u"],
    "insolvency_phase": ["days"], "payment_order": ["obligations"],
    "capability_scores": ["car", "catalog", "category"],
    "lap_delta": ["C", "P", "A", "Est", "X", "fatigue_pen"],
    "opening_balance": ["category", "age", "facility_levels", "season"],
    "initial_staff_counts": ["category", "facility_levels"],
    "market_top_up": ["employed", "free"],
    "academy_transfer_fee": ["paid_fees_cents"],
    "sponsor_gp_payment": ["slots", "gp_index", "started_car1", "started_car2"],
    "profile_change": ["profile", "crisis_streak", "rich_streak", "u"],
    "regulated_limits": ["entry", "category", "n_changes", "affected"],
    "fatigue_after_event": ["minutes_by_day", "resistance", "weather", "aggression"],
}
assert set(ARGUMENTOS) == set(FUNCOES_CONTRATO)


def _marcas(nome):
    return pytest.mark.decisao(*FUNCOES_CONTRATO[nome])


@pytest.mark.parametrize("nome", [pytest.param(n, marks=_marcas(n)) for n in FUNCOES_CONTRATO])
def test_funcao_do_contrato_existe_com_aridade(contrato, nome):
    """Cada função do §7 existe; o número de parâmetros posicionais confere
    (nomes não são exigidos: o §7 fixa a ordem)."""
    fn = contrato(nome)
    try:
        assinatura = inspect.signature(fn)
    except (TypeError, ValueError):
        return  # funções nativas sem assinatura inspecionável
    params = [p for p in assinatura.parameters.values()
              if p.kind in (p.POSITIONAL_ONLY, p.POSITIONAL_OR_KEYWORD)]
    variadico = any(p.kind == p.VAR_POSITIONAL for p in assinatura.parameters.values())
    assert variadico or len(params) >= len(ARGUMENTOS[nome]), \
        f"{nome}{assinatura}: esperados {len(ARGUMENTOS[nome])} parâmetros {ARGUMENTOS[nome]}"
    obrigatorios = [p for p in params if p.default is p.empty]
    assert len(obrigatorios) <= len(ARGUMENTOS[nome]), f"{nome}{assinatura}: parâmetros obrigatórios a mais"


PROIBIDOS = ("player", "jogador", "human", "humano", "is_ai", "ia", "ai", "is_player", "controlled")


@pytest.mark.decisao("D01", "D05", "D06", "D07", "D08", "D09", "D10", "D12", "D26", "D28")
def test_igualdade_jogador_ia_por_assinatura(contrato):
    """Regras iguais jogador/IA: nenhuma função do §7 recebe parâmetro que
    distinga o jogador (o jogador é a equipe 0 com perfil equilibrada)."""
    achados = []
    for nome in FUNCOES_CONTRATO:
        try:
            params = inspect.signature(contrato(nome)).parameters
        except (TypeError, ValueError):
            continue
        achados += [f"{nome}({p})" for p in params if p.lower() in PROIBIDOS or "player" in p.lower()
                    or "jogador" in p.lower()]
    assert not achados, achados


@pytest.mark.decisao("D26")
def test_funcoes_puras_sem_estado_global(contrato):
    """Funções puras: chamadas repetidas com as mesmas entradas dão o mesmo resultado
    e não alteram os argumentos (amostra das funções sem RNG)."""
    casos = [("inflation", (7,)), ("opening_cash", ("S", 3, 4)), ("reducer_pct", (10**8, 25 * 10**8, True, 7 * 10**8)),
             ("offer_score", (100, 100, 10, 2, 25, False)), ("lap_delta", (60, 55, 50, 45, 40, 0.0)),
             ("insolvency_phase", (45,))]
    for nome, args in casos:
        f = contrato(nome)
        assert f(*args) == f(*args), nome
    entrada = {"unidade": "indice", "sentido": "+", "faixas": {"G": {"min": 30, "ref": 60, "max": 90}}}
    copia = {"unidade": "indice", "sentido": "+", "faixas": {"G": {"min": 30, "ref": 60, "max": 90}}}
    contrato("regulated_limits")(entrada, "G", 3, True)
    assert entrada == copia, "regulated_limits mutou a entrada do catálogo"
    empregados, livres = {"tecnico": 9}, {"tecnico": 1}
    contrato("market_top_up")(empregados, livres)
    assert (empregados, livres) == ({"tecnico": 9}, {"tecnico": 1}), "market_top_up mutou a entrada"
    original = [{"tipo": "multa", "valor": 500, "vencimento": 3}, {"tipo": "salario", "valor": 900, "vencimento": 7}]
    obrig = [dict(x) for x in original]
    contrato("payment_order")(obrig)
    assert obrig == original, "payment_order mutou a entrada"


# ------------------------------------------------------- independência

MODULOS_SUITE = ("oraculo.py", "convencoes.py", "auxiliares.py", "invariantes.py")
IMPORTS_PERMITIDOS = {"__future__", "copy", "math", "decimal", "numbers", "statistics", "unicodedata", "numpy",
                      "csv", "hashlib", "pathlib", "collections", "itertools", "dataclasses"}


@pytest.mark.decisao("INFRA")
@pytest.mark.parametrize("arquivo", MODULOS_SUITE)
def test_oraculo_nao_importa_o_modelo(arquivo):
    """O esperado nunca vem do modelo: os módulos de cálculo da suíte só importam
    biblioteca padrão e numpy."""
    arvore = ast.parse((AQUI / arquivo).read_text(encoding="utf-8"))
    for no in ast.walk(arvore):
        if isinstance(no, ast.Import):
            nomes = [a.name.split(".")[0] for a in no.names]
        elif isinstance(no, ast.ImportFrom):
            nomes = [(no.module or "").split(".")[0]]
        else:
            if isinstance(no, ast.Call) and getattr(no.func, "attr", "") in ("import_module", "__import__"):
                pytest.fail(f"{arquivo}: importação dinâmica")
            continue
        fora = [n for n in nomes if n not in IMPORTS_PERMITIDOS]
        assert not fora, f"{arquivo}: importa {fora}"


# ------------------------------------------------------------ catálogos

@pytest.mark.decisao("INFRA", "D31", "D10")
def test_catalogo_atributos_integridade(catalogo):
    comps = catalogo["componentes"]
    assert len(comps) == 15
    especificos = sum(1 for c in comps.values() for a in c if a != "peso")
    assert especificos == 77  # ESPECIFICACAO.md: 77 atributos específicos + peso
    for c, attrs in comps.items():
        assert "peso" in attrs, c
        for a, s in attrs.items():
            assert s["sentido"] in "+-"
            for cat, f in s["faixas"].items():
                assert f["min"] < f["ref"] < f["max"], (c, a, cat)
    for cap, pesos in catalogo["capacidades"].items():
        assert abs(sum(pesos.values()) - 1) < 1e-9, cap
    assert set(catalogo["capacidades"]) == CAPACIDADES


@pytest.mark.decisao("INFRA", "D31")
def test_catalogo_pistas_integridade(pistas):
    tres_setores = {"005", "007", "008", "009", "010", "013", "014", "018", "023", "049"}
    assert len(pistas["pistas"]) == 49
    for p in pistas["pistas"]:
        n = len(p["setores"])
        assert n == (3 if p["id"] in tres_setores else 5), p["id"]
        assert abs(sum(s["fracao_tempo"] for s in p["setores"]) - 1) < 1e-9
        for s in p["setores"]:
            assert sum(s["exigencias"].values()) == 100
            assert set(s["exigencias"]) == CAPACIDADES, p["id"]
