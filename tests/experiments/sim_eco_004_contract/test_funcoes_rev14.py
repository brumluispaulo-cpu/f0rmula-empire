"""Funções acrescentadas pelo §12 da rev. 1.4 (commit 63f8857) e tabela salarial 12.1.

Convertem em testes reais as decisões que eram XFAIL até a rev. 1.3 (D08, D14,
D18, D19) e cobrem as pendências P-CCD-05 (cota por carro), P-CCD-06 (mudança de
perfil), P-CCD-07 (regulamento) e P-CCD-08 (saturação da fadiga e dos índices).
"""

from __future__ import annotations

import pytest

import oraculo as o
from auxiliares import centavos, eh_inteiro, real
from convencoes import FUNCOES_NAO_PILOTO, INSTALACOES, PERFIS


def _minimas(cat):
    return {k: o.INSTALACOES_MINIMAS[cat] for k in o.BASICAS}


# ----------------------------------------------------------- 12.1 salários (D15)

@pytest.mark.decisao("D15")
@pytest.mark.parametrize("funcao", FUNCOES_NAO_PILOTO)
@pytest.mark.parametrize("x", [0, 15, 30, 37, 45, 60, 75, 90, 100])
def test_salary_reference_funcionario_tabela_12_1(contrato, funcao, x):
    """Tabela 12.1 (USD/mês, temporada 1), em centavos: 0→70% do inicial,
    30→inicial, 60→intermediário, 90+→especialista, linear."""
    centavos(contrato("salary_reference")(funcao, float(x), 1), o.salario_funcionario(funcao, x),
             f"{funcao} valor {x}")


@pytest.mark.decisao("D15", "D21")
@pytest.mark.parametrize("funcao,x", [("engenheiro_corrida", 60), ("administrativo", 45), ("comercial", 0)])
@pytest.mark.parametrize("t", [2, 15])
def test_salary_reference_funcionario_tabela_12_1_inflacao(contrato, funcao, x, t):
    centavos(contrato("salary_reference")(funcao, float(x), t), o.salario_funcionario(funcao, x, t),
             f"{funcao} valor {x} t={t}")


# ------------------------------------------------- opening_balance (D05/D01/D07/D08)

@pytest.mark.decisao("D08", "D05", "D01", "D07", "D21")
@pytest.mark.parametrize("t", [1, 2, 15])
def test_opening_balance_estreante_paga_dia_1(contrato, t):
    """Idade 0 (Bronze): day1_payment = 1,4 mi × I(t), já descontado de cash;
    debt = 0 e stock_units = 0. Patrimônio = custo acumulado das instalações
    mínimas = o próprio pagamento do dia 1."""
    r = contrato("opening_balance")("B", 0, _minimas("B"), t)
    caixas, dia1 = o.saldo_abertura_aceitos("B", 0, t)
    centavos(r["day1_payment"], dia1, "day1_payment")
    centavos(r["cash"], caixas, "cash (abertura − dia 1)")
    centavos(r["facility_book_value"], dia1, "facility_book_value do estreante")
    assert r["debt"] == 0 and r["stock_units"] == 0, r


@pytest.mark.decisao("D08", "D05", "D07")
@pytest.mark.parametrize("cat,idade", [("B", 1), ("B", 8), ("S", 1), ("S", 15), ("G", 6), ("G", 20)])
@pytest.mark.parametrize("t", [1, 15])
def test_opening_balance_idade_1_ou_mais_nao_paga(contrato, cat, idade, t):
    """Idade ≥ 1: instalações sem desembolso (day1_payment = 0, cash = abertura);
    patrimônio inteiro e positivo; sem dívida nem estoque."""
    niveis = _minimas(cat)
    r = contrato("opening_balance")(cat, idade, niveis, t)
    caixas, _ = o.saldo_abertura_aceitos(cat, idade, t)
    assert r["day1_payment"] == 0, r
    centavos(r["cash"], caixas, f"cash {cat}/{idade}")
    assert eh_inteiro(r["facility_book_value"]) and r["facility_book_value"] > 0, r
    assert r["debt"] == 0 and r["stock_units"] == 0, r


@pytest.mark.decisao("D08")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
def test_opening_balance_patrimonio_cresce_com_os_niveis(contrato, cat):
    """"Custo de construção acumulado": um nível a mais nunca reduz o patrimônio e,
    numa instalação nova, aumenta. Os custos por nível não estão na especificação,
    por isso só a monotonia é testada."""
    f = contrato("opening_balance")
    base = _minimas(cat)
    v0 = f(cat, 3, base, 1)["facility_book_value"]
    mais = dict(base, sede=base["sede"] + 1)
    nova = dict(base, centro_aero=1)
    assert f(cat, 3, mais, 1)["facility_book_value"] >= v0
    assert f(cat, 3, nova, 1)["facility_book_value"] > v0


@pytest.mark.decisao("D08", "D21")
@pytest.mark.parametrize("t", [2, 15])
def test_opening_balance_patrimonio_corrigido_por_inflacao(contrato, t):
    """facility_book_value = custo acumulado × I(t), arredondado uma vez (até 1
    centavo de diferença para valor(t=1) × I(t))."""
    f = contrato("opening_balance")
    niveis = dict(_minimas("G"), centro_aero=2, tunel=1)
    v1, vt = f("G", 10, niveis, 1)["facility_book_value"], f("G", 10, niveis, t)["facility_book_value"]
    assert abs(vt - float(v1) * float(o.fator_inflacao(t))) <= 1, (v1, vt)


# ------------------------------------------------------ initial_staff_counts (D18)

QUADROS = [
    {"sede": 1, "fabrica": 1, "garagem": 1, "almoxarifado": 1},
    {"sede": 3, "fabrica": 3, "garagem": 3, "almoxarifado": 3, "treinamento": 2, "centro_aero": 1},
    {"sede": 5, "fabrica": 4, "garagem": 5, "almoxarifado": 5, "treinamento": 4, "centro_aero": 3,
     "centro_potencia": 2, "centro_chassi": 1, "tunel": 2, "supercomputador": 1},
    {"sede": 7, "fabrica": 7, "garagem": 7, "almoxarifado": 5, "treinamento": 5, "centro_aero": 7,
     "centro_carroceria": 6, "centro_potencia": 7, "centro_hibrido": 5, "centro_transmissao": 4,
     "centro_chassi": 6, "centro_auxiliares": 3},
]


@pytest.mark.decisao("D18")
@pytest.mark.parametrize("cat,niveis", [("B", QUADROS[0]), ("B", QUADROS[1]), ("S", QUADROS[2]), ("G", QUADROS[3])])
def test_initial_staff_counts(contrato, cat, niveis):
    """§3.2/§12.2: sede 4/NV (½ comercial arredondando para cima, ½ administrativo),
    fábrica 3/NV técnicos, garagem 6/NV mecânicos, treinamento 2/NV (máx. 8),
    engenheiros max(2, 0,6·5·Σ níveis dos centros), 2 de corrida, 3 pilotos.
    Túnel, supercomputador e almoxarifado não entram na soma dos centros."""
    assert set(niveis) <= set(INSTALACOES)
    r = {k: v for k, v in contrato("initial_staff_counts")(cat, dict(niveis)).items() if v}
    esperado = {k: v for k, v in o.quadro_inicial(niveis).items() if v}
    assert all(eh_inteiro(v) for v in r.values()), r
    assert r == esperado, f"{r} ≠ {esperado}"


@pytest.mark.decisao("D18")
@pytest.mark.parametrize("nv,dev", [(3, 6), (4, 8), (5, 8), (7, 8)])
def test_initial_staff_counts_treinamento_maximo_8(contrato, nv, dev):
    r = contrato("initial_staff_counts")("G", dict(QUADROS[0], treinamento=nv))
    assert r.get("desenvolvimento", 0) == dev


@pytest.mark.decisao("D18")
@pytest.mark.parametrize("centros,eng", [(0, 2), (1, 3), (2, 6)])
def test_initial_staff_counts_engenheiros_minimo_2(contrato, centros, eng):
    niveis = dict(QUADROS[0], **({"centro_aero": centros} if centros else {}))
    assert contrato("initial_staff_counts")("B", niveis).get("engenheiro_projeto", 0) == eng


# -------------------------------------------------------------- market_top_up (D14)

@pytest.mark.decisao("D14")
@pytest.mark.parametrize("empregados,livres,novos", [
    (0, 0, 0), (1, 0, 1), (4, 0, 1), (5, 0, 1), (6, 0, 2), (10, 0, 2), (11, 0, 3),
    (15, 0, 3), (35, 0, 7), (36, 0, 8),       # múltiplos de 5: o teto não sobe
    (20, 3, 1), (20, 4, 0), (20, 9, 0), (100, 19, 1), (100, 20, 0),
])
def test_market_top_up(contrato, empregados, livres, novos):
    """D14: novos = max(0, ceil(0,20·empregados) − livres) por função; fronteiras
    nos múltiplos de 5 e no ponto em que os livres já bastam."""
    assert o.reposicao_mercado(empregados, livres) == novos
    r = contrato("market_top_up")({"tecnico": empregados}, {"tecnico": livres})
    assert r.get("tecnico", 0) == novos, r


@pytest.mark.decisao("D14")
def test_market_top_up_por_funcao(contrato):
    """Cada função calculada separadamente, todas as 8 da L15."""
    emp = {"engenheiro_projeto": 30, "engenheiro_corrida": 24, "tecnico": 45, "mecanico": 90,
           "comercial": 12, "administrativo": 12, "desenvolvimento": 7, "piloto": 48}
    liv = {"engenheiro_projeto": 2, "engenheiro_corrida": 5, "tecnico": 9, "mecanico": 10,
           "comercial": 0, "administrativo": 3, "desenvolvimento": 2, "piloto": 12}
    r = contrato("market_top_up")(emp, liv)
    esperado = {f: o.reposicao_mercado(emp[f], liv[f]) for f in emp}
    assert {f: r.get(f, 0) for f in emp} == esperado, r


# ------------------------------------------------------- academy_transfer_fee (D19)

@pytest.mark.decisao("D19", "D21")
@pytest.mark.parametrize("pago,taxa", [
    (0, 0), (1, 2), (3, 4), (5, 8), (7, 10),             # meio centavo: arredondamento para o par (§0)
    (1_500_000, 2_250_000), (18_000_000, 27_000_000), (15_450_001, 23_175_002),
])
def test_academy_transfer_fee(contrato, pago, taxa):
    """D19: 150% das mensalidades efetivamente pagas, arredondado uma vez,
    meio centavo para o par (1,5 → 2; 4,5 → 4; 7,5 → 8; 10,5 → 10)."""
    assert o.taxa_transferencia_academia(pago) == taxa
    centavos(contrato("academy_transfer_fee")(pago), taxa, f"taxa de {pago}")


# ---------------------------------------------------------- sponsor_gp_payment (D22)

def _cotas_distintas():
    return [1000 + i for i in range(48)]   # valores distintos revelam o índice usado


@pytest.mark.decisao("D22")
def test_sponsor_gp_payment_carros_que_largaram(contrato):
    """Soma das cotas do GP só dos carros que largaram (DIV-03); a numeração do GP
    (a partir de 0 ou de 1) não é fixada pelo §12 (A-14): a mesma numeração tem
    de valer para todos os GPs."""
    f = contrato("sponsor_gp_payment")
    cotas = _cotas_distintas()
    combinacoes = [(True, True), (True, False), (False, True), (False, False)]
    leituras = []
    for base in (0, 1):
        ok = all(f(list(cotas), gp, a, b) == o.pagamento_gp(cotas, gp, a, b, base)
                 for gp in range(1, 24) for a, b in combinacoes)
        leituras.append(ok)
    assert any(leituras), "cotas pagas não correspondem a nenhuma numeração de GP consistente"


@pytest.mark.decisao("D22")
@pytest.mark.parametrize("valor", [240_000_000, 123_456_789, 1_001])
def test_sponsor_gp_payment_temporada_completa(contrato, valor):
    """Com os dois carros largando em todos os GPs, a soma da temporada é o total
    das 48 cotas; sem largar, nada é pago."""
    f = contrato("sponsor_gp_payment")
    _, cotas, _ = o.cronograma_patrocinio("S", valor)
    for base in (0, 1):
        try:
            total = sum(f(list(cotas), gp, True, True) for gp in range(base, base + 24))
            zero = sum(f(list(cotas), gp, False, False) for gp in range(base, base + 24))
        except (IndexError, KeyError, ValueError):
            continue
        if total == sum(cotas):
            assert zero == 0
            return
    pytest.fail(f"soma da temporada ≠ {sum(cotas)} em qualquer numeração de GP")


# -------------------------------------------------------------- profile_change (D28)

@pytest.mark.decisao("D28")
@pytest.mark.parametrize("perfil", PERFIS)
@pytest.mark.parametrize("crise,rico,u,resultado", [
    (2, 0, 0.0, "conservadora"), (2, 0, 0.2999, "conservadora"), (2, 0, 0.30, None), (1, 0, 0.0, None),
    (5, 0, 0.1, "conservadora"),
    (0, 2, 0.0, "inovadora"), (0, 2, 0.1499, "inovadora"), (0, 2, 0.15, "agressiva"),
    (0, 2, 0.2999, "agressiva"), (0, 2, 0.30, None), (0, 1, 0.1, None),
    (2, 2, 0.1, "conservadora"), (2, 2, 0.2, "conservadora"), (2, 2, 0.5, None),   # crise tem precedência
    (0, 0, 0.0, None),
])
def test_profile_change(contrato, perfil, crise, rico, u, resultado):
    """D28/§12.2: crise ≥ 2 e u < 0,30 → conservadora; senão rico ≥ 2 e u < 0,30 →
    inovadora (u < 0,15) ou agressiva; senão mantém (None = mantém)."""
    esperado = resultado or perfil
    assert o.mudanca_perfil(perfil, crise, rico, u) == esperado
    assert contrato("profile_change")(perfil, crise, rico, u) == esperado


# ------------------------------------------------------ regulated_limits (D23/L10)

@pytest.mark.decisao("D23", "D30")
@pytest.mark.parametrize("cat", ["B", "S", "G"])
@pytest.mark.parametrize("n", [0, 1, 3, 4, 6, 8, 10])
def test_regulated_limits_atributos_da_L10(contrato, catalogo, cat, n):
    """Todo atributo da L10: "+" max × 1,03^n (índices ≤ 100), "−" min × 0,97^n
    (índices ≥ 0), o outro limite inalterado; igual ao catálogo pós-regulamento
    do oráculo aplicado n vezes."""
    f = contrato("regulated_limits")
    novo = o.catalogo_pos_regulamento(catalogo, o.atributos_regulamento(catalogo), cat, n)
    for comp, attr in o.atributos_regulamento(catalogo):
        entrada = catalogo["componentes"][comp][attr]
        if cat not in entrada["faixas"]:
            continue
        mn, mx = f(entrada, cat, n, True)
        fx = novo["componentes"][comp][attr]["faixas"][cat]
        real(mn, fx["min"], f"{comp}.{attr} min n={n}", rel=1e-12)
        real(mx, fx["max"], f"{comp}.{attr} max n={n}", rel=1e-12)


@pytest.mark.decisao("D23", "D30")
@pytest.mark.parametrize("cat,n,limite", [("G", 3, 90 * 1.03 ** 3), ("G", 4, 100.0), ("S", 5, 85 * 1.03 ** 5),
                                          ("S", 6, 100.0), ("B", 7, 80 * 1.03 ** 7), ("B", 8, 100.0)])
def test_regulated_limits_indice_satura_em_100(contrato, catalogo, cat, n, limite):
    """L10 prevalece sobre o [min, max] vigente (§12): fronteira da saturação."""
    entrada = catalogo["componentes"]["assoalho"]["efeito_solo"]
    mn, mx = contrato("regulated_limits")(entrada, cat, n, True)
    real(mx, limite, f"{cat} n={n}", rel=1e-12)
    assert mn == entrada["faixas"][cat]["min"]


@pytest.mark.decisao("D23", "D30")
@pytest.mark.parametrize("n", [1, 10])
def test_regulated_limits_nao_indice_sem_teto(contrato, catalogo, n):
    """motor.potencia (cv) não é índice: G 1150 × 1,03^n, sem teto de 100."""
    mn, mx = contrato("regulated_limits")(catalogo["componentes"]["motor"]["potencia"], "G", n, True)
    real(mx, 1150 * 1.03 ** n, f"potência n={n}", rel=1e-12)
    assert mn == 900


@pytest.mark.decisao("D23", "D30")
@pytest.mark.parametrize("comp,attr", [("asa_traseira", "arrasto"), ("assoalho", "eficiencia_difusor"),
                                       ("motor", "rpm_max")])
def test_regulated_limits_nao_afetado_ou_n_zero(contrato, catalogo, comp, attr):
    """affected = False (ou n = 0): limites do catálogo inalterados."""
    entrada = catalogo["componentes"][comp][attr]
    f = contrato("regulated_limits")
    for cat, fx in entrada["faixas"].items():
        assert tuple(f(entrada, cat, 5, False)) == (fx["min"], fx["max"])
        assert tuple(f(entrada, cat, 0, True)) == (fx["min"], fx["max"])


# ---------------------------------------------------------- fatigue_after_event (D20)

@pytest.mark.decisao("D20")
@pytest.mark.parametrize("minutos,res,clima,agr", [
    ([70, 15, 90], 0, "chuva", 5),       # 112,1 sem saturação → 100 (achado 1 da P-CCD-08)
    ([70, 15, 90], 26, "chuva", 5),      # 100,5 → 100
    ([70, 15, 90], 30, "chuva", 5),      # 98,7: abaixo do teto
    ([70, 15, 90], 50, "calor", 3),
    ([70, 15, 90], 100, "normal", 1),
    ([90], 60, "normal", 4),
    ([35, 35, 15, 90], 40, "chuva", 2),
])
def test_fatigue_after_event(contrato, minutos, res, clima, agr):
    """D20/§12.2: acumula por dia, recupera 50% entre dias, satura em 100 (SAT-07).
    Casos em que nenhum dia antes do último passa de 100 (A-15 não interfere)."""
    esperado = o.fadiga_evento(minutos, res, clima, agr)
    assert esperado == o.fadiga_evento(minutos, res, clima, agr, saturar_por_dia=False)
    real(contrato("fatigue_after_event")(list(minutos), res, clima, agr), esperado,
         f"{minutos} res {res} {clima} agr {agr}", rel=1e-9, abs_=1e-9)


@pytest.mark.decisao("D20")
def test_fatigue_after_event_saturacao_em_dia_intermediario(contrato):
    """Dia 1 passa de 100 (195): saturar ao fim de cada dia dá 59,75; saturar só no
    fim do evento dá 100 (A-15). Aceitas as duas."""
    r = float(contrato("fatigue_after_event")([200, 10], 0, "chuva", 5))
    aceitos = {o.fadiga_evento([200, 10], 0, "chuva", 5, x) for x in (True, False)}
    assert any(abs(r - e) <= 1e-9 for e in aceitos), f"{r} ∉ {sorted(aceitos)}"


@pytest.mark.decisao("D20", "D26")
def test_fatigue_after_event_em_0_100(contrato):
    """SAT-07: para toda resistência, clima e agressividade válidos, em [0, 100]."""
    f = contrato("fatigue_after_event")
    fora = [(r, c, a, v) for r in range(0, 101, 5) for c in ("normal", "calor", "chuva") for a in range(1, 6)
            for v in [float(f([70, 15, 90], r, c, a))] if not 0.0 <= v <= 100.0]
    assert not fora, fora[:5]
