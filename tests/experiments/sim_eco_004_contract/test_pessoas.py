"""D13, D15, D16, D17, D20 — valor de mercado, salário, aceitação,
aposentadoria e fadiga."""

from __future__ import annotations

import numpy as np
import pytest

import oraculo as o
from auxiliares import eh_inteiro, real
from convencoes import (AREAS_ENGENHEIRO, ATRIBUTOS_FUNCAO, FUNCOES_NAO_PILOTO, KIND_FUNCIONARIO,
                        KIND_PILOTO, STATUS_CONTRATO_VIGENTE, STATUS_RESERVA, STATUS_SEM_CONTRATO,
                        STATUS_TITULAR)


def _iguais(funcao, x):
    return {a: x for a in ATRIBUTOS_FUNCAO[funcao]}


# ----------------------------------------------------------- D13/D15 valor

@pytest.mark.decisao("D13", "D15")
@pytest.mark.parametrize("funcao", list(ATRIBUTOS_FUNCAO))
@pytest.mark.parametrize("x", [12.5, 40.0, 77.3])
def test_market_value_atributos_iguais(contrato, funcao, x):
    """Com todos os atributos da função (D13) iguais a x, qualquer média ponderada
    normalizada vale x (idade 30, sem bônus de juventude)."""
    real(contrato("market_value")(funcao, _iguais(funcao, x), 30, 99.0), x, f"{funcao}", rel=1e-9)


@pytest.mark.decisao("D15")
def test_market_value_engenheiro_pesos(contrato):
    """0,4·melhor área + 0,2·segunda + 0,4·média(inovação, precisão, produtividade)."""
    attrs = dict(zip(AREAS_ENGENHEIRO, (30, 80, 55, 20, 64, 10, 41)))
    attrs.update(inovacao=70, precisao=50, produtividade=60)
    esperado = 0.4 * 80 + 0.2 * 64 + 0.4 * 60
    assert esperado == pytest.approx(o.valor_mercado("engenheiro_projeto", attrs, 30, 0, AREAS_ENGENHEIRO))
    real(contrato("market_value")("engenheiro_projeto", attrs, 30, 0.0), esperado, "engenheiro")


@pytest.mark.decisao("D15")
def test_market_value_piloto_pesos(contrato):
    """velocidade 0,20; classificação 0,12; consistência 0,12; 13 demais 0,56."""
    attrs = _iguais("piloto", 50.0)
    attrs.update(velocidade=90.0, classificacao=70.0, consistencia=30.0)
    esperado = 0.20 * 90 + 0.12 * 70 + 0.12 * 30 + 0.56 * 50
    real(contrato("market_value")("piloto", attrs, 28, 0.0), esperado, "piloto")
    attrs["reflexos"] = 50.0 + 13.0  # um dos 13 demais: peso 0,56/13
    real(contrato("market_value")("piloto", attrs, 28, 0.0), esperado + 0.56, "piloto, reflexos+13")


@pytest.mark.decisao("D15")
@pytest.mark.parametrize("idade,bonus", [(18, True), (23, True), (24, False), (30, False)])
def test_market_value_bonus_ate_23(contrato, idade, bonus):
    """≤23 anos: + 0,25 × (potencial estimado − atual)."""
    attrs = _iguais("mecanico", 40.0)
    esperado = 40.0 + (0.25 * (80.0 - 40.0) if bonus else 0.0)
    real(contrato("market_value")("mecanico", attrs, idade, 80.0), esperado, f"idade {idade}")


@pytest.mark.decisao("D15")
@pytest.mark.parametrize("x,y", [(45, 10), (60, 25), (70, 60), (80, 150), (90, 350), (0, 6)])
def test_salary_reference_piloto_pontos(contrato, x, y):
    """Pilotos 0→6, 45→10, 60→25, 70→60, 80→150, 90+→350 mil; testado por razão
    com o valor em 60 (25 mil), independente da unidade de período."""
    f = contrato("salary_reference")
    v, ref60 = f("piloto", float(x), 1), f("piloto", 60.0, 1)
    assert eh_inteiro(v) and eh_inteiro(ref60)
    assert abs(v * 25 - ref60 * y) <= 25 + y, (v, ref60)  # até 1 centavo de arredondamento em cada


@pytest.mark.decisao("D15")
def test_salary_reference_piloto_valores_absolutos_t1(contrato):
    """Leitura do §3.3 como mil US$/mês (GDD: salário mensal) em centavos."""
    f = contrato("salary_reference")
    assert [f("piloto", v, 1) for v in (45.0, 60.0, 90.0)] == [10 * o.MIL, 25 * o.MIL, 350 * o.MIL]


@pytest.mark.decisao("D15")
@pytest.mark.parametrize("x", [52.5, 65.0, 75.0, 85.0])
def test_salary_reference_piloto_interpolacao_linear(contrato, x):
    f = contrato("salary_reference")
    esperado = o.interp(o.PONTOS_SALARIO_PILOTO, x) / 25 * f("piloto", 60.0, 1)
    assert abs(f("piloto", x, 1) - esperado) <= 2


@pytest.mark.decisao("D15")
@pytest.mark.parametrize("x", [95.0, 100.0])
def test_salary_reference_piloto_teto_90(contrato, x):
    f = contrato("salary_reference")
    assert f("piloto", x, 1) == f("piloto", 90.0, 1)


@pytest.mark.decisao("D15")
@pytest.mark.parametrize("funcao", FUNCOES_NAO_PILOTO)
def test_salary_reference_funcionario_forma(contrato, funcao):
    """0→70% do inicial, 30→inicial, 60→intermediário, 90+→especialista, linear.
    Sem os valores do GDD, testa-se pela forma: razões abaixo de 30, ponto médio
    30–60 e 60–90, monotonia e patamar acima de 90."""
    f = contrato("salary_reference")
    s = {x: f(funcao, float(x), 1) for x in (0, 15, 30, 45, 60, 75, 90, 100)}
    assert all(eh_inteiro(v) for v in s.values())
    assert abs(s[0] - 0.7 * s[30]) <= 1
    assert abs(s[15] - 0.85 * s[30]) <= 1
    assert abs(s[45] - (s[30] + s[60]) / 2) <= 1
    assert abs(s[75] - (s[60] + s[90]) / 2) <= 1
    assert s[0] < s[30] <= s[60] <= s[90] == s[100]


@pytest.mark.decisao("D15", "D21")
@pytest.mark.parametrize("funcao,x", [("piloto", 60.0), ("piloto", 80.0), ("mecanico", 30.0),
                                       ("engenheiro_projeto", 75.0)])
@pytest.mark.parametrize("t", [2, 15])
def test_salary_reference_inflacao(contrato, funcao, x, t):
    f = contrato("salary_reference")
    base = f(funcao, x, 1)
    assert abs(f(funcao, x, t) - float(base) * float(o.fator_inflacao(t))) <= 1


# ------------------------------------------------------------- D16 aceitação

@pytest.mark.decisao("D16")
def test_offer_score_neutra(contrato):
    """Oferta = referência, reputação 10, duração preferida → 0,95."""
    real(contrato("offer_score")(100, 100, 10, 2, 25, False), 0.95, "neutra", rel=1e-12)


@pytest.mark.decisao("D16")
@pytest.mark.parametrize("idade,preferida", [(20, 2), (27, 2), (28, 3), (33, 3), (34, 5), (40, 5)])
@pytest.mark.parametrize("anos", [1, 2, 3, 5])
def test_offer_score_duracao_por_idade(contrato, idade, preferida, anos):
    esperado = o.nota_oferta(120, 100, 60, anos, idade, False)
    assert o.duracao_preferida(idade) == preferida
    real(contrato("offer_score")(120, 100, 60, anos, idade, False), esperado, f"idade {idade} anos {anos}")


@pytest.mark.decisao("D16")
@pytest.mark.parametrize("oferta,ref,R,anos,idade,reserva,ruido", [
    (80, 100, 0, 2, 22, False, 1.0), (150, 100, 100, 3, 30, False, 1.0),
    (100, 100, 50, 3, 30, True, 1.0), (130, 100, 40, 1, 36, True, 1.03), (90, 100, 70, 2, 26, False, 0.97),
])
def test_offer_score_geral(contrato, oferta, ref, R, anos, idade, reserva, ruido):
    real(contrato("offer_score")(oferta, ref, R, anos, idade, reserva, ruido),
         o.nota_oferta(oferta, ref, R, anos, idade, reserva, ruido), "offer_score")


@pytest.mark.decisao("D16")
def test_offer_score_ruido_padrao_1(contrato):
    f = contrato("offer_score")
    assert f(110, 100, 30, 2, 25, False) == pytest.approx(f(110, 100, 30, 2, 25, False, 1.0), rel=1e-15)


@pytest.mark.decisao("D16")
@pytest.mark.parametrize("nota,esperado", [(o.LIMIAR_LIVRE + 1e-9, True), (o.LIMIAR_LIVRE - 1e-9, False),
                                           (0.95, True), (0.5, False)])
def test_accepts_livre(contrato, nota, esperado):
    """Livre aceita se nota ≥ 0,85 × 0,95 = 0,8075."""
    assert bool(contrato("accepts")(nota, None)) is esperado


@pytest.mark.decisao("D16")
@pytest.mark.parametrize("nova,atual,esperado", [(1.1 + 1e-9, 1.0, True), (1.1 - 1e-9, 1.0, False),
                                                 (0.9, 0.8, True), (0.87, 0.8, False)])
def test_accepts_empregado(contrato, nova, atual, esperado):
    """Empregado muda se nova nota ≥ 1,10 × nota atual (0,88 para atual 0,8)."""
    assert bool(contrato("accepts")(nova, atual)) is esperado


# ------------------------------------------------------- D17 aposentadoria

@pytest.mark.decisao("D17")
@pytest.mark.parametrize("idade,p", [(30, 0.0), (33, 0.0), (34, 0.0), (35, 0.10), (36, 0.20),
                                     (40, 0.60), (42, 0.80), (43, 0.85), (50, 0.85)])
def test_retirement_prob_piloto_titular(contrato, idade, p):
    real(contrato("retirement_prob")(KIND_PILOTO, idade, STATUS_TITULAR, False), p, f"idade {idade}",
         abs_=1e-12)


@pytest.mark.decisao("D17")
@pytest.mark.parametrize("status,top5,idade", [(STATUS_RESERVA, False, 35), (STATUS_SEM_CONTRATO, False, 38),
                                               (STATUS_TITULAR, True, 37), (STATUS_RESERVA, True, 40),
                                               (STATUS_SEM_CONTRATO, True, 43)])
def test_retirement_prob_piloto_multiplicadores(contrato, status, top5, idade):
    """×1,3 reserva/sem contrato; ×0,8 top 5; min(0,85) antes dos multiplicadores."""
    esperado = o.prob_aposentadoria_piloto(idade, status, top5)
    real(contrato("retirement_prob")(KIND_PILOTO, idade, status, top5), esperado, f"{status}/{top5}/{idade}")


@pytest.mark.decisao("D17")
@pytest.mark.parametrize("status,top5,idade,p", [
    (STATUS_RESERVA, False, 41, 0.7 * 1.3),        # 0,91: abaixo do teto
    (STATUS_RESERVA, False, 42, 1.0),              # 0,8 × 1,3 = 1,04 → 1
    (STATUS_SEM_CONTRATO, False, 42, 1.0),
    (STATUS_RESERVA, False, 43, 1.0),              # 0,85 × 1,3 = 1,105 → 1
    (STATUS_SEM_CONTRATO, False, 60, 1.0),
    (STATUS_RESERVA, True, 42, 0.8 * 1.3 * 0.8),   # 0,832: o top 5 traz de volta para baixo de 1
    (STATUS_RESERVA, True, 43, 0.85 * 1.3 * 0.8),  # 0,884: o teto de 0,85 vale para a base
    (STATUS_TITULAR, False, 43, 0.85),
])
def test_retirement_prob_piloto_satura_em_1_rev12(contrato, status, top5, idade, p):
    """Rev. 1.2 (D17): p = min(1; min(0,85; 0,10·(idade−34)) × 1,3 × 0,8). Fronteira
    da saturação para reserva/sem contrato entre 41 (0,91) e 42 anos (1,04 → 1)."""
    assert o.prob_aposentadoria_piloto(idade, status, top5) == pytest.approx(p)
    real(contrato("retirement_prob")(KIND_PILOTO, idade, status, top5), p, f"{status}/{top5}/{idade}",
         abs_=1e-12)


@pytest.mark.decisao("D17", "D26")
def test_retirement_prob_sempre_em_0_1(contrato):
    """Saturação geral (§0 rev. 1.2): toda probabilidade em [0, 1], para todas as
    combinações válidas de idade, status e top 5."""
    f = contrato("retirement_prob")
    fora = []
    for idade in range(16, 81):
        for status in (STATUS_TITULAR, STATUS_RESERVA, STATUS_SEM_CONTRATO, STATUS_CONTRATO_VIGENTE):
            for top5 in (False, True):
                for kind in (KIND_PILOTO, KIND_FUNCIONARIO):
                    v = float(f(kind, idade, status, top5))
                    if not 0.0 <= v <= 1.0:
                        fora.append((kind, idade, status, top5, v))
    assert not fora, fora[:10]


@pytest.mark.decisao("D15", "D26")
def test_market_value_em_0_100(contrato):
    """Saturação geral (§0 rev. 1.2): com atributos e potencial em [0, 100], o valor
    de mercado (média ponderada + bônus de juventude) fica em [0, 100]."""
    from conftest import gerador
    rng = gerador(1717)
    f = contrato("market_value")
    for funcao in ATRIBUTOS_FUNCAO:
        for _ in range(60):
            attrs = {a: float(np.round(rng.uniform(0, 100), 1)) for a in ATRIBUTOS_FUNCAO[funcao]}
            for idade, pot in ((18, 100.0), (18, 0.0), (23, 100.0), (30, 50.0)):
                v = float(f(funcao, attrs, idade, pot))
                assert 0.0 <= v <= 100.0, (funcao, idade, pot, v)


@pytest.mark.decisao("D17")
@pytest.mark.parametrize("idade,p", [(35, 0.0), (39, 0.0), (40, 0.60), (41, 0.70), (45, 0.85)])
def test_retirement_prob_piloto_contrato_vigente(contrato, idade, p):
    """Com contrato em vigor cumpre até o fim, salvo idade ≥ 40."""
    real(contrato("retirement_prob")(KIND_PILOTO, idade, STATUS_CONTRATO_VIGENTE, False), p,
         f"vigente {idade}", abs_=1e-12)


@pytest.mark.decisao("D17")
@pytest.mark.parametrize("idade,p", [(45, 0.0), (59, 0.0), (60, 0.15), (61, 0.30), (64, 0.75), (65, 0.9),
                                     (71, 0.9), (72, 1.0), (75, 1.0)])
def test_retirement_prob_funcionario(contrato, idade, p):
    real(contrato("retirement_prob")(KIND_FUNCIONARIO, idade, STATUS_TITULAR, False), p, f"idade {idade}",
         abs_=1e-12)


# ------------------------------------------------------------- D20 fadiga

@pytest.mark.decisao("D20")
@pytest.mark.parametrize("res", [0.0, 50.0, 100.0])
@pytest.mark.parametrize("clima", ["normal", "calor", "chuva"])
@pytest.mark.parametrize("agr", [1, 2, 3, 4, 5])
def test_fatigue_per_minute(contrato, res, clima, agr):
    real(contrato("fatigue_per_minute")(res, clima, agr), o.fadiga_minuto(res, clima, agr),
         f"fadiga({res},{clima},{agr})")


@pytest.mark.decisao("D20")
def test_fatigue_per_minute_valores_de_referencia(contrato):
    f = contrato("fatigue_per_minute")
    real(f(50.0, "normal", 3), 0.5, "0,5×(1,25−0,25)")
    real(f(100.0, "calor", 5), 0.5 * 0.75 * 1.2 * 1.3, "calor, agressividade 5")
    real(f(0.0, "chuva", 1), 0.5 * 1.25 * 1.2 * 0.8, "chuva, agressividade 1")
