import industria30 as revision
"""Mercado comum. Cada pessoa mantém identidade, contrato e atributos individuais."""

from collections import defaultdict
from statistics import fmean

import numpy as np

import model as m

ATTR = [
    s.split()
    for s in (
        "aerodinamica carroceria potencia hibrido transmissao chassi_suspensao auxiliares inovacao precisao produtividade",
        "acerto estrategia analise_dados comunicacao",
        "precisao velocidade montagem reparo",
        "velocidade precisao trabalho_equipe manutencao",
        "negociacao relacionamento imagem",
        "planejamento contratos",
        "treinamento observacao mentoria",
        "velocidade classificacao consistencia ultrapassagem defesa frenagem reflexos controle_pneus gestao_combustivel gestao_energia chuva resistencia_fisica concentracao feedback_tecnico adaptabilidade aprendizado",
    )
]
POLICY = [
    (2, 50, 25, 15, 5, 5, 115, 2),
    (5, 35, 25, 25, 5, 10, 100, 1),
    (1, 45, 15, 30, 5, 5, 130, 2),
    (3, 30, 20, 15, 30, 5, 105, 3),
    (4, 30, 15, 20, 5, 30, 120, 2),
    (3, 35, 20, 20, 10, 15, 110, 2),
]


def stream(seed, year, event, entity):
    return np.random.default_rng(
        np.random.SeedSequence(seed, spawn_key=(year, event, entity))
    )


class Person:
    def __init__(self, uid, role, r, team=None, junior=False):
        self.uid = uid
        self.role = role
        self.left = self.salary = self.starts = self.paid = self.points = (
            self.months
        ) = 0
        self.reserve = False
        self.experience = {}
        self.school = None
        pilot = role == 7
        n = len(ATTR[role])
        if team is not None:
            self.age = int(r.integers(18, 36) if pilot else r.integers(20, 56))
            a = np.clip(r.normal((40, 52, 62)[team.i], 8) + r.uniform(-6, 6, n), 5, 95)
            if role == 0 and r.random() < 0.3:
                a[:7] -= 5
                a[r.integers(7)] += 20
                a = np.clip(a, 5, 95)
            p = np.minimum(100, a + r.uniform(0, 5 if self.age > 35 else 25, n))
            self.left = int(r.integers(1 if team.age else 2, 4))
        else:
            young = junior or r.random() < 0.8
            self.age = int(
                r.integers(16, 18)
                if junior
                else r.integers(18, 22)
                if young and pilot
                else r.integers(20, 29)
                if young
                else r.integers(30, 46)
            )
            a = r.uniform(20, 55, n) if young else r.uniform(35, 70, n)
            if r.random() < 0.05:
                p = np.minimum(100, a + r.uniform(10, 45, n))
                main = 3 if pilot else 7 if role == 0 else n
                p[:main] = r.uniform(86, 100, main)
            else:
                p = np.minimum(
                    85, a + (r.uniform(10, 45, n) if young else r.uniform(0, 10, n))
                )
        self.a = dict(zip(ATTR[role], a.tolist()))
        self.p = dict(zip(ATTR[role], p.tolist()))
        self.refresh()

    def refresh(self):
        role = m.ROLES[self.role]
        self.potential = m.market_value(role, self.p, 30, None)
        self.value = m.market_value(role, self.a, self.age, self.potential)

    def reference(self, t, reserve=False):
        return m.salary_reference(
            "piloto_reserva" if reserve else m.ROLES[self.role], self.value, t
        )

    def age_up(self, r, top=False, mentor=50, training=None):
        pilot = self.role == 7
        age = self.age
        if pilot:
            gain = (
                6
                if age <= 20
                else 4
                if age <= 25
                else 3
                if age <= 30
                else 2
                if age <= 35
                else 1
            )
            gain *= (
                0.5 + training / 100
                if training is not None
                else self.starts / 24 * (0.9 + 0.002 * mentor if age <= 23 else 1)
            )
        else:
            gain = (
                (
                    4
                    if age <= 25
                    else 3
                    if age <= 35
                    else 2
                    if age <= 45
                    else 1
                    if age <= 55
                    else 0
                )
                * self.months
                / 12
            )
        if gain:
            for attr, v in self.a.items():
                self.a[attr] = min(self.p[attr], v + gain * (0.5 + 0.5 * r.random()))
        if pilot and age >= 33:
            for attr in ("reflexos", "resistencia_fisica"):
                self.a[attr] = max(0, self.a[attr] - int(r.integers(1, 4)))
        elif age >= 60 and self.role in (0, 2, 3):
            k = "produtividade" if not self.role else "velocidade"
            self.a[k] = max(0, self.a[k] - 1)
        assert (
            all(0 <= v <= self.p[k] <= 100 for k, v in self.a.items())
            and 0 <= self.left <= 5
            and age >= 16
        )
        self.age += 1
        self.months = self.starts = self.points = 0
        self.left = max(0, self.left - 1)
        self.refresh()
        chance = m.retirement_prob(
            "piloto" if pilot else "funcionario",
            age,
            self.reserve or not self.left,
            top,
        )
        return (not pilot or not self.left or age >= 40) and r.random() < chance


def stats(t, changed=None):
    if changed is None:
        t.skill = [None] * 8
    for role, group in enumerate(t.staff):
        if changed is not None and changed != role:
            continue
        t.skill[role] = {
            a: fmean(p.a[a] for p in group) if group else 0 for a in ATTR[role]
        }
    t.pay = [sum(p.salary for p in group) for group in t.staff]
    t.wage = sum(t.pay) + len(t.school) * t.cost(15000)
    t.inside = sum(t.pay[:4])


class Market:
    def __init__(self, seed, teams):
        self.seed = seed
        self.uid = 0
        self.free = [[] for _ in range(8)]
        for t in teams:
            t.staff = [[] for _ in range(8)]
            t.school = []
            for role, n in enumerate(list(m.initial_staff_counts(t.c, t.f).values())):
                for j in range(n):
                    p = self.new(0, role, t)
                    p.reserve = role == 7 and j == 2
                    p.salary = p.reference(1, p.reserve)
                    t.staff[role].append(p)
            stats(t)

    def new(self, y, role, team=None, junior=False):
        self.uid += 1
        return Person(self.uid, role, stream(self.seed, y, 30, self.uid), team, junior)

    def open(self, teams, y):
        self.new_count = self.high = 0
        for role, pool in enumerate(self.free):
            need = sum(len(t.staff[role]) for t in teams)
            for _ in range(m.market_top_up({role: need}, {role: len(pool)})[role]):
                p = self.new(y, role)
                pool.append(p)
                self.new_count += 1
                self.high += p.potential > 85
        self.juniors = [self.new(y, 7, junior=True) for _ in teams]
        for t in teams:
            t.hires = [0, 0]
            stats(t)

    def bids(self, teams, month):
        # Propostas simultâneas no primeiro turno do mês. Resposta no turno seguinte.
        teams = sorted(teams, key=lambda t: t.id)
        offers = defaultdict(list)
        owners = {}
        for t in teams:
            for group in t.staff:
                for p in group:
                    owners[p] = t
        for t in sorted(teams, key=lambda x: x.id):
            caps = list(m.initial_staff_counts(t.c, t.f).values())
            if revision.rules.d115:
                caps[0]=revision.hiring_limit(t.f,m.FAC[7:])
            r = t.market_rng
            salary, years = t.policy[-2:]
            if (
                not t.due
                and not t.recovery
                and t.optional(t.cost(15000))
                and len(t.school) < min(4, t.f["treinamento"])
                and t.budget[3] >= t.cost(15000)
                and self.juniors
            ):
                j = max(self.juniors, key=lambda p: p.value)
                self.juniors.remove(j)
                j.school = t
                t.school.append(j)
                stats(t)
            for role, group in enumerate(t.staff):
                pilot = role == 7
                vacancy = len(group) < caps[role]
                if not vacancy and (not group or t.due or month != 0):
                    continue
                if vacancy and (not caps[role] or (t.due and not (pilot or not group))):
                    continue
                reserve = pilot and sum(not p.reserve for p in group) >= 2 and vacancy
                worst = (
                    None
                    if vacancy
                    else min(
                        (p for p in group if not p.reserve),
                        key=lambda p: p.value,
                        default=None,
                    )
                )
                if not vacancy and worst is None:
                    continue
                pool = self.free[role]
                choices = [
                    pool[int(r.integers(len(pool)))] for _ in range(min(4, len(pool)))
                ]
                if month == 0:
                    rival = teams[(t.id + int(r.integers(1, 42))) % 42].staff[role]
                    if rival:
                        choices.append(rival[r.integers(len(rival))])
                    if pilot:
                        choices.extend(p for p in pool if p.school is t)
                choices = [
                    p for p in choices if month or p.school is None or p.school is t
                ]
                t.audit["observados"] += len(set(choices))
                t.audit["universo"] += len(pool)
                if not choices:
                    continue
                error = max(1, 5 * (1 - t.skill[6]["observacao"] / 100))

                def estimate(p, r=r, error=error):
                    return p.value + (
                        0.25 * r.uniform(-error, error) if p.age <= 23 else 0
                    )

                p = (
                    max(choices, key=estimate)
                    if t.profile != 6
                    else choices[r.integers(len(choices))]
                )
                if worst and estimate(p) < estimate(worst) + 3:
                    continue
                ref = p.reference(t.year, reserve)
                bid = m.pct(ref, salary)
                if worst and (t.cash - bid * 12 < t.reserve or bid > t.budget[2]):
                    continue
                score = m.offer_score(
                    bid,
                    ref,
                    t.rep,
                    years,
                    p.age,
                    reserve,
                    0.001 * (t.skill[5]["contratos"] - 50),
                    r.uniform(0.97, 1.03),
                )
                offers[p].append(
                    (score, bid, t.rep, r.random(), t.id, years, reserve, worst)
                )
        return offers, owners

    def resolve(self, teams, month, offers, owners):
        teams = sorted(teams, key=lambda t: t.id)
        for p, options in sorted(offers.items(), key=lambda x: x[0].uid):
            score, bid, _, _, tid, years, reserve, worst = max(options)
            t = teams[tid]
            role = p.role
            old = owners.get(p)
            current = None
            fee = 0
            if old:
                if p not in old.staff[role]:
                    continue
                current = m.offer_score(
                    p.salary,
                    p.reference(t.year, p.reserve),
                    old.rep,
                    p.left,
                    p.age,
                    p.reserve,
                )
                fee = m.pct(p.salary * (12 * p.left - month), 25)
            elif p.school and p.school is not t:
                fee = m.academy_transfer_fee(p.paid)
            if not m.accepts(score, current):
                continue
            group = t.staff[role]
            if (t.due or t.recovery) and (worst or (group and role != 7)):
                continue
            if worst and worst not in group:
                continue
            severance = (
                m.pct(worst.salary * (12 * worst.left - month), 25) if worst else 0
            )
            if worst and t.cash - bid * 12 - fee - severance < t.reserve:
                continue
            if fee + severance > t.cash or (
                role < 4
                and (bid + t.inside) * (11 - month) + bid + t.fuel * 4 > t.cap - t.spent
            ):
                continue
            t.spend(fee + severance, False, "contratacoes")
            if old:
                old.staff[role].remove(p)
                old.receive(fee)
                stats(old, role)
            else:
                self.free[role].remove(p)
                if p.school:
                    p.school.receive(fee)
                    p.school = None
            if worst:
                group.remove(worst)
                worst.left = 0
                self.free[role].append(worst)
            # Contrato começa no segundo turno. Primeiro mês proporcional.
            remaining = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[month]
            t.audit["D_" + m.ROLES[role]] += round(bid * (remaining - 3) / remaining)
            t.invoice(
                "salario",
                round(bid * (remaining - 3) / remaining),
                t.month_day + 3,
                role < 4,
                creditor=p,
            )
            p.salary = bid
            p.left = years
            p.reserve = reserve
            group.append(p)
            group.sort(key=lambda p: p.reserve)
            t.hires[int(role == 7)] += 1
            stats(t, role)
            t.protected = (11 - month) * t.inside + t.fuel * 4

    def close(self, teams, y):
        top = set()
        for cat in "BSG":
            top.update(
                sorted(
                    [p for t in teams if t.c == cat for p in t.staff[7]],
                    key=lambda p: (-p.points, p.uid),
                )[:5]
            )
        seen = set()

        def age(p, t=None, academy=False):
            assert p.uid not in seen
            seen.add(p.uid)
            return p.age_up(
                stream(self.seed, y, 31, p.uid),
                p in top,
                t.skill[6]["mentoria"] if t else 50,
                t.skill[6]["treinamento"] if academy else None,
            )

        for i, pool in enumerate(self.free):
            self.free[i] = [p for p in pool if not age(p)]
        for t in teams:
            # Ofertas de continuidade antes de recompor o mercado no novo ano.
            salary, term = t.policy[-2:]
            committed = sum(p.salary for g in t.staff[:4] for p in g if p.left > 1)
            for role, group in enumerate(t.staff):
                keep = []
                for p in group:
                    if age(p, t):
                        t.audit["aposentadoria_" + str(role)] += 1
                        continue
                    if (
                        not p.left
                        and not t.due
                        and t.cash >= t.reserve
                        and t.year < 100
                    ):
                        ref = p.reference(y + 1, p.reserve)
                        bid = m.pct(ref, salary)
                        score = m.offer_score(
                            bid,
                            ref,
                            t.rep,
                            term,
                            p.age,
                            p.reserve,
                            0.001 * (t.skill[5]["contratos"] - 50),
                            t.market_rng.uniform(0.97, 1.03),
                        )
                        if m.accepts(score, None) and (
                            role >= 4
                            or (committed + bid) * 12 <= m.first_year_cap(t.c, 1, y + 1)
                        ):
                            p.left = term
                            p.salary = bid
                            if role < 4:
                                committed += bid
                    if p.left:
                        keep.append(p)
                    else:
                        self.free[role].append(p)
                t.staff[role] = keep
            for p in t.school[:]:
                age(p, t, True)
                if p.age >= 24:
                    t.school.remove(p)
                    self.free[7].append(p)
