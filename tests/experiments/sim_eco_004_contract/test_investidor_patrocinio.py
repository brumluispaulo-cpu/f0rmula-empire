"""D06, D24, D22 — redutor do investidor, liquidação, patrocínios."""

from __future__ import annotations

import pytest

import oraculo as o
from auxiliares import centavos, eh_inteiro

TETO_B = 25 * o.MI


def _pct_do_teto(centesimos_pct: int, teto: int = TETO_B) -> int:
    """Caixa livre = centesimos_pct/10000 do teto (ex.: 2501 → 25,01%)."""
    return teto * centesimos_pct // 10_000


# ------------------------------------------------------------- D06 redutor

@pytest.mark.decisao("D06")
@pytest.mark.parametrize("centesimos,esperado", [
    (0, 100), (2500, 100), (2501, 90), (5000, 90), (5001, 75), (10000, 75),
    (10001, 50), (15000, 50), (15001, 25), (20000, 25), (20001, 10), (50000, 10),
])
def test_reducer_pct_fronteiras_renovacao(contrato, centesimos, esperado):
    """Renovação (first_contract=False): todo o caixa livre conta. Fronteiras
    25,00/25,01%, 50,00/50,01% etc. (faixas fechadas à direita)."""
    livre = _pct_do_teto(centesimos)
    r = contrato("reducer_pct")(livre, TETO_B, False, 700_000_000)
    assert eh_inteiro(r), f"reducer_pct deve devolver inteiro, veio {r!r}"
    assert r == esperado == o.redutor_pct(livre, TETO_B, False, 700_000_000)


@pytest.mark.decisao("D06")
@pytest.mark.parametrize("cat,capital", [("B", 700_000_000), ("B", 200_000_000), ("S", 600_000_000),
                                          ("G", 1_600_000_000)])
@pytest.mark.parametrize("acima_pct_centesimos,esperado", [(2500, 100), (2501, 90), (6000, 75)])
def test_reducer_pct_primeiro_contrato_desconsidera_abertura(contrato, cat, capital,
                                                              acima_pct_centesimos, esperado):
    """1º contrato: o redutor usa caixa livre − min(caixa livre, D05+D01)."""
    teto = o.TETO_NORMAL[cat]
    livre = capital + _pct_do_teto(acima_pct_centesimos, teto)
    assert contrato("reducer_pct")(livre, teto, True, capital) == esperado
    # o mesmo caixa numa renovação conta inteiro e cai de faixa
    assert contrato("reducer_pct")(livre, teto, False, capital) == o.redutor_pct(livre, teto, False, capital)


@pytest.mark.decisao("D06")
def test_reducer_pct_estreante_exemplo_registro(contrato):
    """ECO-003-D06: estreante Bronze com ~6,65 mi livres teria redutor 90% sem a
    D06; no 1º contrato, desconsiderados 7,0 mi, fica 100%."""
    f = contrato("reducer_pct")
    assert f(665_000_000, TETO_B, False, 700_000_000) == 90
    assert f(665_000_000, TETO_B, True, 700_000_000) == 100


@pytest.mark.decisao("D06")
def test_reducer_pct_caixa_menor_que_capital(contrato):
    """min(caixa livre, capital): caixa livre abaixo do capital zera o efetivo."""
    f = contrato("reducer_pct")
    assert f(100_000_000, TETO_B, True, 700_000_000) == 100
    assert f(0, TETO_B, True, 700_000_000) == 100


# ------------------------------------------------------------ D24 liquidação

ESCADA = [(1, -5), (2, -10), (3, -20), (4, -30), (5, -40), (6, -50), (7, -60), (8, -65), (9, -65), (15, -65)]


@pytest.mark.decisao("D24")
@pytest.mark.parametrize("abaixo,pct", ESCADA)
def test_investor_settlement_multa(contrato, abaixo, pct):
    anual = 12 * o.MI
    meta = 4
    v = contrato("investor_settlement")(anual, meta, meta + abaixo)
    centavos(v, anual * pct // 100, f"multa {abaixo} posição(ões) abaixo")


@pytest.mark.decisao("D24")
@pytest.mark.parametrize("acima,pct", [(0, 0), (1, 5), (2, 10), (4, 20), (5, 25), (6, 25), (9, 25)])
def test_investor_settlement_bonus(contrato, acima, pct):
    anual = 12 * o.MI
    meta = 10
    centavos(contrato("investor_settlement")(anual, meta, meta - acima), anual * pct // 100,
             f"bônus {acima} posição(ões) acima")


@pytest.mark.decisao("D24", "D21")
@pytest.mark.parametrize("anual,meta,pos,esperado", [
    (30, 5, 6, -2),    # 5% de 30 = 1,5 → 2 (par)
    (50, 5, 6, -2),    # 5% de 50 = 2,5 → 2 (par)
    (70, 5, 6, -4),    # 3,5 → 4
    (10, 5, 4, 0),     # bônus 5% de 10 = 0,5 → 0
    (30, 5, 4, 2),     # 1,5 → 2
    (1_000_001, 1, 9, -650_001),  # 65% de 1.000.001 = 650.000,65 → 650.001
])
def test_investor_settlement_arredondamento_bancario(contrato, anual, meta, pos, esperado):
    assert o.liquidacao_investidor(anual, meta, pos) == esperado
    centavos(contrato("investor_settlement")(anual, meta, pos), esperado, f"settlement({anual},{meta},{pos})")


# ------------------------------------------------------------ D22 patrocínio

def _cronograma(contrato, cat, valor):
    r = tuple(contrato("sponsor_schedule")(cat, valor))
    assert len(r) == 3, f"sponsor_schedule deve devolver (sign, 48 cotas, final): {r!r}"
    sign, cotas, final = r
    cotas = list(cotas)
    assert len(cotas) == 48, f"{cat} {valor}: {len(cotas)} cotas (DIV-03: 24 GPs × 2 carros)"
    for i, x in enumerate([sign, *cotas, final]):
        assert eh_inteiro(x), f"{cat} {valor}: valor {i} não é centavo inteiro: {x!r}"
    return int(sign), [int(x) for x in cotas], int(final)


@pytest.mark.decisao("D22")
@pytest.mark.parametrize("cat,sign,cota,final", [
    ("B", 108_000_000, 2_000_000, 36_000_000),
    ("S", 84_000_000, 2_500_000, 36_000_000),
    ("G", 60_000_000, 3_000_000, 36_000_000),
])
def test_sponsor_schedule_divisao_exata(contrato, cat, sign, cota, final):
    """2,4 mi: B 45/40/15, S 35/50/15, G 25/60/15; parcela de GP dividida em 48
    cotas iguais (24 GPs × 2 carros, DIV-03 rev. 1.3); soma = valor."""
    v = 240_000_000
    r = _cronograma(contrato, cat, v)
    assert r == o.cronograma_patrocinio(cat, v) == (sign, [cota] * 48, final), r
    assert r[0] + sum(r[1]) + r[2] == v


@pytest.mark.decisao("D22", "D21")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("valor", [123_456_789, 100_000_001, 99_999_999, 240_000_047, 1_000, 47, 0])
def test_sponsor_schedule_cotas_e_soma_exata_DIV03(contrato, cat, valor):
    """DIV-03: sign = arred(V·s); final = arred(V·f); gp_total = V − sign − final;
    cota = floor(gp_total/48) e as primeiras gp_total − 48·floor cotas recebem
    +1 centavo, em ordem de calendário (GP1 carro 1, GP1 carro 2, …). Soma = V
    exatamente. Inclui resto 0 e 47 e gp_total < 48 (cotas de 0 e 1 centavo)."""
    esperado = o.cronograma_patrocinio(cat, valor)
    r = _cronograma(contrato, cat, valor)
    assert r[0] + sum(r[1]) + r[2] == valor, "a soma das parcelas deve ser exatamente o valor"
    centavos(r[0], esperado[0], f"{cat} {valor} assinatura")
    centavos(r[2], esperado[2], f"{cat} {valor} final")
    assert r[1] == esperado[1], f"{cat} {valor}: cotas {r[1]} ≠ {esperado[1]}"


@pytest.mark.decisao("D22")
def test_sponsor_schedule_fronteira_do_resto_DIV03(contrato):
    """B, V = 1.000: sign 450, final 150, gp_total 400 = 48·8 + 16 → 16 cotas de 9
    e 32 de 8. V = 1.001: sign 450 (450,45), final 150 (150,15), gp_total 401 → 17
    cotas de 9. O centavo extra vai para as primeiras cotas do calendário."""
    assert _cronograma(contrato, "B", 1_000) == (450, [9] * 16 + [8] * 32, 150)
    assert _cronograma(contrato, "B", 1_001) == (450, [9] * 17 + [8] * 31, 150)


@pytest.mark.decisao("D22")
@pytest.mark.parametrize("abaixo,fator", [(1, 80), (2, 60), (3, 40), (4, 20), (5, 0), (8, 0)])
def test_sponsor_final_abaixo_da_meta(contrato, abaixo, fator):
    base = 36_000_000
    centavos(contrato("sponsor_final")(base, 6, 6 + abaixo), base * fator // 100, f"{abaixo} abaixo")


@pytest.mark.decisao("D22")
@pytest.mark.parametrize("acima,fator", [(0, 100), (1, 105), (3, 115), (5, 125), (7, 125)])
def test_sponsor_final_acima_da_meta(contrato, acima, fator):
    base = 36_000_000
    centavos(contrato("sponsor_final")(base, 12, 12 - acima), base * fator // 100, f"{acima} acima")


@pytest.mark.decisao("D22", "D21")
@pytest.mark.parametrize("base,meta,pos,esperado", [(10, 5, 6, 8), (30, 5, 4, 32), (50, 3, 3, 50), (7, 2, 3, 6)])
def test_sponsor_final_arredondamento(contrato, base, meta, pos, esperado):
    # 80% de 10 = 8; 105% de 30 = 31,5 → 32; 80% de 7 = 5,6 → 6
    assert o.parcela_final_patrocinio(base, meta, pos) == esperado
    centavos(contrato("sponsor_final")(base, meta, pos), esperado, "sponsor_final")
