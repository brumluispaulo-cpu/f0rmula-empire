"""D23, D25, D30 (projetos) e D04, D12, D29, D32 (peças, pneus)."""

from __future__ import annotations

import pytest

import oraculo as o
from auxiliares import centavos, eh_inteiro, real


# ----------------------------------------------------------------- D30

@pytest.mark.decisao("D30")
@pytest.mark.parametrize("E,M,K,mod,V", [
    (0.5, 0.5, 0.4, "normal", 0.5), (1.0, 1.0, 1.0, "prolongado", 1.0), (0.0, 0.0, 0.0, "rapido", 0.0),
    (0.72, 0.61, 0.2, "rapido", 0.13), (0.33, 0.9, 0.85, "prolongado", 0.99),
])
def test_project_quality(contrato, E, M, K, mod, V):
    real(contrato("project_quality")(E, M, K, mod, V), o.qualidade_projeto(E, M, K, mod, V), "Q")


@pytest.mark.decisao("D30")
def test_project_quality_extremos_e_modalidade(contrato):
    f = contrato("project_quality")
    real(f(1.0, 1.0, 1.0, "prolongado", 1.0), 1.0, "Q máximo")
    real(f(0.0, 0.0, 0.0, "rapido", 0.0), 0.06, "Q mínimo (0,10×0,6)")
    real(f(0.5, 0.5, 0.5, "normal", 0.5) - f(0.5, 0.5, 0.5, "rapido", 0.5), 0.02, "Mod normal − rápido")


@pytest.mark.decisao("D30")
@pytest.mark.parametrize("Q,pts,lim,atual", [(0.8, 50, 80.0, 50.0), (0.5, 100, 500.0, 450.0),
                                             (1.0, 30, 90.0, 90.0), (0.37, 75, 85.0, 61.2)])
def test_project_gain_sentido_mais(contrato, Q, pts, lim, atual):
    """Δa = Q × p/100 × 0,25 × (limite − atual)."""
    real(contrato("project_gain")(Q, pts, lim, atual, "+"), o.ganho_projeto(Q, pts, lim, atual), "Δ+")


@pytest.mark.decisao("D30")
@pytest.mark.parametrize("Q,pts,lim,atual", [(0.8, 50, 20.0, 50.0), (0.6, 40, 7.2, 8.0), (0.9, 100, 60.0, 90.0)])
def test_project_gain_sentido_menos(contrato, Q, pts, lim, atual):
    """Menor é melhor: distância até o mínimo. Compara-se a magnitude (o sinal do
    retorno não é fixado pelo §7; ambiguidade A-07)."""
    v = contrato("project_gain")(Q, pts, lim, atual, "-")
    real(abs(float(v)), o.ganho_projeto(Q, pts, lim, atual), "|Δ−|")


@pytest.mark.decisao("D30")
def test_project_gain_fator_F_parametrizavel(contrato):
    f = contrato("project_gain")
    real(f(0.8, 50, 80.0, 50.0, "+", F=0.40), 0.8 * 0.5 * 0.40 * 30, "F=0,40")
    real(f(0.8, 50, 80.0, 50.0, "+"), 0.8 * 0.5 * 0.25 * 30, "F padrão 0,25")


# ----------------------------------------------------------------- D25

@pytest.mark.decisao("D25")
@pytest.mark.parametrize("m,prec,nivel,tipo", [
    (0.40, 50, 1, "sc"), (0.40, 0, 0, "sc"), (0.40, 100, 5, "sc"), (0.40, 100, 20, "sc"),
    (0.40, 50, 3, "tunel"), (0.40, 100, 10, "tunel"), (0.40, 20, 2, "pista"), (0.40, 80, 4, "pista"),
    (0.06, 90, 5, "sc"), (0.05, 50, 1, "tunel"),
])
def test_test_margin(contrato, m, prec, nivel, tipo):
    """r = 0,25 + 0,25·prec/100 + 0,01·nível ≤ 0,60; túnel ×1,5 sem limite adicional
    (rev. 1.1); pista ×1,2; m' = max(0,05; m(1−r)). Casos de pista com r ≤ 0,5 (sem teto definido acima;
    ambiguidade A-08)."""
    if tipo == "pista":
        assert 0.25 + 0.25 * prec / 100 + 0.01 * nivel <= 0.5
    real(contrato("test_margin")(m, prec, nivel, tipo), o.margem_apos_teste(m, prec, nivel, tipo), "margem")


@pytest.mark.decisao("D25")
def test_test_margin_limites(contrato):
    f = contrato("test_margin")
    real(f(0.40, 100, 50, "sc"), 0.40 * 0.40, "r limitado a 0,60")
    real(f(0.40, 100, 50, "tunel"), 0.05, "túnel r = 0,90 → 0,04, piso ±5%")
    real(f(0.40, 0, 0, "sc"), 0.30, "r mínimo 0,25")
    real(f(0.05, 100, 10, "tunel"), 0.05, "piso ±5%")


@pytest.mark.decisao("D25")
@pytest.mark.parametrize("m,prec,nivel,r", [
    (0.80, 100, 10, 0.90),  # r base 0,60 → túnel 0,90 (com o teto antigo de 0,75 daria 0,20)
    (0.80, 100, 5, 0.825),  # r base 0,55 → 0,825 (teto antigo daria 0,75)
    (0.40, 50, 5, 0.6375),  # r base 0,425 → 0,6375 (abaixo do teto antigo: mesmo valor nas duas revisões)
])
def test_test_margin_tunel_sem_teto_rev11(contrato, m, prec, nivel, r):
    """Rev. 1.1 (harmonização com a D25): túnel r × 1,5 sem limite de 0,75."""
    esperado = m * (1 - r)
    assert esperado > 0.05
    assert esperado == pytest.approx(o.margem_apos_teste(m, prec, nivel, "tunel"))
    real(contrato("test_margin")(m, prec, nivel, "tunel"), esperado, f"túnel r={r}")


@pytest.mark.decisao("D25")
def test_test_margin_sequencia_converge_ao_piso(contrato):
    f = contrato("test_margin")
    m = 0.40
    for _ in range(20):
        m = f(m, 60, 3, "sc")
    real(m, 0.05, "piso após muitos testes")


# ----------------------------------------------------------------- D23

@pytest.mark.decisao("D30", "D26")
@pytest.mark.parametrize("sentido", ["+", "-"])
def test_project_gain_nunca_ultrapassa_o_limite(contrato, sentido):
    """Saturação geral (§0 rev. 1.2): com entradas válidas (Q ≤ 1, pontos ≤ 100,
    F ≤ 1) o ganho não leva o atributo além do limite regulamentar."""
    f = contrato("project_gain")
    for Q in (0.0, 0.5, 1.0):
        for pts in (0, 50, 100):
            for F in (0.25, 1.0):
                lim, atual = (80.0, 79.0) if sentido == "+" else (20.0, 21.0)
                d = abs(float(f(Q, pts, lim, atual, sentido, F=F)))
                assert d <= abs(lim - atual) + 1e-12, (Q, pts, F, d)


@pytest.mark.decisao("D23", "D26")
def test_knowledge_after_regulation_em_0_100(contrato):
    f = contrato("knowledge_after_regulation")
    for K in [x / 2 for x in range(0, 201)]:
        assert 0.0 <= float(f(K)) <= 100.0, K


@pytest.mark.decisao("D23")
@pytest.mark.parametrize("K,esperado", [(0, 0), (20, 20), (30, 30), (31, 30.85), (40, 38.5), (70, 64.0),
                                        (100, 89.5)])
def test_knowledge_after_regulation(contrato, K, esperado):
    real(contrato("knowledge_after_regulation")(float(K)), esperado, f"K={K}", abs_=1e-9)


@pytest.mark.decisao("D23")
@pytest.mark.parametrize("K,xp", [(0, 20), (20, 20), (39, 20), (40, 40), (59, 40), (60, 60), (79, 60),
                                  (80, 100), (89, 100), (90, 150), (99, 150)])
def test_xp_needed_faixas(contrato, K, xp):
    v = contrato("xp_needed")(K)
    assert eh_inteiro(v) and v == xp == o.xp_necessario(K)


# ----------------------------------------------------------------- D29

@pytest.mark.decisao("D29")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("base,dur", [(3000.0, 50.0), (3000.0, 55.0), (12000.0, 75.0), (800.0, 0.0)])
def test_theoretical_life(contrato, cat, base, dur):
    real(contrato("theoretical_life")(base, dur, cat), o.vida_teorica(base, dur, cat), f"vida {cat}")


@pytest.mark.decisao("D29", "D10")
def test_theoretical_life_faixa_da_abertura(contrato):
    """ECO-003-D10: durabilidade 55–75 → 1,05–1,25 × vida base (antes do fator de categoria)."""
    f = contrato("theoretical_life")
    real(f(1000.0, 55.0, "B") / 1.074, 1050.0, "dur 55")
    real(f(1000.0, 75.0, "B") / 1.074, 1250.0, "dur 75")


# ------------------------------------------------------------- D04 / D12

@pytest.mark.decisao("D04", "D12")
@pytest.mark.parametrize("cat,por_peca", [("B", 500_000), ("S", 1_000_000), ("G", 2_500_000)])
@pytest.mark.parametrize("n", [1, 2, 7])
def test_express_order_t1(contrato, cat, por_peca, n):
    """Adicional expresso US$ 5/10/25 mil por peça (t=1)."""
    centavos(contrato("express_order")(cat, n, 1), n * por_peca, f"express {cat} n={n}")


@pytest.mark.decisao("D04", "D12", "D21")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("t", [2, 15])
def test_express_order_inflacao(contrato, cat, t):
    centavos(contrato("express_order")(cat, 1, t), o.corrigido(o.ADICIONAL_EXPRESSO[cat], t), f"{cat} t={t}")
    centavos(contrato("express_order")(cat, 3, t), o.adicional_expresso_aceitos(cat, 3, t), f"{cat} n=3 t={t}")


@pytest.mark.decisao("D12")
def test_express_order_sem_pecas(contrato):
    centavos(contrato("express_order")("G", 0, 4), 0, "n=0")


@pytest.mark.decisao("D12", "D21")
@pytest.mark.parametrize("preco,esperado", [(1_000_000, 500_000), (101, 50), (103, 52), (1, 0), (3, 2), (0, 0)])
def test_cancel_refund(contrato, preco, esperado):
    """50% do preço da peça, arredondamento bancário (101 → 50; 103 → 52)."""
    assert o.reembolso_cancelamento(preco) == esperado
    centavos(contrato("cancel_refund")(preco), esperado, f"cancel_refund({preco})")


# ----------------------------------------------------------------- D32

def _secos(macio, medio, duro):
    return {"macio": macio, "medio": medio, "duro": duro}


def _chuva(inter, chuva):
    return {"intermediario": inter, "chuva": chuva}


@pytest.mark.decisao("D32")
@pytest.mark.parametrize("secos,ok", [
    (_secos(2, 2, 2), False),   # 6
    (_secos(3, 2, 2), True),    # 7
    (_secos(4, 3, 3), True),    # 10
    (_secos(5, 3, 3), False),   # 11
    (_secos(7, 0, 0), False),   # sem médio/duro
    (_secos(5, 1, 1), True),
    (_secos(0, 4, 4), False),   # sem macio
    (_secos(8, 1, 1), True),    # L14: 10 com cada seco = 1
    (_secos(1, 1, 5), True),    # 7 com dois secos = 1
    (_secos(1, 0, 6), False),   # 7 sem médio
    (_secos(4, 4, 0), False),   # 8 sem duro
])
def test_tyre_purchase_secos(contrato, secos, ok):
    """L14 (rev. 1.3): dry = {macio, medio, duro}; 7 ≤ Σ ≤ 10 e cada seco ≥ 1."""
    chuva = _chuva(4, 4)
    assert o.compra_pneus_valida(secos, chuva) is ok
    assert bool(contrato("tyre_purchase_valid")(secos, chuva)) is ok


@pytest.mark.decisao("D32")
@pytest.mark.parametrize("chuva,ok", [
    (_chuva(4, 3), False),  # 7
    (_chuva(4, 4), True),   # 8
    (_chuva(5, 5), True),   # 10
    (_chuva(6, 5), False),  # 11
    (_chuva(2, 6), False),  # intermediários < 3
    (_chuva(6, 2), False),  # chuva < 3
    (_chuva(3, 5), True),
    (_chuva(5, 3), True),
    (_chuva(3, 7), True),   # L14: 10 com intermediário no mínimo
    (_chuva(7, 3), True),   # 10 com chuva no mínimo
    (_chuva(3, 8), False),  # 11
    (_chuva(8, 0), False),  # sem chuva
])
def test_tyre_purchase_chuva(contrato, chuva, ok):
    """L14: wet = {intermediario, chuva}; 8 ≤ Σ ≤ 10, cada um ≥ 3."""
    secos = _secos(3, 2, 2)
    assert o.compra_pneus_valida(secos, chuva) is ok
    assert bool(contrato("tyre_purchase_valid")(secos, chuva)) is ok
