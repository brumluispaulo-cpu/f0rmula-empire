from registro32 import emitir
import industria30 as revision
import industrial as ind
import commerce as trade
"""Piloto restrito. Executar da pasta do experimento."""

import csv
import planning, metrics
from collections import Counter
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import model as m
import sourcing as src
from engineering import DATA, Car, develop, opening, service
from people import POLICY, Market, stats, stream
from race import DAYS, FIRST, MONTHS, event

M = m.M
GRID = (16, 14, 12)
BUILD = m.BUILD
MAINT = dict(zip(m.FAC, (5, 12, 8, 3, 20, 15, 4, 6, 5, 8, 7, 5, 6, 4)))
INCREMENT = m.INCREMENT
TERM = (15, 20, 25, 30, 40, 50, 60, 75, 90, 120)


@lru_cache(None)
def cost(usd, y):
    return m.money(usd * 100, y)


def worth(f):
    return sum(BUILD[k] * 1000 * sum(INCREMENT[:n]) for k, n in f.items())


def allocation(policy, cash, reserve, planning, noise):
    free = max(0, round(cash * (1 + noise * 0.15 * (1 - planning / 100))) - reserve)
    free = min(free, max(0, cash - reserve))
    return [free * q // 100 for q in policy[1:6]]


def initial(seed):
    profiles = list(range(6)) * 7
    profiles.remove(5)
    stream(seed, 0, 1, 0).shuffle(profiles)
    profiles.insert(0, 5)
    for i, c in enumerate("BSG"):
        ages = m.age_distribution(c, stream(seed, 0, 2, i))
        if i == 0:
            ages.remove(0)
            ages.insert(0, 0)
        ranks = list(range(1, 1 + sum(bool(a) for a in ages)))
        stream(seed, 0, 3, i).shuffle(ranks)
        for age in ages:
            yield c, age, profiles.pop(0), ranks.pop() if age else 12


def recovery_outcome(cash, required, eligible):
    if cash < required:
        return "fim"
    return "rebaixamento" if eligible else "recuperacao"


class Team:
    def __init__(self, seed, arm, uid, c, age, profile, rank):
        self.observer = None
        self.seed = seed
        self.arm = arm
        self.id = uid
        self.c = self.cohort = c
        self.age = self.start_age = age
        self.rank = rank
        self.f = m.facility_increments(
            m.PROFILES[profile], c, age, stream(seed, 0, 4, uid)
        )
        for name in m.FAC[:4]:
            self.f[name] += 1 + 2 * m.index(c)
        if revision.rules.d117:
            self.f=revision.centers(self.f,c,m.FAC[7:])
        self.profile = 6 if arm == 3 and profile == 5 else profile
        self.fines = []
        self.original = None
        self.calm = 0
        self.recovery = False
        self.commitment = 0
        self.reserve = 0
        self.materials = 0
        self.rep = 10
        self.access = 0
        self.due = []
        self.loans = []
        self.cars = [Car(uid, j) for j in range(2)]
        self.spares = []
        self.prizes = []
        self.variant = "V2"
        self.market_arm = "C1"
        for car in self.cars:
            car.spares = self.spares
        self.knowledge = {}
        self.switched = False
        self.year = 1
        self.set_cat()
        self.balance = m.opening_balance(c, age, self.f, 1)
        self.cash = self.balance["cash"] + self.balance["day1_payment"]
        self.capital = self.cash
        self.term = 0
        self.sponsors = [None] * 7
        self.investor = 0
        self.first = True
        self.early = self.ever_crisis = self.ever_failed = self.bad = self.rich = (
            self.career
        ) = False
        self.gold = c == "G"
        self.work = None
        self.mark = 0
        self.last = 0

    def set_cat(self):
        self.i = m.index(self.c)
        self.mult = (1, 3, 8)[self.i]
        self.grid = GRID[self.i]

    def cost(self, x):
        return cost(x, self.year)

    def receive(self, amount, item="R_transferencias"):
        assert amount >= 0
        emitir(self,"entrada",item,amount,self.cash)
        self.cash += amount
        self.inflow += amount
        self.audit[item] += amount

    def optional(self, amount):
        if (
            self.id == 0
            and self.cash >= amount
            and self.cash - amount < self.commitment
        ):
            self.audit["proxy_alertas"] += 1
            self.audit["proxy_valor"] += amount
        return not self.recovery and self.cash - amount > self.reserve

    def spend(self, amount, inside=True, item=None):
        assert amount >= 0
        if amount > self.cash or (inside and amount > self.available()):
            emitir(self,"recusa",item,amount,self.cash,self.available())
            return False
        emitir(self,"saida",item,amount,self.cash,inside)
        self.cash -= amount
        self.outflow += amount
        if item:
            self.audit["D_" + item] += amount
        if inside:
            self.spent += amount
        return True

    def available(self):
        return min(self.cash, self.cap - self.spent - self.protected)

    def invoice(self, kind, amount, day, inside=False, creditor=None):
        if not amount:
            return
        if inside:
            assert self.spent + amount <= self.cap
            self.spent += amount
        emitir(self,"fatura",kind,amount,day,getattr(creditor,"uid",None))
        self.due.append(
            dict(
                credor=creditor,
                tipo=kind,
                valor=amount,
                vencimento=(self.year - 1) * 365 + day,
            )
        )

    def borrow(self, amount, n):
        if amount <= 0:
            return
        self.receive(amount, "R_credito")
        self.borrowed += amount
        self.loans.append([amount, n, round(amount * 0.01 / (1 - 1.01 ** (-n)))])

    def settle(self, day):
        self.last_settle = day
        now = (self.year - 1) * 365 + day
        if not self.due:
            self.delay = -1
            return
        oldest = min(o["vencimento"] for o in self.due)
        if now - oldest >= 90:
            if not self.crisis:
                for o in self.due:
                    self.audit["vencido_" + o["tipo"]] += o["valor"]
                self.audit[
                    "gatilho_" + min(self.due, key=lambda o: o["vencimento"])["tipo"]
                ] += 1
            self.crisis = True
        self.due = m.payment_order(self.due)
        goal=sum(o["valor"] for o in self.due)
        if goal>self.cash: trade.before_credit(self,day,goal)
        need=goal-self.cash
        if need > 0:
            self.borrow(
                min(need, m.pct(self.guarantee, 30) - sum(l[0] for l in self.loans)), 24
            )
        for o in self.due:
            paid = min(o["valor"], self.cash)
            self.spend(paid, False)
            if "student" in o:
                o["student"].paid += paid
            o["valor"] -= paid
            if not self.cash:
                break
        self.due = [o for o in self.due if o["valor"]]
        self.delay = max((now - o["vencimento"] for o in self.due), default=-1)
        self.crisis |= self.delay >= 90
        if self.delay >= 30:
            self.mark = 0
        if self.delay >= 120:
            self.insolvent = True
            if self.id == 0 and not self.career:
                self.career = "fim" if self.c == "B" else "pendente"
            basic = {
                k: min(self.f[k], 1 + 2 * self.i) if k in m.FAC[:4] else 0
                for k in self.f
            }
            self.receive(
                self.cost(0.6 * max(0, worth(self.f) - worth(basic))), "R_liquidacao"
            )
            trade.before_credit(self,day,sum(o["valor"] for o in self.due))
            self.f = basic
            self.work = None
            self.rep = max(0, self.rep - 10)
            balance = sum(o["valor"] for o in self.due)
            self.borrow(balance - self.cash, 36)
            if not self.spend(balance, False):
                raise ArithmeticError
            self.due = []
            self.delay = -1

    def reputation(self, n):
        factor = (
            (1, 1.25, 1.5, 1.75, 2)[self.mark] * (0.9 + 0.002 * self.skill[4]["imagem"])
            if n > 0
            else (1.5, 1.25, 1, 0.75, 0.5)[self.mark]
        )
        self.rep = m.clip(self.rep + n * factor)

    def contracts(self):
        r = stream(self.seed, self.year, 5, self.id)
        i = self.i
        self.ignored = 0
        if not self.term:
            self.audit["renovacao_60"]=sum(n for d,n,v in getattr(self,"sales",[]) if d>=(self.year-1)*365-60)
            free = (
                self.cash
                - sum(o["valor"] for o in self.due)
                - self.wage
                - 2 * self.gp_cost
            )
            self.ignored = min(free, self.capital) if self.first else 0
            self.reducer = (
                100
                if self.arm == 2
                else m.reducer_pct(free, self.normal, self.first, self.capital)
            )
            k = int(r.integers(3 + int(self.rep >= 30) + int(self.rep >= 50)))
            base = ((6, 18, 48) if self.arm == 1 else (8, 21, 48))[i]
            self.investor = self.cost(base * (2 + k) * 5000 * self.reducer)
            self.target = ((12, 11, 9), (9, 8, 7), (6, 5, 5), (3, 3, 2), (1, 1, 1))[k][
                i
            ]
            self.term = int(r.integers(1, 6))
            self.first = False
        self.receive(self.investor, "R_investidor")
        self.receive(self.cost((3500000, 8100000, 16000000)[i]), "R_tv")
        self.term -= 1
        self.guarantee = self.investor
        self.slots = [0] * 48
        self.finals = []
        for j, sp in enumerate(self.sponsors):
            if not sp or sp[0] == 0:
                if self.year > 1 and r.random() > m.clip(
                    0.62
                    + 0.0025 * self.rep
                    + 0.002 * (self.skill[4]["relacionamento"] - 50),
                    0,
                    1,
                ):
                    continue
                base = ((3, 9, 25) if not j else (0.6, 1.8, 5))[i]
                value = self.cost(
                    base
                    * 1e6
                    * (0.75 + 0.005 * self.rep)
                    * (0.95 + 0.001 * self.skill[4]["negociacao"])
                )
                sp = [
                    int(r.integers(1, 4)),
                    value,
                    m.clip(self.rank + j % 3 - 1, 1, self.grid),
                ]
                self.sponsors[j] = sp
            sp[0] -= 1
            sign, slots, end = m.sponsor_schedule(self.c, sp[1])
            assert sign + sum(slots) + end == sp[1]
            self.receive(sign, "R_assinatura")
            self.guarantee += sign
            self.slots = [x + y for x, y in zip(self.slots, slots)]
            self.finals.append((end, sp[2]))

    def begin(self, y):
        self.year = y
        self.last_settle = 0
        self.marketing_paid_until = -1
        self.mark = 0
        self.paid_month = -1
        if self.career == "rebaixamento":
            self.career = False
        self.set_cat()
        self.audit = Counter()
        self.audit["atraso_inicial"] = sum(o["valor"] for o in self.due)
        self.reset_reason = (
            "regulamento"
            if y > 1 and y % 5 == 1
            else "mudanca_divisao"
            if self.switched
            else "abertura"
            if y == 1
            else "desgaste"
        )
        self.before = self.cash
        self.inflow = self.outflow = self.spent = self.borrowed = self.protected = 0
        self.points = self.starts = self.participation = self.breaks = (
            self.incidents
        ) = self.projects = self.built = 0
        self.insolvent = self.crisis = False
        self.delay = -1
        self.normal = m.first_year_cap(self.c, 1, y)
        self.cap = m.first_year_cap(self.c, self.age, y)
        self.market_rng = stream(self.seed, y, 6, self.id)
        self.ai = stream(self.seed, y, 7, self.id)
        self.policy = POLICY[
            self.profile if self.profile < 6 else int(self.ai.integers(6))
        ]
        self.base_cap = (25, 75, 200)[self.i] * M
        self.logistics = m.logistics_cost(self.c, "E1", self.base_cap, y)
        self.fuel = self.cost(
            (25, 75, 200)[self.i] * 1e6 * (0.02, 0.02625, 0.03)[self.i] / 24
        )
        self.tyre_price = sum(
            self.cost(v * self.mult) * n
            for v, n in zip((2950, 2800, 2385, 2800, 2950), (2, 2, 3, 4, 4))
        )
        self.gp_cost = self.logistics + self.fuel + 2 * self.tyre_price
        if not self.age and not self.spend(
            self.balance["day1_payment"], False, "abertura"
        ):
            raise ArithmeticError
        self.contracts()

        # Fornecedor anual, material médio para um lote de duas peças por carro.
        self.protected = 12 * self.inside + 24 * self.gp_cost
        lot = max(0, 4 * (2 + self.i) - self.materials)
        planning.begin(self)
        trade.begin(self)
        opening(self)
        src.opening(self)
        lot = min(lot, max(0, src.capacity(self) - src.occupied(self)))
        self.maintenance = self.cost(
            sum(v * MAINT[k] * 1000 for k, v in self.f.items())
        )
        self.commitment = self.forecast(0, 0) + service(self, 0, DAYS[0], quote=True)
        self.reserve = self.commitment + self.policy[0] * (self.wage + self.maintenance)
        if (
            not self.due
            and self.optional(self.cost(15000 * lot))
            and self.spend(self.cost(15000 * lot), item="materiais")
        ):
            ind.row(self)["compras_lote"]+=lot
            self.materials += lot
        self.switched = False

    def pay_fine(self, day):
        amount = self.fines.pop(0)
        self.audit["D_multas"] += amount
        self.invoice("multa", amount, day)

    def locks(self, lower=False):
        i = self.i - int(lower)
        year = self.year + int(lower)
        base = (25, 75, 200)[i] * 1e6
        return dict(
            days=DAYS,
            variant=self.variant,
            e1=m.logistics_cost("BSG"[i], "E1", (25, 75, 200)[i] * M, year),
            fuel=cost(base * (0.02, 0.02625, 0.03)[i] / 24, year),
            tyre_price=self.tyre_price
            if not lower
            else sum(
                cost(v * (1, 3)[i], year) * n
                for v, n in zip((2950, 2800, 2385, 2800, 2950), (2, 2, 3, 4, 4))
            ),
            marketing=[
                cost(base * (0.05, 0.075, 0.10)[i] / 24 * (1 + k * 0.5), year)
                for k in range(5)
            ],
            level=0 if lower else self.mark,
            delay=self.delay,
            marketing_paid_until=-1 if lower else self.marketing_paid_until,
        )

    def minimum(self, day, gp, circuit=False):
        state = self.locks()
        if circuit:
            state["dispatched"] = DAYS[gp]
        cutoff = (DAYS[gp + 1] if gp < 23 else 365) if circuit else DAYS[gp]
        due = [
            dict(
                tipo=o.get("tipo", "fornecedor"),
                valor=o["valor"],
                vencimento=o.get("vencimento", 0) - 365 * (self.year - 1),
            )
            for o in self.due
        ]
        # Obrigações mensais ainda não faturadas, sem duplicar o mês liquidado.
        balances = [loan[0] for loan in self.loans]
        for j in range(self.paid_month + 1, 12):
            if FIRST[j] >= cutoff:
                break
            n = j - self.paid_month - 1
            loans = 0
            for k, (_, months, payment) in enumerate(self.loans):
                if months <= n:
                    continue
                balances[k] += m.pct(balances[k], 1)
                installment = payment if months > n + 1 else balances[k]
                balances[k] -= installment
                loans += installment
            fine = j - max(1, self.paid_month + 1)
            for kind, amount in (
                ("salario", self.wage),
                ("manutencao", self.maintenance),
                ("fornecedor", len(self.school) * self.cost(15000)),
                ("parcela", loans),
                ("multa", self.fines[fine] if 0 <= fine < len(self.fines) else 0),
            ):
                due.append(dict(tipo=kind, valor=amount, vencimento=FIRST[j]))
        return m.minimum_to_run(dict(state, next_gp=cutoff, obligations=due), day)

    def forecast(self, day, first_month, lower=False):
        i = self.i - int(lower)
        cat = "BSG"[i]
        year = self.year + int(lower)
        mult = (1, 3, 8)[i]
        parts = 0
        for c, v in self.versions.items():
            v = v or self.estimates[c]
            if cat == "B" and c in ("ers", "turbo"):
                continue
            _, _, fab, _, _, mat, life, _ = DATA[c]
            units = mat + i * (2 if c in ("motor", "chassi") else 1)
            price = cost(fab * 1000 * mult + units * 15000, year)
            parts += 990 * price / m.theoretical_life(life, v["durabilidade"], cat)
        flows = [(d, round(parts)) for d in DAYS]
        maintenance = cost(sum(v * MAINT[k] * 1000 for k, v in self.f.items()), year)
        for j in range(first_month, 12):
            flows.append(
                (
                    FIRST[j],
                    self.wage
                    + maintenance
                    + sum(l[2] for l in self.loans if l[1] > j - first_month),
                )
            )
        flows.append((day, sum(self.fines) + sum(o["valor"] for o in self.due)))
        return m.committed_reserve(dict(self.locks(lower), flows=flows), day)

    def prevent(self,day):
        trade.before_credit(self,day,self.commitment)
        need = min(
            self.commitment - self.cash,
            m.pct(self.guarantee, 30) - sum(l[0] for l in self.loans),
        )
        if need <= 0:
            return
        room = (
            (
                self.guarantee
                + sum(self.slots)
                + self.cost((3500000, 8100000, 16000000)[self.i])
            )
            // 12
            - self.wage
            - self.maintenance
            - sum(l[2] for l in self.loans)
            - max(self.fines, default=0)
        )
        for n in (12, 24, 36):
            payment = round(need * 0.01 / (1 - 1.01 ** (-n)))
            if payment <= room:
                self.borrow(need, n)
                self.audit["preventivo_" + str(n)] += need
                return

    def plan(self, mo, paid=False):
        day = FIRST[mo]
        if self.work and self.work[0] <= day:
            self.f[self.work[1]] += 1
            self.work = None
        self.maintenance = self.cost(
            sum(v * MAINT[k] * 1000 for k, v in self.f.items())
        )
        nxt = next((x for x in DAYS if x >= day), 365)
        self.required = service(self, day, nxt, quote=True)
        if self.profile == 6:
            self.policy = POLICY[int(self.ai.integers(6))]
        self.commitment = self.forecast(day, mo + int(paid)) + self.required
        if paid and self.commitment > self.cash:
            self.prevent(day)
            self.commitment = self.forecast(day, mo + 1) + self.required
        self.reserve = self.commitment + self.policy[0] * (self.wage + self.maintenance)
        args = (
            self.policy,
            self.cash,
            self.reserve,
            self.skill[5]["planejamento"],
            self.ai.uniform(-1, 1),
        )
        self.budget = self.decide(args[-1])
        assert sum(self.budget) <= max(
            0,
            round(self.cash * (1 + args[-1] * 0.15 * (1 - args[3] / 100)))
            - self.reserve,
        )
        if self.id == 0:
            from copy import copy

            peer = copy(self)
            peer.id = 42
            assert peer.decide(args[-1]) == self.budget

    def decide(self, noise):
        return allocation(
            self.policy, self.cash, self.reserve, self.skill[5]["planejamento"], noise
        )

    def month(self, mo, market):
        day = FIRST[mo]
        self.month_day = day
        for group in self.staff:
            for p in group:
                p.months += 1

        for role, value in zip(m.ROLES, self.pay):
            self.audit["D_" + role] += value
        for role, group in enumerate(self.staff):
            for person in group:
                self.invoice("salario", person.salary, day, role < 4, person)
        if self.fines and mo >= 1:
            self.pay_fine(day)
        for p in self.school:
            self.audit["D_academia"] += self.cost(15000)
            self.invoice("fornecedor", self.cost(15000), day)
            self.due[-1]["student"] = p
        self.audit["D_manutencao"] += self.maintenance
        self.invoice("manutencao", self.maintenance, day)
        for l in self.loans:
            interest = m.pct(l[0], 1)
            payment = l[2] if l[1] > 1 else l[0] + interest
            self.audit["D_juros"] += interest
            self.audit["D_principal"] += payment - interest
            self.invoice("parcela", payment, day)
            l[0] -= payment - interest
            l[1] -= 1
        self.loans = [l for l in self.loans if l[1]]
        self.paid_month = mo
        self.settle(day)
        if self.delay >= 30 and any(o["tipo"] == "salario" for o in self.due):
            affected = {id(o["credor"]) for o in self.due if o["tipo"] == "salario"}
            for role, group in enumerate(self.staff):
                for p in group[:]:
                    if id(p) in affected and self.market_rng.random() < 0.2:
                        group.remove(p)
                        p.left = 0
                        market.free[role].append(p)
            stats(self)
        self.protected = (11 - mo) * self.inside + sum(x >= mo for x in MONTHS) * (
            self.fuel * 12 // 10
        )
        self.plan(mo, True)
        count = MONTHS.count(mo)
        if count:
            base = (25, 75, 200)[self.i] * 1e6 * (0.05, 0.075, 0.10)[self.i] / 24
            self.mark = 0
            for level in range(0 if self.delay >= 30 or self.recovery else 4, -1, -1):
                price = self.cost(base * (1 + level * 0.5)) * count
                if (
                    (
                        self.optional(price)
                        if level
                        else self.cash - price >= self.required
                    )
                    and (price <= self.budget[4] or self.delay >= 30)
                    and self.spend(price, False, "marketing")
                ):
                    self.audit["marketing_pago"] += count
                    self.mark = level
                    self.marketing_paid_until = FIRST[mo + 1] - 1
                    break
            self.commitment = self.forecast(day, mo + 1) + self.required
            self.reserve = self.commitment + self.policy[0] * (
                self.wage + self.maintenance
            )
        if not self.due and not self.work and not self.recovery:
            options = []
            for k, n in self.f.items():
                if n >= (5 if k == "almoxarifado" else 10) or (
                    self.i == 0 and k == "centro_hibrido"
                ):
                    continue
                price = self.cost(BUILD[k] * 1000 * INCREMENT[n])
                if price <= self.budget[1] and self.optional(price):
                    options.append(
                        (
                            n + self.ai.random()
                            if self.profile != 6
                            else self.ai.random(),
                            k,
                            price,
                        )
                    )
            if options:
                _, k, price = min(options)
                if not self.spend(price, False, "obras"):
                    raise ArithmeticError
                self.work = (day + TERM[self.f[k]], k)
        nxt = next((x for x in DAYS if x >= day), 365)
        service(self, day, nxt)
        develop(self, day)

    def close(self, pos):
        self.rank = pos
        self.access += {1: 25, 2: 15, 3: 5}.get(pos, 0)
        self.receive(
            self.cost(
                (500000 + 3500000 * (self.grid - pos) / (self.grid - 1)) * self.mult
            ),
            "R_premios",
        )
        self.prizes = (self.prizes + [self.audit["R_premios"]])[-3:]
        for end, target in self.finals:
            self.receive(m.sponsor_final(end, target, pos), "R_final")
        adj = m.investor_settlement(self.investor, self.target, pos)
        if adj >= 0:
            self.receive(adj, "R_bonus_investidor")
        else:
            self.fines = m.fine_schedule(-adj)
            self.pay_fine(364)
        self.reputation(4 if pos < self.target else 2 if pos == self.target else -3)
        if pos == 1:
            self.reputation(5)
            for p in self.staff[7]:
                self.audit["D_piloto"] += p.salary
                self.invoice("salario", p.salary, 364, creditor=p)
        self.settle(364)
        self.ever_failed |= self.insolvent
        self.ever_crisis |= self.crisis
        assert (
            self.cash == self.before + self.inflow - self.outflow
            and 0 <= self.cash < 2**63
            and 0 <= self.spent <= self.cap
        )
        assert (
            0 <= self.rep <= 100
            and 0 <= self.term <= 5
            and 0 <= self.participation <= 24
            and self.starts <= 48
        )
        assert all(0 <= u.hp <= 100 for car in self.cars for u in car.units.values())

    def move(self, c):
        self.c = c
        self.set_cat()
        self.switched = True
        self.gold |= c == "G"
        self.access = self.term = 0
        self.sponsors = [None] * 7
        self.rank = round(self.grid / 2)
        for p in self.staff[0]:
            for k in list(p.a)[:7]:
                p.a[k] *= 0.8
            p.refresh()

    def record(self, market):
        return dict(
            seed=self.seed,
            arm="A" + str(self.arm),
            year=self.year,
            id=self.id,
            cohort=self.cohort,
            age0=self.start_age,
            category=self.c,
            profile=(m.PROFILES + ["ineficiente"])[self.profile],
            rank=self.rank,
            points=self.points,
            starts=self.starts,
            gps=self.participation,
            opening=self.before,
            income=self.inflow,
            loans=self.borrowed,
            expenses=self.outflow,
            cash=self.cash,
            real=round(self.cash / m.inflation(self.year)),
            spent=self.spent,
            cap=self.cap,
            materials=self.materials,
            assets=self.cost(worth(self.f)),
            debt=sum(l[0] for l in self.loans),
            arrears=sum(o["valor"] for o in self.due),
            status=m.insolvency_phase(self.delay),
            crisis=int(self.crisis),
            failure=int(self.insolvent),
            ever_crisis=int(self.ever_crisis),
            ever_failed=int(self.ever_failed),
            early=int(self.early),
            gold=int(self.gold),
            career=self.career,
            staff=self.hires[0],
            drivers=self.hires[1],
            new_people=market.new_count,
            high=market.high,
            investor=self.investor,
            reducer=self.reducer,
            ignored=self.ignored,
            projects=self.projects,
            built=self.built,
            breaks=self.breaks,
            incidents=self.incidents,
            rep=round(self.rep, 1),
        )


def world(seed, arm, years=100, observer=None, variant="V2", market_arm="C1"):
    if not __debug__:
        raise RuntimeError("Verificadores precisam de assert habilitado")
    if not (
        530001 <= seed <= 530128
        and arm == 0
        and variant == "V2"
        and market_arm == "C3"
        and 1 <= years <= 100
    ) and not (seed in (530001, 530002) and arm == 0 and 1 <= years <= 100):
        raise ValueError("Somente piloto")

    def eligible(t, i):
        return (
            not t.switched
            and t.access >= 50
            and not t.due
            and not t.recovery
            and min(t.f[k] for k in m.FAC[:4]) >= 3 + 2 * i
            and t.cash - t.reserve - sum(l[0] for l in t.loans)
            >= t.cost((5, 15)[i] * 1e6)
        )

    teams = [Team(seed, arm, j, *data) for j, data in enumerate(initial(seed))]
    for t in teams:
        t.observer = observer
        t.variant = variant
        t.market_arm = market_arm
    market = Market(seed, teams)
    for y in range(1, years + 1):
        if y>1: metrics.flush()
        for t in teams:
            t.year = y
        market.open(teams, y)
        for t in teams:
            t.begin(y)
        groups = [[t for t in teams if t.i == i] for i in range(3)]
        assert tuple(map(len, groups)) == GRID
        calendars = [
            stream(seed, (y - 1) // 5, 21, i).choice(49, 24, replace=False)
            for i in range(3)
        ]
        for mo in range(12):
            for t in teams:
                src.month(t, mo)
                if t.due:
                    t.settle(FIRST[mo])
                t.plan(mo)
            proposals = market.bids(teams, mo)
            for t in teams:
                t.month(mo, market)
            market.resolve(teams, mo, *proposals)
            for t in teams:
                if t.due:
                    t.settle(FIRST[mo] + 3)
            for gp, month in enumerate(MONTHS):
                if month != mo:
                    continue
                for t in teams:
                    if t.due:
                        due = min(o["vencimento"] for o in t.due) - 365 * (y - 1)
                        if FIRST[mo] < due + 120 < DAYS[gp]:
                            t.settle(due + 120)
                for i, group in enumerate(groups):
                    w = stream(seed, y, 100 + gp, i).random()
                    event(
                        group,
                        gp,
                        calendars[i][gp],
                        "chuva" if w < 0.15 else "calor" if w < 0.4 else "normal",
                        DAYS[gp],
                        DAYS[gp + 1] if gp < 23 else 365,
                    )
            for t in teams:
                planning.until(t,FIRST[mo+1])
            for t in teams:
                if t.due:
                    d = min(o["vencimento"] for o in t.due) - 365 * (y - 1) + 120
                    if FIRST[mo] <= d < FIRST[mo + 1]:
                        t.settle(d)
        for group in groups:
            group.sort(key=lambda t: (-t.points, t.id))
            champion = max(
                (p for t in group for p in t.staff[7]),
                key=lambda p: p.points,
                default=None,
            )
            for pos, t in enumerate(group, 1):
                if champion in t.staff[7]:
                    t.audit["D_piloto"] += champion.salary * 2
                    t.invoice("salario", champion.salary * 2, 364, creditor=champion)
                t.close(pos)
        player = teams[0]
        forced = None
        if player.career in ("pendente", "recuperacao"):
            lower = player.i - 1
            player.career = recovery_outcome(
                player.cash,
                player.forecast(0, 0, True),
                any(eligible(t, lower) for t in groups[lower][:3]),
            )
            player.recovery = player.career == "recuperacao"
            if player.career != "fim":
                forced = lower
        market.close(teams, y)
        if y==30:
            import snapshot
            raw,compressed=snapshot.measure(teams,market)
            teams[0].audit["estado_bytes"]=raw
            teams[0].audit["estado_zstd"]=compressed
        for t in teams:
            if observer:
                src.expire(t)
                assert (
                    t.audit["ofertadas"]
                    == t.audit["expiradas"] + t.audit["compradas"]
                    == 96 * (not ind.A and market_arm in ("C2", "C3"))
                )
                metrics.end(t)
                observer.annual(t, market)
            yield t.record(market)
            rich = t.cash > t.normal / 2
            profiles = m.PROFILES + ["ineficiente"]
            previous = t.profile
            t.calm = 0 if t.crisis else t.calm + 1
            if t.original is not None:
                t.profile = profiles.index(
                    m.conservative_exit(t.original, t.calm, t.ai.random())
                )
                if t.profile != 1:
                    t.original = None
            else:
                t.profile = profiles.index(
                    m.profile_change(
                        profiles[t.profile],
                        int(t.bad) + int(t.crisis) if t.crisis else 0,
                        int(t.rich) + int(rich) if rich else 0,
                        t.ai.random(),
                    )
                )
            if previous != 1 and t.profile == 1:
                t.original = profiles[previous]
            t.rich = rich
            t.bad = t.crisis
            t.age += 1
            if t.work:
                t.work = (t.work[0] - 365, t.work[1])
        for i in (1, 0):
            valid = [
                t
                for t in groups[i][:3]
                if eligible(t, i) and not (t is player and forced is not None)
            ]
            if valid:
                up = min(valid, key=lambda t: (-t.access, t.rank, -t.points, t.id))
                down = max(
                    (t for t in groups[i + 1] if not t.switched),
                    key=lambda t: (bool(t.due), t.rank),
                )
                if forced == i:
                    down = player
                up.reputation(5)
                down.reputation(-5)
                up.move("SG"[i])
                down.move("BS"[i])
        if hasattr(observer,"checkpoint"):
            observer.checkpoint(teams,market,y)


def run(task):
    folder, seed, arm = task
    path = Path(folder) / f"A{arm}-{seed}.csv"
    with path.open("w") as out:
        for j, row in enumerate(world(seed, arm)):
            if not j:
                w = csv.DictWriter(out, row, lineterminator="\n")
                w.writeheader()
            w.writerow(row)
    assert j == 4199
    print(path, j + 1, flush=True)


if __name__ == "__main__":
    folder = sys.argv[1]
    Path(folder).mkdir(exist_ok=True)
    with ProcessPoolExecutor(2) as pool:
        list(
            pool.map(run, [(folder, s, a) for a in range(4) for s in (530001, 530002)])
        )
