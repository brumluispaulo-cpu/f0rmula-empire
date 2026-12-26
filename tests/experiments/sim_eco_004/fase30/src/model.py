import industria30 as revision
import industrial as ind
import commerce as trade
"""Contrato SIM-ECO-004 rev. 2.1. Valores monetários em centavos."""

import json
import math
from fractions import Fraction
from functools import lru_cache
from pathlib import Path
from statistics import fmean

CAT = json.loads(Path("model/catalogo-atributos.json").read_text())
M = 100_000_000


def clip(x, a=0, b=100):
    return max(a, min(b, x))


def index(c):
    return "BSG".index(c)


def inflation(t):
    return 1.03 ** (t - 1)


@lru_cache(None)
def factor(t):
    return Fraction(103, 100) ** (t - 1)


def money(base, t):
    return round(Fraction(str(base)) * factor(t))


def pct(value, n):
    return round(Fraction(int(value) * int(n), 100))


def opening_cash(category, age, season):
    return money(
        ((2, 6, 16)[index(category)] + 5 * (category == "B" and age == 0)) * M, season
    )


def first_year_cap(category, age, season):
    return money(
        ((25, 75, 200)[index(category)] + 2 * (category == "B" and age == 0)) * M,
        season,
    )


def reducer_pct(free_cash, cap, first_contract, opening_capital):
    if first_contract:
        free_cash -= min(free_cash, opening_capital)
    return next(
        (
            rate
            for threshold, rate in zip((25, 50, 100, 150, 200), (100, 90, 75, 50, 25))
            if 100 * free_cash <= threshold * cap
        ),
        10,
    )


def investor_settlement(annual, target, position):
    d = position - target
    return pct(
        annual,
        min(25, -5 * d) if d <= 0 else -(5, 10, 20, 30, 40, 50, 60, 65)[min(8, d) - 1],
    )


def sponsor_schedule(category, value):
    sign = pct(value, (45, 35, 25)[index(category)])
    final = pct(value, 15)
    q, r = divmod(value - sign - final, 48)
    return sign, [q + 1] * r + [q] * (48 - r), final


def sponsor_final(final_base, target, position):
    d = target - position
    return pct(final_base, clip(100 + d * (5 if d > 0 else 20), 0, 125))


def missing_components(category):
    return ["asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura"] + (
        ["freios"] if category != "B" else []
    )


def opening_attributes(category, rng):
    car = {}
    dev = []
    for c, attrs in CAT["componentes"].items():
        if category == "B" and c in ("ers", "turbo"):
            continue
        car[c] = dict(
            confiabilidade=round(rng.uniform(55, 75), 1),
            durabilidade=round(rng.uniform(55, 75), 1),
            complexidade=round(rng.uniform(40, 60), 1),
            condicao=100.0,
        )
        for a, data in attrs.items():
            f = data["faixas"][category]
            r = f["ref"]
            l = f["min"]
            h = f["max"]
            up = data["sentido"] == "+"
            v = (
                rng.uniform(max(l, 0.92 * r), min((r + h) / 2, 1.04 * r))
                if up
                else rng.uniform(max(l, (r + l) / 2, 0.96 * r), min(h, 1.08 * r))
            )
            dev.append((c, a, r, v, (v / r - 1) * (1 if up else -1)))
    k = 0.015 / max(0.015, abs(fmean(x[-1] for x in dev)))
    for c, a, r, v, _ in dev:
        value = r + k * (v - r)
        if CAT["componentes"][c][a]["unidade"] == "indice":
            value = round(value, 1)
        car[c][a] = value

    # O arredondamento pode ultrapassar o limite de equilíbrio por alguns
    # centésimos de ponto percentual. Recolher décimos em direção à referência.
    def gap(item):
        c, a, r, _, _ = item
        sign = 1 if CAT["componentes"][c][a]["sentido"] == "+" else -1
        return sign * (car[c][a] / r - 1)

    average = fmean(map(gap, dev))
    while abs(average) > 0.015:
        c, a, r, _, _ = max(
            (
                item
                for item in dev
                if CAT["componentes"][item[0]][item[1]]["unidade"] == "indice"
            ),
            key=lambda item: average * gap(item),
        )
        car[c][a] = round(car[c][a] + math.copysign(0.1, r - car[c][a]), 1)
        average = fmean(map(gap, dev))
    return car


def age_distribution(category, rng):
    ages = (
        [0, 0, 0, 1, 2, 2, 3, 4, 4, 4, 5, 5, 6, 7, 7, 8]
        if category == "B"
        else [
            int(rng.integers(lo, lo + 5))
            for lo, n in zip(
                (1, 6, 11) if category == "S" else (6, 11, 16),
                (3, 4, 7 if category == "S" else 5),
            )
            for _ in range(n)
        ]
    )
    rng.shuffle(ages)
    return ages


FAC = [
    "sede",
    "fabrica",
    "garagem",
    "almoxarifado",
    "tunel",
    "supercomputador",
    "treinamento",
    "centro_aero",
    "centro_carroceria",
    "centro_potencia",
    "centro_hibrido",
    "centro_transmissao",
    "centro_chassi",
    "centro_auxiliares",
]
PROFILES = [
    "inovadora",
    "conservadora",
    "agressiva",
    "formadora",
    "comercial",
    "equilibrada",
]


def facility_increments(profile, category, age, rng):
    weights = [
        [20, 40, 35, 5],
        [50, 30, 15, 5],
        [25, 40, 30, 5],
        [25, 30, 15, 30],
        [40, 30, 20, 10],
        [30, 35, 25, 10],
    ][PROFILES.index(profile)]
    low = 1 + index(category) * 2
    levels = {f: low if f in FAC[:4] else 0 for f in FAC}
    for _ in range(age):
        choices = []
        for group, w in zip((FAC[:4], FAC[7:], FAC[4:6], FAC[6:7]), weights):
            valid = [
                f
                for f in group
                if levels[f] < min(low + 2, 5 if f == FAC[3] else 10)
                and not (category == "B" and f == FAC[10])
            ]
            choices.extend([valid] * w if valid else [])
        valid = choices[rng.integers(len(choices))]
        new = rng.random() < 0.5
        options = [f for f in valid if (levels[f] == 0) == new] or valid
        levels[options[rng.integers(len(options))]] += 1
    return {f: n - (low if f in FAC[:4] else 0) for f, n in levels.items()}


ROLES = [
    "engenheiro_projeto",
    "engenheiro_corrida",
    "tecnico",
    "mecanico",
    "comercial",
    "administrativo",
    "desenvolvimento",
    "piloto",
]
WAGES = (
    (4000, 10000, 25000),
    (5000, 12000, 30000),
    (2500, 6000, 12000),
    (2500, 6000, 12000),
    (3000, 7000, 15000),
    (2000, 4000, 8000),
    (3000, 8000, 18000),
)


def salary_reference(role, market_value, season):
    if role.startswith("piloto") or role == "reserva":
        nodes = [0, 45, 60, 70, 80, 90]
        prices = [6000, 10000, 25000, 60000, 150000, 350000]
    else:
        a, b, c = WAGES[ROLES.index(role)]
        nodes = [0, 30, 60, 90]
        prices = [7 * a // 10, a, b, c]
    x = Fraction(str(clip(market_value, 0, 90)))
    j = next(i for i in range(1, len(nodes)) if nodes[i] >= x)
    price = prices[j - 1] + (prices[j] - prices[j - 1]) * (x - nodes[j - 1]) / (
        nodes[j] - nodes[j - 1]
    )
    return round(price * (40 if "reserva" in role else 100) * factor(season))


def market_value(role, attrs, age, potential_est):
    def score(d):
        if role == ROLES[0]:
            other = ("inovacao", "precisao", "produtividade")
            a, b = sorted((v for k, v in d.items() if k not in other), reverse=True)[:2]
            return 0.4 * a + 0.2 * b + 0.4 * fmean(d[k] for k in other)
        if role.startswith("piloto"):
            return sum(
                v
                * {"velocidade": 0.2, "classificacao": 0.12, "consistencia": 0.12}.get(
                    k, 0.56 / 13
                )
                for k, v in d.items()
            )
        return fmean(d.values())

    v = score(attrs)
    if age > 23:
        return v
    return v + 0.25 * (
        (score(potential_est) if isinstance(potential_est, dict) else potential_est) - v
    )


def offer_score(
    offer, reference, reputation, years, age, reserve, admin_bonus=0.0, noise=1.0
):
    pref = 2 if age <= 27 else 3 if age <= 33 else 5
    base = (
        0.6 * offer / reference
        + 0.25 * (0.75 + 0.005 * reputation)
        + 0.15 * (1 - 0.15 * abs(years - pref))
    )
    return (base * (0.8 if reserve else 1) + admin_bonus) * noise


def accepts(best_score, current_score_or_None):
    return best_score + 1e-14 >= (
        0.85 * 0.95 if current_score_or_None is None else 1.1 * current_score_or_None
    )


def retirement_prob(kind, age, reserve_or_free, top5):
    if kind == "funcionario":
        return 1.0 if age >= 72 else clip(0.15 * (age - 59), 0, 0.9)
    return clip(
        min(0.85, 0.1 * (age - 34))
        * (1.3 if reserve_or_free else 1)
        * (0.8 if top5 else 1),
        0,
        1,
    )


def fatigue_per_minute(resistance, weather, aggression):
    return (
        0.5
        * (1.25 - resistance / 200)
        * (1 if weather == "normal" else 1.2)
        * (0.8, 0.9, 1, 1.15, 1.3)[aggression - 1]
    )


def project_quality(E, M, K, modality, V):
    return (
        0.4 * E
        + 0.25 * M
        + 0.15 * K
        + 0.1 * {"rapido": 0.6, "normal": 0.8, "prolongado": 1}.get(modality, modality)
        + 0.1 * V
    )


def project_gain(Q, points, limit, current, direction, F=0.25):
    return (
        Q
        * points
        / 100
        * F
        * (limit - current if direction == "+" else current - limit)
    )


def test_margin(m, precision, level, kind):
    return max(
        0.05,
        m
        * (
            1
            - min(0.6, 0.25 + 0.0025 * precision + 0.01 * level)
            * {"sc": 1, "tunel": 1.5, "pista": 1.2}[kind]
        ),
    )


def knowledge_after_regulation(K):
    return 30 + 0.85 * (K - 30) if K > 30 else K


def xp_needed(K):
    return 20 if K < 40 else 40 if K < 60 else 60 if K < 80 else 100 if K < 90 else 150


def theoretical_life(base_km, durability, category):
    return base_km * (0.5 + durability / 100) * (1.074, 0.835, 0.612)[index(category)]


def express_order(category, n_parts, season):
    return money(n_parts * (5, 10, 25)[index(category)] * 100000, season)


def cancel_refund(price):
    return pct(price, 50)


def tyre_purchase_valid(dry, wet):
    return (
        set(dry) == {"macio", "medio", "duro"}
        and set(wet) == {"intermediario", "chuva"}
        and all(isinstance(x, int) for x in (*dry.values(), *wet.values()))
        and 7 <= sum(dry.values()) <= 10
        and min(dry.values()) >= 1
        and 8 <= sum(wet.values()) <= 10
        and min(wet.values()) >= 3
    )


AGR = (0.6, 0.8, 1, 1.4, 1.9)


def failure_hazard(conf, cond_min, temp, aggression):
    return (
        -math.log(0.97)
        / 305
        * (1.5 - conf / 100)
        * (1 + 4 * (max(0, 30 - cond_min) / 30) ** 2)
        * (1.5 if temp > 110 else 1)
        * AGR[aggression - 1]
    )


def incident_severity(u):
    return (
        "leve"
        if u < 0.5
        else "moderado"
        if u < 0.8
        else "grave"
        if u < 0.95
        else "total"
    )


def insolvency_phase(days):
    return (
        "normal"
        if days is None or days < 0
        else "alerta"
        if days < 30
        else "restricao"
        if days < 120
        else "insolvencia"
    )


def payment_order(obligations):
    return sorted(
        obligations,
        key=lambda o: (
            {"salario": 0, "manutencao": 1, "fornecedor": 1, "parcela": 2, "multa": 3}[
                o["tipo"]
            ],
            o["vencimento"],
        ),
    )


def capability_scores(car, catalog, category):
    out = {}
    for key, weights in catalog["capacidades"].items():
        num = den = 0
        for name, w in weights.items():
            part, a = name.split(".")
            values = []
            for c in car if part == "*" else (part,):
                if c not in car or a not in car[c]:
                    continue
                attr = catalog["componentes"][c][a]
                f = attr["faixas"][category]
                pos = (car[c][a] - f["min"]) / (f["max"] - f["min"])
                values.append(pos if attr["sentido"] == "+" else 1 - pos)
            if values:
                num += w * fmean(values)
                den += w
        out[key] = clip(100 * num / den) if den else 0
    return out


def lap_delta(C, P, A, Est, X, fatigue_pen):
    return (
        0.015 * (50 - C)
        + 0.0075 * (50 - P)
        + 0.003 * (50 - A)
        + 0.003 * (50 - Est)
        + 0.0015 * (50 - X)
    ) / 100 + fatigue_pen


BUILD = dict(
    zip(FAC, (250, 650, 350, 150, 1200, 900, 200, 350, 300, 500, 450, 300, 350, 250))
)
INCREMENT = (1, 0.75, 1, 1.25, 1.5, 2, 2.5, 3, 4, 5)


def opening_balance(category, age, facility_levels, season):
    book = money(
        sum(
            int(BUILD[k] * 100000 * sum(INCREMENT[:n]))
            for k, n in facility_levels.items()
        ),
        season,
    )
    payment = money(140000000, season) if age == 0 and category == "B" else 0
    return dict(
        cash=opening_cash(category, age, season) - payment,
        day1_payment=payment,
        facility_book_value=book,
        debt=0,
        stock_units=0,
    )


def initial_staff_counts(category, facility_levels):
    f = facility_levels
    return dict(
        zip(
            ROLES,
            [
                revision.initial_engineers(f,FAC[7:]) if revision.rules.d115 else max(2, 3 * sum(f.get(k, 0) for k in FAC[7:])),
                2,
                3 * f["fabrica"],
                6 * f["garagem"],
                2 * f["sede"],
                2 * f["sede"],
                min(8, 2 * f.get("treinamento", 0)),
                3,
            ],
        )
    )


def market_top_up(employed, free):
    return {k: max(0, (n + 4) // 5 - free.get(k, 0)) for k, n in employed.items()}


def academy_transfer_fee(paid_fees_cents):
    return pct(paid_fees_cents, 150)


def sponsor_gp_payment(slots, gp_index, started_car1, started_car2):
    if not 0 <= gp_index < 24:
        raise IndexError(gp_index)
    return (slots[2 * gp_index] if started_car1 else 0) + (
        slots[2 * gp_index + 1] if started_car2 else 0
    )


def profile_change(profile, crisis_streak, rich_streak, u):
    if u < 0.30:
        if crisis_streak >= 2:
            return "conservadora"
        if rich_streak >= 2:
            return "inovadora" if u < 0.15 else "agressiva"
    return profile


def regulated_limits(entry, category, n_changes, affected):
    f = entry["faixas"][category]
    lo, hi = f["min"], f["max"]
    if affected:
        if entry["sentido"] == "+":
            hi *= 1.03**n_changes
        else:
            lo *= 0.97**n_changes
        if entry["unidade"] == "indice":
            lo = max(0, lo)
            hi = min(100, hi)
    return lo, hi


def fatigue_after_event(minutes_by_day, resistance, weather, aggression):
    rate = fatigue_per_minute(resistance, weather, aggression)
    fatigue = 0.0
    for day in minutes_by_day:
        fatigue = clip(0.5 * fatigue + day * rate)
    return fatigue


def conservative_exit(original_profile, calm_streak, u):
    return original_profile if calm_streak >= 2 and u < 0.30 else "conservadora"


def gp_locks(state, day):
    """Travas a vencer, em centavos, sem repetir pagamentos já feitos."""
    tyres = {"V1": 2, "V2": 1}[state["variant"]] * state["tyre_price"]
    marketing = state["marketing"][0 if state["delay"] >= 30 else state["level"]]
    return sum(
        state["fuel"]
        + (0 if d == state.get("dispatched") else state["e1"] + tyres)
        + (0 if d <= state.get("marketing_paid_until", -1) else marketing)
        for d in state["days"]
        if d >= day
    )


def minimum_to_run(state, day):
    """Datas no ano corrente. Inclui atrasos e vencimentos anteriores ao GP."""
    cutoff = state["next_gp"]
    due = [o for o in state["obligations"] if o["vencimento"] < cutoff]
    return gp_locks(state, day) + sum(o["valor"] for o in payment_order(due))


def committed_reserve(state, day):
    """Fluxos em centavos por dia de vencimento, inclusive hoje."""
    if isinstance(state, dict):
        return gp_locks(state, day) + committed_reserve(state["flows"], day)
    return sum(amount for date, amount in state if day <= date < 365)


def fine_schedule(amount):
    share = amount // 6
    return [share] * 5 + [amount - 5 * share]


COMPANIES = ("E1", "E2", "E3", "E4", "E5")


@lru_cache(None)
def logistics_cost(category, company, normal_cap_cents, year):
    """Teto nominal do ano-base. Uma única aproximação, ao centavo."""
    rate = (30, 40, 45)[index(category)] + 10 * COMPANIES.index(company)
    return round(normal_cap_cents * rate * factor(year) / 24000)


def logistics_capacity(company, category):
    n = COMPANIES.index(company)
    return dict(
        extras=28 + 10 * n if ind.B else 10 + 5 * n,
        engenheiros=6 + 2 * n,
        mecanicos=12 + 4 * index(category) + 2 * n,
    )


def choose_logistics(state, day):
    """Estado da equipe no GP. O proxy simulado segue a política da IA."""
    desired = clip(state["extras"], 0, 68 if ind.B else 30)
    category = state["category"]
    company = next(
        k for k in COMPANIES if logistics_capacity(k, category)["extras"] >= desired
    )
    if company == "E1":
        return company
    year = state["year"]
    cap = state["normal_cap_cents"]
    price = logistics_cost(category, company, cap, year)
    extra = price - logistics_cost(category, "E1", cap, year)
    if state.get("human", False):
        return company
    free = state["cash"] - committed_reserve(state["flows"], day) - state["buffer"]
    if (
        state.get("restricted", False)
        or free <= extra
        or state.get("available", price) < price
    ):
        return "E1"
    return company


def mandatory_swaps(state, session):
    """Plano sem mutação. Peças físicas com c, hp e indicador broken opcional."""
    origin = "estoque" if session == "TL1" else "transportada"
    if session not in ("TL1", "TL2", "Q", "GP"):
        raise ValueError(session)
    stock = state[origin]
    swaps = []
    for c in CAT["componentes"]:
        old = state["units"].get(c)
        if old is None or (old.hp > 0 and not getattr(old, "broken", False)):
            continue
        options = [
            u
            for u in stock
            if u.c == c and u.hp > 0 and not getattr(u, "broken", False)
        ]
        if options:
            swaps.append((c, origin, max(options, key=lambda u: u.hp)))
    return swaps


def wear_forecast(state, component, gps_ahead):
    """Condição em pontos percentuais. A taxa da unidade é por km."""
    return max(0.0, component.hp - state["km_gp"] * component.rate * gps_ahead)


def absence_value(state, car):
    prizes = state["prizes"][-3:]
    expected = round(fmean(prizes)) if prizes else state["last_place"]
    return state["slots"][2 * state["gp"] + car] + expected


def prevention_orders(state, day):
    """Candidatos por assento e tipo, descontando a cobertura compartilhada."""
    from collections import Counter

    held = Counter()
    for u in state["stock"]:
        if wear_forecast(state, u, 1) > 0 and not getattr(u, "broken", False):
            held[u.c] += 1
    result = []
    for i, car in enumerate(state["cars"]):
        for c, u in car.units.items():
            if c in car.orders:
                continue
            if u.hp <= 0:
                if held[c]:
                    held[c] -= 1
                continue
            # O GP anterior ao primeiro início previsto com condição zero.
            n = max(0, math.ceil(u.hp / (state["km_gp"] * u.rate)) - 1)
            if n >= len(state["days"]):
                continue
            left = state["days"][n] - day
            if left > max(7, state["duration"].get(c, 0)):
                continue
            if held[c]:
                held[c] -= 1
                continue
            result.append((i, c, left))
    return result


def emergency_purchase(state, session):
    """Retorna tipo e preço em centavos para uma janela entre sessões."""
    if session not in ("TL2", "Q", "GP") or state["hours"] < 4 or state["used"]:
        return None
    for c in state["missing"]:
        if c in ("motor", "cambio", "ers") or c in state["available"]:
            continue
        price = 2 * state["prices"][c]
        if price < absence_value(state, state["seat"]) and price <= state["funds"]:
            return c, price
    return None


EXCLUDED = frozenset(("motor", "cambio", "ers"))


def warehouse_capacity(level):
    return {1: 200, 2: 290, 3: 435, 4: 580, 5: 725}[level]


def used_price(new_price, condition):
    if not 50 <= condition <= 75:
        raise ValueError(condition)
    return round(new_price * (0.60 + 0.15 * (condition - 50) / 25))


@lru_cache(None)
def used_freight(season):
    return money(500000, season)


def resale_value(manufacturing_with_materials, condition):
    return round(manufacturing_with_materials * 0.60 * condition / 100)


ARM = None

def capacidade_fabrica(level):
    assert 1 <= level <= 10
    return 2 * level + 2

def slots(level):
    if ARM in ("F1","F123"):
        return capacidade_fabrica(level)
    return 1 if level <= 3 else 3 if level <= 6 else 4 if level <= 9 else 5

def unit_utility(condition, reliability, durability):
    return condition/100 * (reliability/65) * ((0.5+durability/100)/1.15)

def used_attributes_from_new(rng, new_attrs):
    # As faixas físicas variam por divisão e ciclo.
    a = new_attrs.copy()
    limits = a.pop("_limits", {})
    for key, f in limits.items():
        low = f["min"] if f["sentido"]=="+" else f["max"]
        a[key] = clip(low + .95*(a[key]-low),f["min"],f["max"])
    for key in ("confiabilidade","durabilidade"):
        a[key] = max(0,50-rng.uniform(5,15))
    a["complexidade"]=50
    a["condicao"]=rng.uniform(50,75)
    return a

def used_offer(state, month, rng):
    """Oito ofertas D59 por equipe."""
    names = [c for c in state["prices"] if c not in EXCLUDED]
    offers = []
    for n in range(8):
        c = names[int(rng.integers(len(names)))]
        from projects import limits
        cat=state["category"]
        fresh={a:d["faixas"][cat]["ref"] for a,d in CAT["componentes"][c].items()}
        fresh["_limits"]=limits(cat,(state["year"]-1)//5,c)
        attrs=used_attributes_from_new(rng,fresh)
        hp=attrs["condicao"]
        offers.append(
            dict(
                component=c,
                month=month,
                number=n,
                kind="usada",
                days=2,
                condition=hp,
                reliability=attrs["confiabilidade"], durability=attrs["durabilidade"],
                attrs=attrs,
                price=used_price(state["prices"][c], hp),
                freight=used_freight(state["year"]),
            )
        )
    return offers


def sourcing_choice(state, need, day):
    """Custo por condição útil. O desempate compara todos com o mínimo."""
    feasible = []
    for o in state["options"]:
        if o["component"] in EXCLUDED and o["kind"]!="fabrica": continue
        if o["component"] != need["component"] or day + o["days"] > need["deadline"]:
            continue
        if o["kind"] == "usada" and (
            o["component"] in EXCLUDED or o["month"] != state["month"]
        ):
            continue
        utility = unit_utility(o["condition"],o["reliability"],o.get("durability",50))
        total = o["price"] + o.get("freight", 0)
        outlay = total - o.get("stock_credit", 0)
        if utility > 0 and outlay <= o.get("limit", math.inf):
            feasible.append((total / utility, outlay, o))
    if not feasible:
        return None
    best = min(v[0] for v in feasible)
    return min(
        (v for v in feasible if v[0] == best or v[0] < 1.01 * best),
        key=lambda v: (v[1], v[0]),
    )[2]


def current_version(state, component):
    """Biblioteca única. Uma posição D09 sem projeto tem retorno vazio."""
    return state["versions"].get(component) or {}


def performance(version, catalog):
    return fmean(
        (version[k] - a["min"] if a["sentido"] == "+" else a["max"] - version[k])
        / (a["max"] - a["min"])
        for k, a in catalog.items()
    )


def adapted_version(version, catalog_old, catalog_new):
    """Catálogos do componente já resolvidos para a divisão."""
    v = dict(version)
    for k, b in catalog_new.items():
        a = catalog_old[k]
        up = a["sentido"] == "+"
        p = (v[k] - a["min"] if up else a["max"] - v[k]) / (a["max"] - a["min"])
        assert -1e-10 <= p <= 1 + 1e-10
        half = clip(p, 0, 1) * 0.5 * (b["max"] - b["min"])
        v[k] = clip(b["min"] + half if up else b["max"] - half, b["min"], b["max"])
    v["confiabilidade"] = round(0.6 * version["confiabilidade"], 1)
    return v


@lru_cache(None)
def test_cost(kind, scope, owner, category, season):
    if scope not in ("carro", "projeto") or (kind != "sc" and scope != "carro"):
        raise ValueError((kind, scope))
    if owner not in ("proprio", "externo"):
        raise ValueError(owner)
    fee = {"sc": (10000, 25000), "tunel": (20000, 50000), "pista": (40000, 40000)}[
        kind
    ][owner == "externo"]
    return money(fee * 100 * (1, 3, 8)[index(category)], season)


@lru_cache(None)
def _opening_layout(category):
    import numpy as np

    starts = {}
    lo = []
    span = []
    refs = []
    idx = []
    sign = []
    for c, attrs in CAT["componentes"].items():
        if category == "B" and c in ("ers", "turbo"):
            continue
        starts[c] = len(lo)
        lo.extend((55, 55, 40))
        span.extend((20, 20, 20))
        for key, d in attrs.items():
            f = d["faixas"][category]
            r = f["ref"]
            up = d["sentido"] == "+"
            left = (
                max(f["min"], 0.92 * r)
                if up
                else max(f["min"], (r + f["min"]) / 2, 0.96 * r)
            )
            right = min((r + f["max"]) / 2, 1.04 * r) if up else min(f["max"], 1.08 * r)
            refs.append(r)
            idx.append(len(lo))
            sign.append(1 if up else -1)
            lo.append(left)
            span.append(right - left)
    return (
        starts,
        np.array(lo),
        np.array(span),
        np.array(refs),
        np.array(idx),
        np.array(sign),
    )


def offer_attributes(category, component, rng):
    """Mesmo fluxo D10. Só materializar o tipo oferecido quando o equilíbrio já é seguro."""
    starts, lo, span, refs, idx, sign = _opening_layout(category)
    seq = rng.random(len(lo))
    values = lo + seq * span
    # Longe da fronteira, contabilizar o pior erro de arredondamento dos índices.
    if (
        abs(((values[idx] / refs - 1) * sign).mean()) + 0.05 * (1 / refs).mean()
        >= 0.015
    ):

        class Replay:
            it = iter(seq.tolist())

            def uniform(self, a, b):
                return a + (b - a) * next(self.it)

        return opening_attributes(category, Replay())[component]
    i = starts[component]
    a, b, c = values[i : i + 3].tolist()
    attrs = dict(
        confiabilidade=round(a, 1),
        durabilidade=round(b, 1),
        complexidade=round(c, 1),
        condicao=100.0,
    )
    for j, (key, d) in enumerate(CAT["componentes"][component].items(), i + 3):
        r = d["faixas"][category]["ref"]
        x = r + (float(values[j]) - r)
        attrs[key] = round(x, 1) if d["unidade"] == "indice" else x
    return attrs
