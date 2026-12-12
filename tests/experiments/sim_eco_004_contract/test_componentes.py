"""D03, D09, D10 — componentes de abertura e atributos iniciais (RNG)."""

from __future__ import annotations

import statistics

import numpy as np
import pytest

import oraculo as o
from convencoes import ATRIBUTOS_GERAIS_COMPONENTE, CONDICAO

N_EQUIPES = 300          # amostra declarada para as propriedades estatísticas de D10
TOL_EQUILIBRIO = 0.001   # 0,1 p.p. de folga sobre ±1,5% pela gravação com 1 casa decimal
TOL_INDICE = 0.05 + 1e-9  # meia casa decimal
TOL_FISICO_REL = 0.005    # "precisão natural da unidade" não é fixada: 0,5% do ref


# ------------------------------------------------------------- D09 / D03

@pytest.mark.decisao("D09")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_missing_components_lista_fixa(contrato, cat):
    r = list(contrato("missing_components")(cat))
    assert len(r) == len(set(r)), f"repetidos: {r}"
    assert set(r) == o.COMPONENTES_FALTANTES[cat]


@pytest.mark.decisao("D03", "D09")
@pytest.mark.parametrize("cat,disponiveis,faltam", [("B", 13, 5), ("S", 15, 6), ("G", 15, 6)])
def test_missing_components_contagem_por_carro(contrato, catalogo, cat, disponiveis, faltam):
    """Bronze 8 de 13; Silver/Gold 9 de 15 (≈60%, D03)."""
    comps = o.componentes_da_categoria(catalogo, cat)
    assert len(comps) == disponiveis
    r = set(contrato("missing_components")(cat))
    assert r <= set(comps) and len(r) == faltam
    assert len(comps) - len(r) == disponiveis - faltam


# --------------------------------------------------------------------- D10

def _amostra(contrato, cat, n=N_EQUIPES, semente0=910_000):
    from conftest import gerador
    f = contrato("opening_attributes")
    return [f(cat, gerador(semente0 + i)) for i in range(n)]


_CACHE: dict = {}


@pytest.fixture
def amostras(contrato):
    """Amostra por categoria, gerada uma vez por sessão. Sem modelo, falha no
    corpo do teste (FAILED), não na preparação."""

    class _Amostras:
        def __getitem__(self, cat):
            if cat not in _CACHE:
                _CACHE[cat] = _amostra(contrato, cat)
            return _CACHE[cat]

    return _Amostras()


def _atributos_catalogo(equipe, catalogo, cat):
    for comp, attrs in equipe.items():
        for attr, valor in attrs.items():
            if attr in ATRIBUTOS_GERAIS_COMPONENTE or attr == CONDICAO:
                continue
            spec = catalogo["componentes"][comp][attr]
            if cat in spec["faixas"]:
                yield comp, attr, float(valor), spec


@pytest.mark.decisao("D10")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_estrutura(contrato, catalogo, amostras, cat):
    validos = set(o.componentes_da_categoria(catalogo, cat))
    presentes = validos - o.COMPONENTES_FALTANTES[cat]
    for equipe in amostras[cat][:20]:
        assert isinstance(equipe, dict)
        assert presentes <= set(equipe) <= validos, f"componentes: {sorted(equipe)}"
        for comp, attrs in equipe.items():
            esperados = {a for a, s in catalogo["componentes"][comp].items() if cat in s["faixas"]}
            faltando = (esperados | set(ATRIBUTOS_GERAIS_COMPONENTE)) - set(attrs)
            assert not faltando, f"{comp}: atributos ausentes {sorted(faltando)}"
            extras = set(attrs) - esperados - set(ATRIBUTOS_GERAIS_COMPONENTE) - {CONDICAO}
            assert not extras, f"{comp}: chaves fora do catálogo e da L15: {sorted(extras)}"
            if CONDICAO in attrs:  # L15/SAT-11: condição opcional na abertura, em [0, 100]
                assert 0 <= float(attrs[CONDICAO]) <= 100, f"{comp}: condicao {attrs[CONDICAO]}"


@pytest.mark.decisao("D10")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_faixas_por_atributo(catalogo, amostras, cat):
    """Rev. 1.2: "+" em [L, U] = [max(min, 0,92·ref), min(ponto médio ref–max, 1,04·ref)];
    "−" em [B, W] = [max(min, ponto médio min–ref, 0,96·ref), min(max, 1,08·ref)].
    100% dos valores (folga só de arredondamento)."""
    erros = []
    for i, equipe in enumerate(amostras[cat]):
        for comp, attr, v, spec in _atributos_catalogo(equipe, catalogo, cat):
            lo, hi = o.faixa_abertura(spec["faixas"][cat], spec["sentido"])
            tol = TOL_INDICE if spec["unidade"] == "indice" else TOL_FISICO_REL * spec["faixas"][cat]["ref"]
            if not (lo - tol <= v <= hi + tol):
                erros.append(f"equipe {i} {comp}.{attr}={v} fora de [{lo:.4g},{hi:.4g}]")
    assert not erros, "\n".join(erros[:20])


@pytest.mark.decisao("D10", "D26")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_dentro_do_catalogo_sem_folga(catalogo, amostras, cat):
    """Rev. 1.2 (§4.1 e saturação geral do §0): todo atributo de peça em
    [min, max] do catálogo da categoria, sem tolerância (critério A da D26)."""
    erros = []
    for i, equipe in enumerate(amostras[cat]):
        for comp, attr, v, spec in _atributos_catalogo(equipe, catalogo, cat):
            fx = spec["faixas"][cat]
            if not fx["min"] <= v <= fx["max"]:
                erros.append(f"equipe {i} {comp}.{attr}={v} fora de [{fx['min']}, {fx['max']}]")
    assert not erros, "\n".join(erros[:20])


# Atributos em que o limite do catálogo corta a faixa 0,92–1,04·ref (rev. 1.2).
FRONTEIRAS_CATALOGO = [
    ("B", "cambio", "eficiencia_transmissao", 90.0, 94.5),
    ("S", "cambio", "eficiencia_transmissao", 92.0, 95.75),
    ("G", "cambio", "eficiencia_transmissao", 94.0, 97.0),
    ("G", "motor", "rpm_max", 12000.0, 13500.0),
]


@pytest.mark.decisao("D10", "INFRA")
@pytest.mark.parametrize("cat,comp,attr,L,U", FRONTEIRAS_CATALOGO)
def test_faixa_abertura_oraculo_fronteiras_rev12(catalogo, cat, comp, attr, L, U):
    """Valores de L e U calculados à mão (ex.: B 90/93/96: 0,92·93 = 85,56 < 90 → L = 90;
    ponto médio 94,5 < 1,04·93 = 96,72 → U = 94,5). Na rev. 1.0 L seria 85,56."""
    s = catalogo["componentes"][comp][attr]
    assert o.faixa_abertura(s["faixas"][cat], s["sentido"]) == pytest.approx((L, U))


@pytest.mark.decisao("INFRA", "D10")
def test_faixa_abertura_contem_ref_e_fica_no_catalogo(catalogo):
    """Por construção L ≤ ref ≤ U e B ≤ ref ≤ W, dentro de [min, max] (§4.1)."""
    for comp, attrs in catalogo["componentes"].items():
        for attr, s in attrs.items():
            for cat, fx in s["faixas"].items():
                lo, hi = o.faixa_abertura(fx, s["sentido"])
                assert fx["min"] <= lo <= fx["ref"] <= hi <= fx["max"], (comp, attr, cat, lo, hi)


@pytest.mark.decisao("D10", "D26")
@pytest.mark.parametrize("cat,comp,attr,L,U", FRONTEIRAS_CATALOGO)
def test_opening_attributes_fronteira_do_catalogo(amostras, cat, comp, attr, L, U):
    """Fronteiras da rev. 1.2 nos atributos em que o catálogo corta a faixa: aqui
    L = min do catálogo, então nenhum valor pode ficar abaixo, sem folga (na rev.
    1.0 cerca de metade dos sorteios brutos de eficiencia_transmissao ficaria
    abaixo do mínimo). Do lado de U vale a folga de arredondamento do teste de
    faixas (a precisão natural da unidade não é fixada)."""
    vs = [float(e[comp][attr]) for e in amostras[cat] if comp in e]
    assert len(vs) == len(amostras[cat]), f"{comp} ausente em alguma equipe"
    assert min(vs) >= L, f"mínimo {min(vs)} < L={L}"
    assert max(vs) <= U + TOL_FISICO_REL * U, f"máximo {max(vs)} > U={U}"


@pytest.mark.decisao("D10")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_gerais_e_uma_casa(amostras, cat):
    """Confiabilidade/durabilidade 55–75; complexidade 40–60; 0–100 com 1 casa."""
    faixas = {"confiabilidade": (55, 75), "durabilidade": (55, 75), "complexidade": (40, 60)}
    for equipe in amostras[cat]:
        for comp, attrs in equipe.items():
            for nome, (lo, hi) in faixas.items():
                v = float(attrs[nome])
                assert lo <= v <= hi, f"{comp}.{nome}={v}"
                assert abs(v * 10 - round(v * 10)) < 1e-6, f"{comp}.{nome}={v} sem 1 casa decimal"


@pytest.mark.decisao("D10")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_indices_com_uma_casa(catalogo, amostras, cat):
    for equipe in amostras[cat][:50]:
        for comp, attr, v, spec in _atributos_catalogo(equipe, catalogo, cat):
            if spec["unidade"] == "indice":
                assert abs(v * 10 - round(v * 10)) < 1e-6, f"{comp}.{attr}={v}"


@pytest.mark.decisao("D10")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_equilibrio_por_equipe(catalogo, amostras, cat):
    """Desvio relativo médio da equipe (sentido de desempenho) em [−1,5%, +1,5%]."""
    for i, equipe in enumerate(amostras[cat]):
        desvios = [o.desvio_desempenho(v, s["faixas"][cat]["ref"], s["sentido"])
                   for _, _, v, s in _atributos_catalogo(equipe, catalogo, cat)]
        m = statistics.fmean(desvios)
        assert -0.015 - TOL_EQUILIBRIO <= m <= 0.015 + TOL_EQUILIBRIO, f"equipe {i}: média {m:.5f}"


@pytest.mark.decisao("D10")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_propriedades_estatisticas(catalogo, amostras, cat):
    """Amostra de 300 equipes. Declarado:
    - média de confiabilidade/durabilidade = 65 ± 0,6 e complexidade = 50 ± 0,6
      (U(55,75)/U(40,60): erro-padrão ≈ 0,11 com ~2.500 valores; folga ≈ 5σ);
    - fator valor/ref dos índices "+" usa a faixa: P01 < 0,935 e P99 > 1,025;
    - média do fator dos índices "+" em [0,975; 0,995] (U(0,92;1,04) tem média
      0,98; o reescalonamento para −1,5% a eleva um pouco);
    - valores variam entre equipes (desvio-padrão > 0 em cada atributo)."""
    gerais = {n: [] for n in ATRIBUTOS_GERAIS_COMPONENTE}
    fatores, por_attr = [], {}
    for equipe in amostras[cat]:
        for comp, attrs in equipe.items():
            for n in gerais:
                gerais[n].append(float(attrs[n]))
        for comp, attr, v, s in _atributos_catalogo(equipe, catalogo, cat):
            por_attr.setdefault((comp, attr), []).append(v)
            if s["unidade"] == "indice" and s["sentido"] == "+":
                fatores.append(v / s["faixas"][cat]["ref"])
    assert abs(statistics.fmean(gerais["confiabilidade"]) - 65) <= 0.6
    assert abs(statistics.fmean(gerais["durabilidade"]) - 65) <= 0.6
    assert abs(statistics.fmean(gerais["complexidade"]) - 50) <= 0.6
    p01, p99 = np.percentile(fatores, [1, 99])
    assert p01 < 0.935 and p99 > 1.025, (p01, p99)
    assert 0.975 <= statistics.fmean(fatores) <= 0.995
    constantes = [k for k, vs in por_attr.items() if statistics.pstdev(vs) == 0]
    assert not constantes, f"atributos iguais em todas as equipes: {constantes[:5]}"


@pytest.mark.decisao("D10", "D26")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_attributes_determinismo_por_semente(contrato, cat):
    from conftest import gerador
    f = contrato("opening_attributes")
    assert f(cat, gerador(42)) == f(cat, gerador(42))
    assert f(cat, gerador(42)) != f(cat, gerador(43))
