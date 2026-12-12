"""D31, D33 (competição) e D27 (insolvência)."""

from __future__ import annotations

import math
from collections import Counter

import numpy as np
import pytest

import oraculo as o
from auxiliares import real
from convencoes import normalizar


# --------------------------------------------------------- D31 quebras

@pytest.mark.decisao("D31")
def test_failure_hazard_calibracao_3pct(contrato):
    """Confiabilidade 50, boa condição, ≤110 °C, agressividade 3: 3% de abandono
    mecânico em 305 km (h0 = −ln 0,97 / 305)."""
    h = float(contrato("failure_hazard")(50.0, 100.0, 90.0, 3))
    real(1 - math.exp(-h * 305), 0.03, "P(falha em 305 km)", rel=1e-9)


@pytest.mark.decisao("D31")
@pytest.mark.parametrize("conf,cond,temp,agr", [
    (50, 100, 90, 1), (50, 100, 90, 2), (50, 100, 90, 4), (50, 100, 90, 5),
    (0, 100, 90, 3), (100, 100, 90, 3), (75.5, 100, 90, 3),
    (50, 32, 90, 3), (50, 30.5, 90, 3), (50, 30, 90, 3), (50, 29, 90, 3), (50, 15, 90, 3), (50, 0, 90, 3),
    (50, 100, 110, 3), (50, 100, 110.1, 3), (50, 100, 130, 3),
    (62, 12, 115, 5),
])
def test_failure_hazard(contrato, conf, cond, temp, agr):
    real(contrato("failure_hazard")(float(conf), float(cond), float(temp), agr),
         o.risco_falha(conf, cond, temp, agr), f"h({conf},{cond},{temp},{agr})")


@pytest.mark.decisao("D31")
def test_failure_hazard_multiplicadores(contrato):
    f = contrato("failure_hazard")
    base = float(f(50.0, 100.0, 90.0, 3))
    real(float(f(50.0, 0.0, 90.0, 3)) / base, 5.0, "condição 0 → ×5")
    real(float(f(50.0, 30.0, 90.0, 3)) / base, 1.0, "condição 30 → ×1")
    real(float(f(50.0, 100.0, 110.0, 3)) / base, 1.0, "110 °C → ×1")
    real(float(f(50.0, 100.0, 111.0, 3)) / base, 1.5, ">110 °C → ×1,5")
    real(float(f(50.0, 100.0, 90.0, 5)) / base, 1.9, "agressividade 5")


# --------------------------------------------------------- D33 incidentes

@pytest.mark.decisao("D33")
@pytest.mark.parametrize("u,g", [(0.0, "leve"), (0.25, "leve"), (0.4999, "leve"), (0.5, "moderado"),
                                 (0.7999, "moderado"), (0.8, "grave"), (0.9499, "grave"), (0.95, "total"),
                                 (0.999999, "total")])
def test_incident_severity_fronteiras(contrato, u, g):
    """Leve 50%, moderado 30%, grave 15%, total 5%, intervalos [a, b) (C-14)."""
    assert normalizar(contrato("incident_severity")(u)) == g == o.gravidade_incidente(u)


@pytest.mark.decisao("D33")
def test_incident_severity_frequencias(contrato):
    """u ~ U(0,1), 20.000 sorteios (semente 33): frequências 50/30/15/5% ± 5σ."""
    u = np.random.Generator(np.random.PCG64(np.random.SeedSequence(33))).random(20_000)
    f = contrato("incident_severity")
    cont = Counter(normalizar(f(float(x))) for x in u)
    for g, p in (("leve", 0.50), ("moderado", 0.30), ("grave", 0.15), ("total", 0.05)):
        sigma = math.sqrt(20_000 * p * (1 - p))
        assert abs(cont[g] - 20_000 * p) <= 5 * sigma, cont


# ---------------------------------------------------------- D31 lap_delta

@pytest.mark.decisao("D31")
@pytest.mark.parametrize("C,P,A,Est,X,fad", [
    (50, 50, 50, 50, 50, 0.0), (100, 100, 100, 100, 100, 0.0), (0, 0, 0, 0, 0, 0.0),
    (72.4, 61.0, 55.0, 40.0, 90.0, 0.0), (50, 50, 50, 50, 50, 0.05), (30, 80, 10, 95, 0, 0.012),
])
def test_lap_delta(contrato, C, P, A, Est, X, fad):
    real(contrato("lap_delta")(C, P, A, Est, X, fad), o.delta_volta(C, P, A, Est, X, fad), "δ", abs_=1e-15)


@pytest.mark.decisao("D31")
def test_lap_delta_amplitude_3pct(contrato):
    """Melhor e pior conjunto distam ≈3% (componentes 1,5; piloto 0,75; acerto 0,3;
    estratégia 0,3; experiência 0,15 p.p.)."""
    f = contrato("lap_delta")
    real(f(0, 0, 0, 0, 0, 0.0) - f(100, 100, 100, 100, 100, 0.0), 0.03, "amplitude", abs_=1e-15)
    real(f(0, 50, 50, 50, 50, 0.0) - f(100, 50, 50, 50, 50, 0.0), 0.015, "componentes", abs_=1e-15)
    real(f(50, 0, 50, 50, 50, 0.0) - f(50, 100, 50, 50, 50, 0.0), 0.0075, "piloto", abs_=1e-15)
    real(f(50, 50, 50, 50, 0, 0.0) - f(50, 50, 50, 50, 100, 0.0), 0.0015, "experiência", abs_=1e-15)


# ---------------------------------------------------- D31 capability_scores

def _carro(catalogo, cat, p, comps=None):
    """Carro com todos os atributos na posição p (0 pior, 1 melhor)."""
    carro = {}
    for c in comps or o.componentes_da_categoria(catalogo, cat):
        carro[c] = {}
        for a, s in catalogo["componentes"][c].items():
            if cat not in s["faixas"]:
                continue
            fx = s["faixas"][cat]
            carro[c][a] = fx["min"] + p * (fx["max"] - fx["min"]) if s["sentido"] == "+" \
                else fx["max"] - p * (fx["max"] - fx["min"])
    return carro


def _carro_ref(catalogo, cat):
    return {c: {a: s["faixas"][cat]["ref"] for a, s in catalogo["componentes"][c].items() if cat in s["faixas"]}
            for c in o.componentes_da_categoria(catalogo, cat)}


CAPACIDADES = ("potencia_velocidade", "aceleracao", "aerodinamica", "frenagem", "aderencia_mecanica")


def _comparar(obtido, esperado, ctx):
    assert set(CAPACIDADES) <= set(obtido) or all(esperado[k] is None for k in set(CAPACIDADES) - set(obtido)), \
        f"{ctx}: chaves {sorted(obtido)}"
    for k in CAPACIDADES:
        if esperado[k] is None:
            continue  # capacidade sem nenhum termo presente: não definida (A-09)
        real(obtido[k], esperado[k], f"{ctx} {k}", rel=1e-9, abs_=1e-9)


@pytest.mark.decisao("D31")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("p", [0.0, 0.5, 1.0, 0.237])
def test_capability_scores_posicao_uniforme(contrato, catalogo, cat, p):
    """Todos os atributos na posição p → todas as capacidades = 100·p."""
    r = contrato("capability_scores")(_carro(catalogo, cat, p), catalogo, cat)
    _comparar(r, {k: 100 * p for k in CAPACIDADES}, f"{cat} p={p}")


@pytest.mark.decisao("D31")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_capability_scores_carro_referencia(contrato, catalogo, cat):
    """Carro nos valores 'ref' do catálogo (posições não triviais, ex. câmbio B
    tempo_troca 80 em 50–120 → 0,571)."""
    carro = _carro_ref(catalogo, cat)
    _comparar(contrato("capability_scores")(carro, catalogo, cat), o.notas_capacidade(carro, catalogo, cat),
              f"ref {cat}")


@pytest.mark.decisao("D31")
def test_capability_scores_peso_individual_e_renormalizacao_bronze(contrato, catalogo):
    """Bronze sem ERS/turbo: potencia_velocidade = (0,35·motor.potencia + 0,05·rpm
    + 0,10·câmbio + 0,35·arrasto)/0,85. Só motor.potencia sobe para a posição 1."""
    carro = _carro(catalogo, "B", 0.5)
    carro["motor"]["potencia"] = 500.0
    r = contrato("capability_scores")(carro, catalogo, "B")
    real(r["potencia_velocidade"], 100 * (0.5 + 0.35 * 0.5 / 0.85), "B potencia_velocidade")
    real(r["aceleracao"], 50.0, "aceleração inalterada")


@pytest.mark.decisao("D31")
def test_capability_scores_termo_estrela(contrato, catalogo):
    """'*.arrasto' = média nos componentes que têm o atributo; todos os arrastos na
    posição 1 em S → +0,35·0,5 em potencia_velocidade."""
    carro = _carro(catalogo, "S", 0.5)
    for c, attrs in carro.items():
        if "arrasto" in attrs:
            attrs["arrasto"] = catalogo["componentes"][c]["arrasto"]["faixas"]["S"]["min"]
    r = contrato("capability_scores")(carro, catalogo, "S")
    real(r["potencia_velocidade"], 100 * (0.5 + 0.35 * 0.5), "S potencia_velocidade")
    _comparar(r, o.notas_capacidade(carro, catalogo, "S"), "S arrasto ótimo")


@pytest.mark.decisao("D31", "D09")
@pytest.mark.parametrize("cat,ausentes", [
    ("B", ("asa_dianteira", "sidepods", "cobertura")),
    ("S", ("asa_traseira", "freios", "ers")),
    ("G", ("assoalho", "turbo")),
])
def test_capability_scores_renormaliza_componentes_ausentes(contrato, catalogo, cat, ausentes):
    """Carro sem alguns componentes (como na abertura, D09): termos ausentes
    renormalizados, '*' só sobre os presentes; posições diferentes por família
    de atributo para dar poder de detecção. O carro de abertura completo da
    Bronze não é usado: fica sem nenhum termo de aerodinâmica (A-09)."""
    comps = [c for c in o.componentes_da_categoria(catalogo, cat) if c not in ausentes]
    carro = _carro(catalogo, cat, 0.3, comps)
    for c in carro:
        for a in carro[c]:
            if a in ("peso", "arrasto", "potencia", "eficiencia", "aderencia_mecanica"):
                s = catalogo["componentes"][c][a]
                fx = s["faixas"][cat]
                p = {"peso": 0.8, "arrasto": 0.1, "potencia": 0.9, "eficiencia": 0.65, "aderencia_mecanica": 0.45}[a]
                carro[c][a] = fx["min"] + p * (fx["max"] - fx["min"]) if s["sentido"] == "+" \
                    else fx["max"] - p * (fx["max"] - fx["min"])
    esperado = o.notas_capacidade(carro, catalogo, cat)
    assert None not in esperado.values()
    _comparar(contrato("capability_scores")(carro, catalogo, cat), esperado, f"{cat} sem {ausentes}")


# ------------------------------------------------------------- D27 insolvência

@pytest.mark.decisao("D27")
@pytest.mark.parametrize("dias,fase", [(0, "alerta"), (1, "alerta"), (29, "alerta"), (30, "restricao"),
                                       (31, "restricao"), (119, "restricao"), (120, "insolvencia"),
                                       (121, "insolvencia"), (400, "insolvencia")])
def test_insolvency_phase(contrato, dias, fase):
    assert normalizar(contrato("insolvency_phase")(dias)) == fase == o.fase_insolvencia(dias)


@pytest.mark.decisao("D27")
def test_insolvency_phase_90_dias_nao_e_insolvencia(contrato):
    """D27 amplia os 90 dias do GDD: 90 dias ainda é restrição."""
    assert normalizar(contrato("insolvency_phase")(90)) == "restricao"


@pytest.mark.decisao("D27")
@pytest.mark.parametrize("semente", [1, 2, 3])
def test_payment_order(contrato, semente):
    """salários → manutenção/fornecedores → parcelas → multas; nada some nem duplica."""
    from convencoes import ORDEM_TIPO, TIPOS_OBRIGACAO
    rng = np.random.Generator(np.random.PCG64(semente))
    obrig = [{"id": i, "tipo": str(rng.choice(TIPOS_OBRIGACAO)), "valor": int(rng.integers(1, 10**8)),
              "vencimento_dia": int(rng.integers(0, 200))} for i in range(25)]
    r = list(contrato("payment_order")([dict(x) for x in obrig]))
    assert sorted(x["id"] for x in r) == list(range(25)), "obrigações perdidas ou duplicadas"
    originais = {x["id"]: x for x in obrig}
    assert all(originais[x["id"]].items() <= dict(x).items() for x in r), "obrigações alteradas"
    ordens = [ORDEM_TIPO[x["tipo"]] for x in r]
    assert ordens == sorted(ordens), [x["tipo"] for x in r]


@pytest.mark.decisao("D27")
def test_payment_order_lista_vazia(contrato):
    assert list(contrato("payment_order")([])) == []
