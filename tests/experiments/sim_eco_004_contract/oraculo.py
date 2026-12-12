"""SIM-ECO-004 — oráculo independente da suíte de contrato (FEM-CCD).

Escrito só a partir de ESPECIFICACAO.md rev. 1.4 e ECO-003-DECISOES.md
(commit 63f8857; rev. 1.3 em a5d7c6a; rev. 1.2 em 4c3ef05; rev. 1.1 em cef5b2c; rev. 1.0 em
07a04bc). Onde a rev. 1.3 (§11) prevalece sobre trechos anteriores, a regra
aplicada é a do §11. Calcula os valores esperados sem importar o modelo sob
teste (verificado por test_independencia.py). Dinheiro em centavos inteiros,
com aritmética Decimal e arredondamento bancário único (§0, D21).
"""

from __future__ import annotations

import copy
import math
from decimal import ROUND_HALF_EVEN, Decimal

# ---------------------------------------------------------------- dinheiro (§0)

MI = 100_000_000  # US$ 1 milhão em centavos
MIL = 100_000     # US$ 1 mil em centavos


def fator_inflacao(t: int) -> Decimal:
    """I(t) = 1,03^(t−1), exato em Decimal (D21)."""
    if t < 1:
        raise ValueError("temporada é 1-indexada")
    return Decimal("1.03") ** (t - 1)


def arred(valor: Decimal | int) -> int:
    """Arredondamento bancário a centavo inteiro (§0)."""
    return int(Decimal(valor).quantize(Decimal(1), rounding=ROUND_HALF_EVEN))


def corrigido(base_centavos: int, t: int, *, exigir_folga: bool = True) -> int:
    """base × I(t), arredondado uma única vez (D21).

    Com exigir_folga, recusa casos em que a parte fracionária fica a menos de
    1e-3 centavo de 0,5: ali um float64 do modelo poderia arredondar para o
    outro lado sem erro de regra. O caso de teste deve então ser trocado.
    """
    exato = Decimal(base_centavos) * fator_inflacao(t)
    frac = exato - int(exato)
    if exigir_folga and abs(abs(frac) - Decimal("0.5")) < Decimal("0.001"):
        raise AssertionError(f"caso ambíguo para float64: {base_centavos} × I({t})")
    return arred(exato)


def pct(valor_centavos: int, percentual: Decimal | int | str) -> int:
    """valor × percentual/100, arredondado uma vez."""
    return arred(Decimal(valor_centavos) * Decimal(percentual) / 100)


# ---------------------------------------------------- abertura (D01, D05, D07)

TETO_NORMAL = {"B": 25 * MI, "S": 75 * MI, "G": 200 * MI}
CAPITAL_D05 = {"B": 2 * MI, "S": 6 * MI, "G": 16 * MI}   # 8% do teto
BONUS_D01 = 5 * MI
TETO_EXTRA_D01 = 2 * MI


def eh_estreante_bronze(categoria: str, idade: int) -> bool:
    return categoria == "B" and idade == 0


def caixa_abertura_aceitos(categoria: str, idade: int, t: int) -> set[int]:
    """Valores aceitos para opening_cash.

    Estreante Bronze: D05 e D01 são valores contabilizados separadamente (D01),
    mas o §1 os soma. Aceitam-se arred(7,0 mi × I) e arred(2,0×I)+arred(5,0×I)
    (ambiguidade A-01 do README). Demais: arred(D05 × I).
    """
    d05 = corrigido(CAPITAL_D05[categoria], t)
    if not eh_estreante_bronze(categoria, idade):
        return {d05}
    return {corrigido(CAPITAL_D05["B"] + BONUS_D01, t), d05 + corrigido(BONUS_D01, t)}


def teto_primeiro_ano_aceitos(categoria: str, idade: int, t: int) -> set[int]:
    normal = corrigido(TETO_NORMAL[categoria], t)
    if not eh_estreante_bronze(categoria, idade):
        return {normal}
    return {corrigido(TETO_NORMAL["B"] + TETO_EXTRA_D01, t), normal + corrigido(TETO_EXTRA_D01, t)}


# --------------------------------------------------------- investidor (D06/D24)

def redutor_pct(caixa_livre: int, teto: int, primeiro_contrato: bool, capital_abertura: int) -> int:
    """Faixas do §2.3 com fronteiras fechadas à direita, em aritmética inteira."""
    efetivo = caixa_livre
    if primeiro_contrato:
        efetivo = caixa_livre - min(caixa_livre, capital_abertura)
    # razão r = efetivo/teto; comparar 100·efetivo com k·teto evita float.
    x = 100 * efetivo
    for limite, reducao in ((25, 100), (50, 90), (100, 75), (150, 50), (200, 25)):
        if x <= limite * teto:
            return reducao
    return 10


MULTA_INVESTIDOR = {1: 5, 2: 10, 3: 20, 4: 30, 5: 40, 6: 50, 7: 60}  # 8+ → 65


def liquidacao_investidor(aporte_anual: int, meta: int, posicao: int) -> int:
    """Negativo = multa; positivo = bônus (D24). Posição 1 é a melhor."""
    abaixo = posicao - meta
    if abaixo > 0:
        return -pct(aporte_anual, MULTA_INVESTIDOR.get(abaixo, 65))
    acima = -abaixo
    return pct(aporte_anual, min(5 * acima, 25))


# --------------------------------------------------------- patrocínio (D22)

DIVISAO_PATROCINIO = {"B": (45, 40, 15), "S": (35, 50, 15), "G": (25, 60, 15)}


def cronograma_patrocinio(categoria: str, valor: int) -> tuple[int, list[int], int]:
    """(assinatura, 48 cotas, final) da DIV-03 (rev. 1.3, §11).

    sign = arred(V×s); final = arred(V×f); gp_total = V − sign − final;
    48 cotas (24 GPs × 2 carros, ordem de calendário) = floor(gp_total/48), e
    as primeiras gp_total − 48·floor recebem +1 centavo. Soma = V exatamente.
    Substitui a leitura dupla da A-02 (rev. 1.0–1.2).
    """
    a, _g, f = DIVISAO_PATROCINIO[categoria]
    assinatura = pct(valor, a)
    final = pct(valor, f)
    gp_total = valor - assinatura - final
    base, resto = divmod(gp_total, 48)
    cotas = [base + 1] * resto + [base] * (48 - resto)
    return assinatura, cotas, final


def parcela_final_patrocinio(base_final: int, meta: int, posicao: int) -> int:
    abaixo = posicao - meta
    if abaixo > 0:
        fator = max(0, 100 - 20 * abaixo)
    else:
        fator = 100 + min(5 * (-abaixo), 25)
    return pct(base_final, fator)


# -------------------------------------------------------- componentes (D09)

COMPONENTES_FALTANTES = {
    "B": {"asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura"},
    "S": {"asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura", "freios"},
    "G": {"asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura", "freios"},
}
COMPONENTES_DISPONIVEIS = {"B": 13, "S": 15, "G": 15}
SEM_ERS_TURBO = {"ers", "turbo"}


def componentes_da_categoria(catalogo: dict, categoria: str) -> list[str]:
    comps = list(catalogo["componentes"])
    if categoria == "B":
        comps = [c for c in comps if c not in SEM_ERS_TURBO]
    return comps


# ---------------------------------------------- atributos de abertura (D10)

def faixa_abertura(faixa: dict, sentido: str) -> tuple[float, float]:
    """Intervalo de sorteio de um atributo de abertura (§4.1 rev. 1.2), em ordem
    numérica: "+" → (L, U); "−" → (B, W)."""
    mn, ref, mx = faixa["min"], faixa["ref"], faixa["max"]
    if sentido == "+":
        return max(mn, 0.92 * ref), min(ref + (mx - ref) / 2, 1.04 * ref)
    return max(mn, ref - (ref - mn) / 2, 0.96 * ref), min(mx, 1.08 * ref)


def desvio_desempenho(valor: float, ref: float, sentido: str) -> float:
    """Desvio relativo no sentido de desempenho (positivo = melhor)."""
    return (valor - ref) / ref if sentido == "+" else (ref - valor) / ref


# ------------------------------------------------------- idades (D02/D11)

DISTRIBUICAO_IDADES = {
    "B": [((a, a), n) for a, n in ((0, 3), (1, 1), (2, 2), (3, 1), (4, 3), (5, 2), (6, 1), (7, 2), (8, 1))],
    "S": [((1, 5), 3), ((6, 10), 4), ((11, 15), 7)],
    "G": [((6, 10), 3), ((11, 15), 4), ((16, 20), 5)],
}
GRID = {"B": 16, "S": 14, "G": 12}
TETO_NIVEL_ABERTURA = {"B": 3, "S": 5, "G": 7}


# ------------------------------------------------------------ pessoas (D15)

def valor_mercado(funcao: str, attrs: dict, idade: int, potencial_est: float, areas: tuple) -> float:
    if funcao == "engenheiro_projeto":
        ordenadas = sorted((attrs[a] for a in areas), reverse=True)
        base = 0.4 * ordenadas[0] + 0.2 * ordenadas[1] + 0.4 * (
            attrs["inovacao"] + attrs["precisao"] + attrs["produtividade"]) / 3
    elif funcao == "piloto":
        outros = [v for k, v in attrs.items() if k not in ("velocidade", "classificacao", "consistencia")]
        if len(outros) != 13:
            raise ValueError("piloto tem 16 atributos")
        base = (0.20 * attrs["velocidade"] + 0.12 * attrs["classificacao"]
                + 0.12 * attrs["consistencia"] + 0.56 * sum(outros) / 13)
    else:
        raise ValueError("pesos não especificados para esta função; use atributos iguais")
    if idade <= 23:
        base += 0.25 * (potencial_est - base)
    return base


PONTOS_SALARIO_PILOTO = ((0, 6), (45, 10), (60, 25), (70, 60), (80, 150), (90, 350))  # mil US$


def interp(pontos: tuple, x: float) -> float:
    if x <= pontos[0][0]:
        return pontos[0][1]
    for (x0, y0), (x1, y1) in zip(pontos, pontos[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return pontos[-1][1]


# --------------------------------------------------------- aceitação (D16)

def duracao_preferida(idade: int) -> int:
    if idade <= 27:
        return 2
    if idade <= 33:
        return 3
    return 5


def nota_oferta(oferta: float, referencia: float, reputacao: float, anos: int,
                idade: int, reserva: bool, admin: float = 0.0, ruido: float = 1.0,
                admin_antes_da_reserva: bool = False) -> float:
    """Nota de aceitação (D16; L06 rev. 1.3: `(base + admin_bonus) × noise`).

    A posição do admin_bonus em relação ao ×0,8 da vaga de reserva tem duas
    leituras (A-12): o §3.3 lista "+ ajuste administrativo" logo após a soma
    ponderada, antes do ×0,8; a L06 diz só "somado à nota antes do ruído".
    Sem reserva, ou com admin_bonus = 0, as duas coincidem.
    """
    s = oferta / referencia
    rf = 0.75 + 0.005 * reputacao
    d = 1 - 0.15 * abs(anos - duracao_preferida(idade))
    nota = 0.60 * s + 0.25 * rf + 0.15 * d
    if admin_antes_da_reserva:
        nota += admin
    if reserva:
        nota *= 0.8
    if not admin_antes_da_reserva:
        nota += admin
    return nota * ruido


def bonus_administrativo(contratos: float) -> float:
    """L06: admin_bonus = 0,05·(contratos − 50)/50 da equipe ofertante."""
    return 0.05 * (contratos - 50) / 50


NOTA_NEUTRA = 0.60 * 1 + 0.25 * 0.80 + 0.15 * 1          # 0,95
LIMIAR_LIVRE = 0.85 * NOTA_NEUTRA                          # 0,8075
FATOR_MUDANCA = 1.10


# -------------------------------------------------------- aposentadoria (D17)

def prob_aposentadoria_piloto(idade: int, reserva_ou_livre: bool, top5: bool) -> float:
    """D17. L07 (rev. 1.3): reserva_ou_livre é bool; a regra "com contrato
    vigente só se idade ≥ 40" é aplicada pelo chamador, não aqui."""
    p = min(0.85, max(0.0, 0.10 * (idade - 34)))
    if reserva_ou_livre:
        p *= 1.3
    if top5:
        p *= 0.8
    return min(1.0, p)  # rev. 1.2: a probabilidade final satura em 100%


def prob_aposentadoria_funcionario(idade: int) -> float:
    if idade >= 72:
        return 1.0
    if idade < 60:
        return 0.0
    return min(0.9, 0.15 * (idade - 59))


# ------------------------------------------------------------- fadiga (D20)

FATOR_AGRESSIVIDADE_FADIGA = {1: 0.8, 2: 0.9, 3: 1.0, 4: 1.15, 5: 1.3}


def fadiga_minuto(resistencia: float, clima: str, agressividade: int) -> float:
    c = 1.2 if clima in ("calor", "chuva") else 1.0
    return 0.5 * (1.25 - resistencia / 200) * c * FATOR_AGRESSIVIDADE_FADIGA[agressividade]


# ------------------------------------------------------ projetos (D23/D25/D30)

MOD = {"rapido": 0.6, "normal": 0.8, "prolongado": 1.0}


def qualidade_projeto(E: float, M: float, K: float, modalidade: str, V: float) -> float:
    return 0.40 * E + 0.25 * M + 0.15 * K + 0.10 * MOD[modalidade] + 0.10 * V


def ganho_projeto(Q: float, pontos: float, limite: float, atual: float, F: float = 0.25) -> float:
    """Magnitude do ganho; para sentido '−' o limite é o mínimo."""
    return Q * (pontos / 100) * F * abs(limite - atual)


def margem_apos_teste(m: float, precisao: float, nivel: int, tipo: str) -> float:
    r = min(0.60, 0.25 + 0.25 * precisao / 100 + 0.01 * nivel)
    if tipo == "tunel":
        r = r * 1.5  # rev. 1.1: sem limite adicional; o piso de ±5% continua
    elif tipo == "pista":
        r = r * 1.2
    return max(0.05, m * (1 - r))


def conhecimento_regulamento(K: float) -> float:
    return 30 + 0.85 * (K - 30) if K > 30 else K


def xp_necessario(K: int) -> int:
    for teto, xp in ((39, 20), (59, 40), (79, 60), (89, 100), (99, 150)):
        if K <= teto:
            return xp
    raise ValueError("K=100 fora da tabela")


# -------------------------------------------------------- peças (D04/D12/D29)

FATOR_VIDA = {"B": 1.074, "S": 0.835, "G": 0.612}
ADICIONAL_EXPRESSO = {"B": 5 * MIL, "S": 10 * MIL, "G": 25 * MIL}


def vida_teorica(base_km: float, durabilidade: float, categoria: str) -> float:
    return base_km * (0.5 + durabilidade / 100) * FATOR_VIDA[categoria]


def adicional_expresso_aceitos(categoria: str, n: int, t: int) -> set[int]:
    """Adicional por peça (D12). Para n>1 com t>1 aceitam-se n×arred(f×I) e
    arred(n×f×I) (ambiguidade A-03)."""
    por_peca = corrigido(ADICIONAL_EXPRESSO[categoria], t)
    return {n * por_peca, corrigido(n * ADICIONAL_EXPRESSO[categoria], t)}


def reembolso_cancelamento(preco: int) -> int:
    return pct(preco, 50)


def compra_pneus_valida(secos: dict, chuva: dict) -> bool:
    ts, tc = sum(secos.values()), sum(chuva.values())
    return (7 <= ts <= 10 and all(secos.get(k, 0) >= 1 for k in ("macio", "medio", "duro"))
            and 8 <= tc <= 10 and chuva.get("intermediario", 0) >= 3 and chuva.get("chuva", 0) >= 3)


# ------------------------------------------------------- competição (D31/D33)

H0 = -math.log(0.97) / 305
FATOR_AGRESSIVIDADE_QUEBRA = {1: 0.6, 2: 0.8, 3: 1.0, 4: 1.4, 5: 1.9}


def risco_falha(conf: float, cond_min: float, temp: float, agressividade: int) -> float:
    fcond = 1 + 4 * ((30 - cond_min) / 30) ** 2 if cond_min < 30 else 1.0
    ftemp = 1.5 if temp > 110 else 1.0
    return H0 * (1.5 - conf / 100) * fcond * ftemp * FATOR_AGRESSIVIDADE_QUEBRA[agressividade]


def gravidade_incidente(u: float) -> str:
    """Inversa da distribuição 50/30/15/5 com intervalos [a, b) (C-14)."""
    if u < 0.50:
        return "leve"
    if u < 0.80:
        return "moderado"
    if u < 0.95:
        return "grave"
    return "total"


def fase_insolvencia(dias: int) -> str:
    """§2.6: Alerta 0–29, Restrição 30–119, Insolvência a partir de 120. A L15
    acrescenta a fase "normal" sem dizer como chega a insolvency_phase(days);
    para days = 0 os testes aceitam "alerta" (§2.6) ou "normal" (A-13)."""
    if dias >= 120:
        return "insolvencia"
    if dias >= 30:
        return "restricao"
    return "alerta"


def delta_volta(C: float, P: float, A: float, Est: float, X: float, fadiga: float) -> float:
    return (0.015 * (50 - C) / 100 + 0.0075 * (50 - P) / 100 + 0.003 * (50 - A) / 100
            + 0.003 * (50 - Est) / 100 + 0.0015 * (50 - X) / 100 + fadiga)


# L10 (rev. 1.3): atributos afetados pela mudança de regulamento, em padrões.
PADROES_REGULAMENTO = ("motor.potencia", "motor.torque", "ers.potencia", "turbo.pressao",
                       "*.pressao_baixa_vel", "*.pressao_media_vel", "*.pressao_alta_vel",
                       "assoalho.efeito_solo", "*.eficiencia_aero", "*.arrasto")


def atributos_regulamento(catalogo: dict) -> list[tuple[str, str]]:
    """Padrões da L10 resolvidos contra o catálogo ('*' = todo componente que
    tem o atributo). No catálogo congelado, cada '*' cobre componentes com
    faixas iguais, de modo que as leituras da A-04 coincidem nos testes."""
    alvos = []
    for padrao in PADROES_REGULAMENTO:
        comp, attr = padrao.split(".")
        for c, attrs in catalogo["componentes"].items():
            if attr in attrs and comp in ("*", c):
                alvos.append((c, attr))
    return alvos


def catalogo_pos_regulamento(catalogo: dict, alvos, categoria: str, vezes: int = 1) -> dict:
    """Cópia do catálogo após `vezes` mudanças de regulamento (§4.2 rev. 1.2 e
    L10 rev. 1.3): nos atributos `alvos`, só o limite de desempenho se move
    ("+": max ×1,03; "−": min ×0,97); o outro limite e o ref ficam iguais.
    Índices (unidade "indice"): max = min(100; max × 1,03) e min ≥ 0."""
    novo = copy.deepcopy(catalogo)
    for _ in range(vezes):
        for comp, attr in alvos:
            s = novo["componentes"][comp][attr]
            if categoria not in s["faixas"]:
                continue
            fx = s["faixas"][categoria]
            indice = s.get("unidade") == "indice"
            if s["sentido"] == "+":
                fx["max"] = min(100.0, fx["max"] * 1.03) if indice else fx["max"] * 1.03
            else:
                fx["min"] = max(0.0, fx["min"] * 0.97) if indice else fx["min"] * 0.97
    return novo


def posicao(valor: float, faixa: dict, sentido: str) -> float:
    mn, mx = faixa["min"], faixa["max"]
    return (valor - mn) / (mx - mn) if sentido == "+" else (mx - valor) / (mx - mn)


def notas_capacidade(carro: dict, catalogo: dict, categoria: str) -> dict[str, float | None]:
    """Ck = 100 × Σ w·posição, '*' = média das posições nos componentes do
    carro que têm o atributo, termos ausentes renormalizados (§5.1).

    Os casos de teste usam carros em que cada atributo '*' tem a mesma posição
    em todos os componentes, de modo que 'média das posições' e 'posição da
    média' coincidem (ambiguidade A-04).
    """
    comps = catalogo["componentes"]
    notas = {}
    for cap, pesos in catalogo["capacidades"].items():
        soma_w = soma = 0.0
        for termo, w in pesos.items():
            comp, attr = termo.split(".")
            alvos = [c for c in carro if attr in carro[c] and attr in comps.get(c, {})] if comp == "*" \
                else ([comp] if comp in carro and attr in carro[comp] else [])
            alvos = [c for c in alvos if categoria in comps[c][attr]["faixas"]]
            if not alvos:
                continue
            ps = [posicao(carro[c][attr], comps[c][attr]["faixas"][categoria], comps[c][attr]["sentido"])
                  for c in alvos]
            soma += w * sum(ps) / len(ps)
            soma_w += w
        # Sem nenhum termo presente a nota não é definida pelo §5.1 (A-09).
        notas[cap] = 100 * soma / soma_w if soma_w else None
    return notas


# ================================================== §12 (rev. 1.4): funções novas

# 12.1 Salários de referência de funcionários (USD/mês, temporada 1), em centavos.
SALARIO_FUNCIONARIO = {
    "engenheiro_projeto": (4_000, 10_000, 25_000),
    "tecnico": (2_500, 6_000, 12_000),
    "mecanico": (2_500, 6_000, 12_000),
    "engenheiro_corrida": (5_000, 12_000, 30_000),
    "administrativo": (2_000, 4_000, 8_000),
    "comercial": (3_000, 7_000, 15_000),
    "desenvolvimento": (3_000, 8_000, 18_000),
}


def salario_funcionario(funcao: str, valor: float, t: int = 1) -> int:
    """§3.3 + 12.1: 0→70% do inicial, 30→inicial, 60→intermediário, 90+→especialista,
    linear; × I(t), arredondado uma vez (Decimal)."""
    ini, inter, esp = (Decimal(x) * 100 for x in SALARIO_FUNCIONARIO[funcao])
    pts = ((Decimal(0), ini * Decimal("0.7")), (Decimal(30), ini), (Decimal(60), inter), (Decimal(90), esp))
    x = Decimal(str(valor))
    if x >= 90:
        y = esp
    else:
        y = pts[0][1]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            if x0 <= x <= x1:
                y = y0 + (y1 - y0) * (x - x0) / (x1 - x0)
                break
    return arred(y * fator_inflacao(t))


# D08 / opening_balance
PAGAMENTO_DIA1_ESTREANTE = 140 * MI // 100   # Bronze 1,4 mi (D08)
INSTALACOES_MINIMAS = {"B": 1, "S": 3, "G": 5}
BASICAS = ("sede", "fabrica", "garagem", "almoxarifado")   # C-15 (as 4 básicas do §1)


def saldo_abertura_aceitos(categoria: str, idade: int, t: int) -> tuple[set[int], int]:
    """({cash aceitos}, day1_payment). Idade 0 paga 1,4 mi × I(t) no dia 1, já
    descontado do caixa de abertura (as duas leituras da A-01 continuam)."""
    dia1 = corrigido(PAGAMENTO_DIA1_ESTREANTE, t) if eh_estreante_bronze(categoria, idade) else 0
    return {c - dia1 for c in caixa_abertura_aceitos(categoria, idade, t)}, dia1


# D18 / initial_staff_counts (§3.2 e §12.2)
def quadro_inicial(niveis: dict) -> dict[str, int]:
    nv = lambda k: int(niveis.get(k, 0))  # noqa: E731
    sede = 4 * nv("sede")
    comercial = -(-sede // 2)
    centros = sum(int(v) for k, v in niveis.items() if k.startswith("centro_"))
    return {
        "comercial": comercial, "administrativo": sede - comercial,
        "tecnico": 3 * nv("fabrica"), "mecanico": 6 * nv("garagem"),
        "desenvolvimento": min(8, 2 * nv("treinamento")),
        "engenheiro_projeto": max(2, 3 * centros),   # arred(0,6·5·Σ) = 3·Σ, sempre inteiro
        "engenheiro_corrida": 2, "piloto": 3,
    }


# D14 / market_top_up: ceil(0,20·e) exato = ceil(e/5), em inteiros.
def reposicao_mercado(empregados: int, livres: int) -> int:
    return max(0, -(-int(empregados) // 5) - int(livres))


# D19 / academy_transfer_fee: arred(1,5 × pago), meio para o par.
def taxa_transferencia_academia(pago: int) -> int:
    return arred(Decimal(pago) * Decimal("1.5"))


# D22 / sponsor_gp_payment
def pagamento_gp(cotas: list[int], gp: int, larg1: bool, larg2: bool, base: int) -> int:
    """GP `gp` com numeração a partir de `base` (0 ou 1: ambiguidade A-14)."""
    i = 2 * (gp - base)
    return (cotas[i] if larg1 else 0) + (cotas[i + 1] if larg2 else 0)


# D28 / profile_change
def mudanca_perfil(perfil: str, crise: int, rico: int, u: float) -> str:
    if crise >= 2 and u < 0.30:
        return "conservadora"
    if rico >= 2 and u < 0.30:
        return "inovadora" if u < 0.15 else "agressiva"
    return perfil


# D23/L10 / regulated_limits
def limites_regulados(entrada: dict, categoria: str, n: int, afetado: bool) -> tuple[float, float]:
    fx = entrada["faixas"][categoria]
    mn, mx = fx["min"], fx["max"]
    if not afetado or n == 0:
        return mn, mx
    indice = entrada.get("unidade") == "indice"
    if entrada["sentido"] == "+":
        mx = mx * 1.03 ** n
        mx = min(100.0, mx) if indice else mx
    else:
        mn = mn * 0.97 ** n
        mn = max(0.0, mn) if indice else mn
    return mn, mx


# D20 / fatigue_after_event
def fadiga_evento(minutos: list, resistencia: float, clima: str, agressividade: int,
                  saturar_por_dia: bool = True) -> float:
    """Acumula por dia, recupera 50% entre dias, satura em 100 (SAT-07). Saturar
    ao fim de cada dia ou só no fim do evento é a ambiguidade A-15; as duas
    leituras coincidem quando nenhum dia antes do último passa de 100."""
    r = fadiga_minuto(resistencia, clima, agressividade)
    f = 0.0
    for i, m in enumerate(minutos):
        if i:
            f *= 0.5
        f += m * r
        if saturar_por_dia:
            f = min(100.0, f)
    return min(100.0, f)

