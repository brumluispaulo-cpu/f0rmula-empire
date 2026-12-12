"""D02 (alterada pela D11), D11, D28 — idades e incrementos de instalação (RNG)."""

from __future__ import annotations

from collections import Counter

import pytest

import oraculo as o
from conftest import gerador
from auxiliares import eh_inteiro
from convencoes import INSTALACOES, PERFIS

N_MUNDOS = 400  # amostra declarada para a uniformidade dentro das faixas


def _faixa(cat, idade):
    for (a, b), n in o.DISTRIBUICAO_IDADES[cat]:
        if a <= idade <= b:
            return (a, b)
    return None


@pytest.mark.decisao("D02", "D11")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("semente", [1, 2, 530001, 530002])
def test_age_distribution_contagem_exata_por_faixa(contrato, cat, semente):
    idades = list(contrato("age_distribution")(cat, gerador(semente)))
    assert len(idades) == o.GRID[cat]
    assert all(eh_inteiro(i) for i in idades), idades
    por_faixa = Counter(_faixa(cat, int(i)) for i in idades)
    assert None not in por_faixa, f"idade fora das faixas: {idades}"
    assert dict(por_faixa) == {f: n for f, n in o.DISTRIBUICAO_IDADES[cat]}


@pytest.mark.decisao("D11")
def test_age_distribution_maximos_da_d11(contrato):
    """D11 substitui a D02: máximos B 8, S 15, G 20; Gold toda acima de 5 anos."""
    for s in range(30):
        b = contrato("age_distribution")("B", gerador(s))
        sv = contrato("age_distribution")("S", gerador(s))
        g = contrato("age_distribution")("G", gerador(s))
        assert max(b) <= 8 and max(sv) <= 15 and min(sv) >= 1 and min(g) >= 6 and max(g) <= 20


@pytest.mark.decisao("D11")
@pytest.mark.parametrize("cat", ["S", "G"])
def test_age_distribution_uniforme_na_faixa(contrato, cat):
    """400 mundos; cada inteiro da faixa com frequência 1/5 ± 5σ binomial."""
    cont = {f: Counter() for f, _ in o.DISTRIBUICAO_IDADES[cat]}
    for s in range(N_MUNDOS):
        for i in contrato("age_distribution")(cat, gerador(700_000 + s)):
            cont[_faixa(cat, int(i))][int(i)] += 1
    for (a, b), n in o.DISTRIBUICAO_IDADES[cat]:
        total = n * N_MUNDOS
        p = 1 / (b - a + 1)
        sigma = (total * p * (1 - p)) ** 0.5
        for idade in range(a, b + 1):
            assert abs(cont[(a, b)][idade] - total * p) <= 5 * sigma, (cat, idade, cont[(a, b)])


@pytest.mark.decisao("D11", "D26")
def test_age_distribution_determinismo(contrato):
    f = contrato("age_distribution")
    assert list(f("S", gerador(9))) == list(f("S", gerador(9)))


# ------------------------------------------------------------ instalações

@pytest.mark.decisao("D11", "D28")
@pytest.mark.parametrize("perfil", PERFIS)
@pytest.mark.parametrize("cat,idades", [("B", (0, 1, 4, 8)), ("S", (1, 7, 15)), ("G", (6, 13, 20))])
def test_facility_increments_um_por_ano(contrato, perfil, cat, idades):
    """Cada ano de idade = 1 incremento; nenhum valor negativo; nenhuma instalação
    passa o teto de nível da abertura (B3/S5/G7), seja o valor lido como
    incrementos ou como nível final (ambiguidade A-05)."""
    f = contrato("facility_increments")
    for idade in idades:
        for s in range(5):
            r = f(perfil, cat, idade, gerador(1000 * idade + s))
            assert isinstance(r, dict)
            assert all(eh_inteiro(v) and v >= 0 for v in r.values()), r
            assert sum(r.values()) == idade, f"{perfil}/{cat}/idade {idade}: soma {sum(r.values())} ≠ {idade}: {r}"
            assert all(v <= o.TETO_NIVEL_ABERTURA[cat] for v in r.values()), r


@pytest.mark.decisao("D11")
@pytest.mark.parametrize("perfil", PERFIS)
@pytest.mark.parametrize("cat,idade", [("B", 8), ("S", 15), ("G", 20)])
def test_facility_increments_nomes_da_L15_e_restricoes(contrato, perfil, cat, idade):
    """Rev. 1.3: chaves = nomes de instalação da L15; almoxarifado ≤ 5; sem centro
    híbrido na Bronze (§1, D11). 20 sorteios por caso."""
    f = contrato("facility_increments")
    for s in range(20):
        r = f(perfil, cat, idade, gerador(31_000 + s))
        fora = set(r) - set(INSTALACOES)
        assert not fora, f"instalações fora da L15: {sorted(fora)}"
        assert r.get("almoxarifado", 0) <= 5, r
        if cat == "B":
            assert r.get("centro_hibrido", 0) == 0, f"centro híbrido na Bronze: {r}"


@pytest.mark.decisao("D11", "D26")
def test_facility_increments_determinismo(contrato):
    f = contrato("facility_increments")
    assert f("formadora", "G", 17, gerador(5)) == f("formadora", "G", 17, gerador(5))
