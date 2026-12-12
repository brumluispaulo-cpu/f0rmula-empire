"""D01, D05, D07, D08, D21 — inflação, caixa de abertura e teto do 1º ano."""

from __future__ import annotations

from decimal import Decimal

import pytest

import oraculo as o
from auxiliares import centavos, real

TEMPORADAS = (1, 2, 15)


# --------------------------------------------------------------- D21 inflação

@pytest.mark.decisao("D21")
@pytest.mark.parametrize("t,esperado", [(1, 1.0), (2, 1.03), (15, 1.03 ** 14), (100, 1.03 ** 99)])
def test_inflation_valores(contrato, t, esperado):
    real(contrato("inflation")(t), esperado, f"inflation({t})", rel=1e-12)


@pytest.mark.decisao("D21")
def test_inflation_t15_exemplo_do_registro(contrato):
    # ECO-003-D07: I(15) = 1,03^14 ≈ 1,5126
    assert round(float(contrato("inflation")(15)), 4) == 1.5126


# ------------------------------------------------------- D05/D01/D07 abertura

@pytest.mark.decisao("D05", "D07", "D21")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("t", TEMPORADAS)
@pytest.mark.parametrize("idade", [1, 5, 8])
def test_opening_cash_estabelecidas(contrato, cat, idade, t):
    """8% do teto normal (2,0/6,0/16,0 mi) × I(t), sem variação por idade/porte."""
    centavos(contrato("opening_cash")(cat, idade, t), o.caixa_abertura_aceitos(cat, idade, t),
             f"opening_cash({cat},{idade},{t})")


@pytest.mark.decisao("D05", "D01", "D07", "D08", "D21")
@pytest.mark.parametrize("t", TEMPORADAS)
def test_opening_cash_estreante_bronze(contrato, t):
    """Estreante Bronze: 2,0 + 5,0 mi × I(t). O pagamento das instalações
    mínimas (D08) é desembolso do dia 1, não reduz o caixa de abertura."""
    centavos(contrato("opening_cash")("B", 0, t), o.caixa_abertura_aceitos("B", 0, t),
             f"opening_cash(B,0,{t})")


@pytest.mark.decisao("D05", "D01")
def test_opening_cash_valores_nominais_t1(contrato):
    f = contrato("opening_cash")
    assert [f("B", 3, 1), f("S", 3, 1), f("G", 10, 1), f("B", 0, 1)] == \
        [200_000_000, 600_000_000, 1_600_000_000, 700_000_000]


@pytest.mark.decisao("D01", "D05")
@pytest.mark.parametrize("cat", ["S", "G"])
def test_opening_cash_bonus_so_na_bronze(contrato, cat):
    """D01: bônus só para estreantes Bronze; equipe nova em S/G recebe só D05."""
    centavos(contrato("opening_cash")(cat, 0, 1), o.CAPITAL_D05[cat], f"opening_cash({cat},0,1)")


@pytest.mark.decisao("D21", "D05")
def test_opening_cash_arredonda_uma_vez(contrato):
    """D21: base × I(t) arredondado uma vez; em t=15 a composição ano a ano
    (arred(arred(...)×1,03)) dá outro centavo para 2,0 mi."""
    composto = 200_000_000
    for _ in range(14):
        composto = o.arred(Decimal(composto) * Decimal("1.03"))
    unico = o.corrigido(200_000_000, 15)
    assert composto != unico  # o caso tem poder de detecção
    centavos(contrato("opening_cash")("B", 2, 15), unico, "opening_cash(B,2,15)")


@pytest.mark.decisao("D07")
def test_opening_cash_exemplo_d07_t15(contrato):
    """ECO-003-D07, T15: D05 Bronze 3,03 mi; Silver 9,08; Gold 24,20 (2 casas, em mi)."""
    f = contrato("opening_cash")
    obtidos = [round(f(c, 6, 15) / o.MI, 2) for c in ("B", "S", "G")]
    assert obtidos == [3.03, 9.08, 24.20]


# ----------------------------------------------------------- teto do 1º ano

@pytest.mark.decisao("D01", "D07", "D21")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("t", TEMPORADAS)
def test_first_year_cap_estabelecidas(contrato, cat, t):
    centavos(contrato("first_year_cap")(cat, 4 if cat == "B" else 8, t),
             o.teto_primeiro_ano_aceitos(cat, 4 if cat == "B" else 8, t), f"first_year_cap({cat},·,{t})")


@pytest.mark.decisao("D01", "D07", "D21")
@pytest.mark.parametrize("t", TEMPORADAS)
def test_first_year_cap_estreante_bronze(contrato, t):
    """25 + 2 mi × I(t) no 1º ano (27 mi em t=1)."""
    centavos(contrato("first_year_cap")("B", 0, t), o.teto_primeiro_ano_aceitos("B", 0, t),
             f"first_year_cap(B,0,{t})")


@pytest.mark.decisao("D07")
def test_first_year_cap_exemplo_d07_t15(contrato):
    """ECO-003-D07, T15: teto normal Bronze 37,82 mi; estreante 40,84 mi (±0,01 por
    arredondamento do texto do registro)."""
    f = contrato("first_year_cap")
    assert abs(f("B", 3, 15) / o.MI - 37.82) <= 0.01
    assert abs(f("B", 0, 15) / o.MI - 40.84) <= 0.01


@pytest.mark.decisao("D01")
def test_first_year_cap_t1_nominal(contrato):
    f = contrato("first_year_cap")
    assert [f("B", 0, 1), f("B", 1, 1), f("S", 1, 1), f("G", 6, 1)] == \
        [2_700_000_000, 2_500_000_000, 7_500_000_000, 20_000_000_000]
