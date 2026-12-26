from registro32 import emitir
import prioridade as hier
import materiais30 as mat30, industria30 as rev
import industria30 as revision
import industrial as ind
import weekly
import commerce as trade
"""Projetos, unidades físicas e prazos em dias."""

import copy
import metrics
from functools import lru_cache

import model as m
import projects as pj
import sourcing as src
from people import ATTR, stream

PARTS = list(m.CAT["componentes"])
# GDD em ordem do catálogo: centro, dev/fab em milhares, dias, materiais, vida e horas
DATA = dict(
    zip(
        PARTS,
        zip(
            [0, 0, 0, 1, 1, 2, 3, 2, 4, 2, 5, 5, 5, 6, 6],
            [100, 120, 200, 100, 80, 350, 300, 180, 200, 60, 400, 120, 120, 100, 80],
            [20, 25, 40, 25, 15, 80, 70, 40, 50, 15, 100, 25, 25, 20, 15],
            [9, 12, 15, 9, 9, 24, 21, 15, 18, 6, 30, 12, 12, 9, 6],
            [2, 2, 3, 2, 2, 5, 4, 3, 4, 1, 6, 2, 2, 2, 1],
            [2, 2, 4, 3, 2, 6, 4, 2, 4, 1, 8, 2, 2, 2, 1],
            [
                2000,
                2500,
                2500,
                3000,
                3000,
                2500,
                3000,
                2500,
                3500,
                2000,
                6000,
                2500,
                2500,
                1500,
                3000,
            ],
            [0.5, 0.75, 2, 1, 1, 4, 3, 2, 3, 1, 8, 2, 2, 1, 1],
        ),
    )
)


@lru_cache(None)
def regulation(cat, cycle):
    catalog = copy.deepcopy(m.CAT)
    if cat == "B":
        for c in ["ers", "turbo"]:
            del catalog["componentes"][c]
    for c, attrs in catalog["componentes"].items():
        for a, d in attrs.items():
            f = d["faixas"][cat]
            affected = (
                a == "arrasto"
                or c + "." + a
                in (
                    "motor.potencia",
                    "motor.torque",
                    "ers.potencia",
                    "turbo.pressao",
                    "assoalho.efeito_solo",
                )
                or a
                in (
                    "pressao_baixa_vel",
                    "pressao_media_vel",
                    "pressao_alta_vel",
                    "eficiencia_aero",
                )
            )
            f["min"], f["max"] = m.regulated_limits(d, cat, cycle, affected)
    return catalog


import floor104 as floor

class Unit:
    @property
    def hp(self):
        return self._hp

    @hp.setter
    def hp(self,value):
        self._hp=value
        self.commercial=trade.commercial_condition_after(getattr(self,"commercial",100),value)

    def __init__(self, t, c, version, ready, source, seat=0,mix=None,charge=0,alternative=None):
        self.c = c
        self.ready = ready
        self.source = source
        self.adapted = source == "fabrica" and t.design.get(c) == "adaptado"
        self.regulation = (t.year - 1) // 5
        self.d = version.copy()
        key = (seat, c)
        if key not in t.unit_rng:
            t.unit_rng[key] = stream(
                t.seed, t.year, 30 + PARTS.index(c), 2 * t.id + seat
            )
        precision = t.skill[2]["precisao"]
        varied=source=="fabrica" and rev.rules.d119
        if varied:
            assert mix and sum(mix)==DATA[c][5]+t.i*(2 if c in ("motor","chassi") else 1)
            self.d=mat30.change(t,c,version,mix,t.unit_rng[key])
            before=self.d.copy()
        for a, data in t.catalog["componentes"][c].items():
            f = data["faixas"][t.c]
            if not varied and source in ("fabrica","abertura") and data["unidade"] != "indice":
                self.d[a] = m.clip(
                    version[a]
                    * (
                        1 + t.unit_rng[key].uniform(-0.03, 0.03) * (1 - precision / 100)
                    ),
                    f["min"],
                    f["max"],
                )
            assert f["min"] <= self.d[a] <= f["max"]
        if floor.enabled and source=='fabrica':
            self.d, data = floor.apply(t,c,self.d,True)
            self.flags=data[0]
            floor.collect(t,c,'unidade',data)
        self.rate = 100 / m.theoretical_life(DATA[c][6], self.d["durabilidade"], t.c)
        self.hp = version.get("condicao",100) if source in ("abertura","usada") else 100.0
        if floor.enabled and source=='fabrica':
            assert self.hp==self.commercial==100
        self.repairs = 0
        metrics.birth(t,self)
        if varied:mat30.record(t,self,mix,before,charge,alternative)


class Car:
    def __init__(self, tid, seat):
        self.uid = 2 * tid + seat
        self.units = {}
        self.orders = {}
        self.spares = []
        self.tyres = [0] * 5
        self.block = {}
        self.changed = True

    def install(self, day):
        for c, u in list(self.orders.items()):
            if u.ready <= day:
                assert u.source in ("fabrica", "externo", "reparo", "usada")
                if getattr(self, "audit", None) is not None:
                    key = (
                        "reparo_"
                        if u.source == "reparo"
                        else "troca_"
                        if c in self.units
                        else "kit_"
                    )
                    self.audit[key + c] += 1
                old = self.units.get(c)
                if old:
                    self.team.audit["retiradas"]+=1
                    self.spares.append(old)

                if u.source == "reparo":
                    metrics.install(u)
                if u.source != "reparo":
                    src.installed(getattr(self, "audit", None), u, old is not None)
                self.units[c] = self.orders.pop(c)
                if hasattr(self, "team") and u.kind!="usada":
                    pj.acquire(self.team, c, u)
                self.changed = True

    def refresh(self, t):
        if not self.changed:
            return
        self.changed = False
        self.scores = list(
            m.capability_scores(
                {c: u.d for c, u in self.units.items()}, t.catalog, t.c
            ).values()
        )
        units = list(self.units.values())
        den = sum(u.d["complexidade"] for u in units)
        self.conf = sum(
            u.d["confiabilidade"] * (u.d["complexidade"] if den else 1) for u in units
        ) / (den or len(units))
        self.cool = (
            sum(self.units[c].d["refrigeracao"] for c in ("sidepods", "radiador")) / 2
        )


def opening(t):
    t.express_log = []
    t.unit_rng = {}
    t.engine = stream(t.seed, t.year, 10, t.id)
    t.catalog = regulation(t.c, (t.year - 1) // 5)
    t.jobs = {}
    t.factory = []
    old = getattr(t, "versions", {})
    oldcat = getattr(t, "project_cat", t.c)
    t.project_cat = t.c
    t.tests = {"sc": 0, "tunel": 0, "pista": 0}
    t.test_until = {"sc": 0, "tunel": 0}
    t.margins = {}
    if t.year == 1 or t.switched:
        t.versions = m.opening_attributes(t.c, t.engine)
        t.estimates = t.versions.copy()
        t.design = {c: "abertura" for c in t.versions}
        t.recovery_targets = {}
        for c in m.missing_components(t.c):
            t.versions[c] = None
            t.design.pop(c)
        t.setup = {}
        for car in sorted(t.cars, key=lambda x: x.uid):
            car.orders.clear()
            car.units.clear()
            car.changed = True
            if t.year == 1:
                for c in sorted(t.versions, key=PARTS.index):
                    v = t.versions[c]
                    if c not in m.missing_components(t.c):
                        car.units[c] = Unit(t, c, v, 0, "abertura", car.uid % 2)
    if t.year > 1 and t.year % 5 == 1:
        pj.adapt(t, old.copy(), oldcat)
        for car in sorted(t.cars, key=lambda x: x.uid):
            car.units.clear()
            car.orders.clear()
            car.changed = True
        for x in t.knowledge.values():
            x[2] = x[0]
            x[0] = m.knowledge_after_regulation(x[0])
    if rev.rules.hierarquia:hier.start(t)
    for c, d in t.estimates.items():
        for a in d:
            t.knowledge.setdefault((c, a), [40 if t.year == 1 else 20, 0, 0])
    for car in sorted(t.cars, key=lambda x: x.uid):
        car.team = t
        car.audit = t.audit
        car.block.clear()
        car.rng = stream(t.seed, t.year, 11, car.uid)
        car.wear_rng = stream(t.seed, t.year, 12, car.uid)
        car.quota = {}
        if t.year > 1:
            car.install(365)


def xp(t, c, attrs, amount):
    for a in attrs:
        state = t.knowledge[c, a]
        k, q, old = state
        q += amount / len(attrs)
        while k < 100:
            need = m.xp_needed(k) * (0.5 if k < old else 1)
            if q < need:
                break
            q -= need
            k = min(100, k + 1)
        state[:2] = k, q if k < 100 else 0


def finish(t, c, task):
    _day, prior, quality, mod, margin, review, mixture, engineers = task
    base = t.versions[c] or t.estimates[c]
    r = t.engine
    attrs = dict(t.catalog["componentes"][c])
    indices = ("confiabilidade","durabilidade","complexidade")
    worst = min(indices,key=lambda k: 100-base[k] if k=="complexidade" else base[k])
    for k in indices:
        attrs[k]=dict(unidade="indice",sentido="-" if k=="complexidade" else "+",faixas={t.c:dict(min=0,max=100)})
    prior = prior + [worst]

    deviations = {}

    def version():
        v = base.copy()
        observed = base.copy()
        factors={}
        score = 0
        draw = r.random()
        for a, data in attrs.items():
            f = data["faixas"][t.c]
            lo = f["min"]
            hi = f["max"]
            up = data["sentido"] == "+"
            if a in prior:
                q = m.project_quality(
                    quality, mixture, t.knowledge[c, a][0] / 100, mod, draw
                )
                gain = m.project_gain(
                    q, 20 if a==worst else 80/(len(prior)-1), hi if up else lo, v[a], data["sentido"]
                )
                v[a] = m.clip(v[a] + (gain if up else -gain), lo, hi)
                factor = 1 + r.uniform(-0.4, 0.4)
                if margin < 0.4:
                    factor = 1 + r.uniform(-margin, margin)
                factors[a]=factor
                observed[a] = m.clip(v[a]*factor, lo, hi)
                score += (observed[a] - base[a]) * (1 if up else -1) / (hi - lo)
            else:
                if a not in deviations:
                    deviations[a] = r.uniform(-1 if a in indices else -2, 1)
                v[a] = m.clip(
                    v[a]
                    + deviations[a]
                    * (1 if data["unidade"] == "indice" else (hi - lo) / 100),
                    lo,
                    hi,
                )
        if floor.enabled:
            v,data=floor.apply(t,c,v)
            for a in data[0]['piso_aplicado']:
                if a not in factors:observed[a]=v[a]
            score=0
            for a,factor in factors.items():
                f=attrs[a]['faixas'][t.c]
                observed[a]=m.clip(v[a]*factor,f['min'],f['max'])
                score+=(observed[a]-base[a])*(1 if attrs[a]['sentido']=='+' else -1)/(f['max']-f['min'])
            return score,v,observed,data
        return score, v, observed

    best = version()
    metrics.project(t,c,base,best[1],0)
    original = best[0]
    assert 0 <= review <= 2
    for _ in range(int(review)):
        previous = best[0]
        before=best[1]
        alternate = version()
        if alternate[0] > best[0]:
            best = alternate
        metrics.project(t,c,before,best[1],_+1)
        assert best[0] >= previous
        t.audit["revisoes"] += 1
        t.audit["melhorias_revisao"] += int(best[0] > previous)
    t.audit["ganho_revisao"] += (best[0] - original) * 100 / len(prior)
    if floor.enabled:floor.collect(t,c,"desenvolvimento",best[3])
    t.versions[c] = best[1]
    t.estimates[c] = best[2]
    t.design[c] = "desenvolvido"
    t.margins[c] = margin
    t.audit["concluido_" + c] += 1
    t.audit["modo_" + mod] += 1
    if c in t.recovery_targets:
        start, target = t.recovery_targets[c]
        if m.performance(best[1], pj.limits(t.c, (t.year - 1) // 5, c)) >= target:
            t.audit["recuperados"] += 1
            t.audit["dias_recuperacao"] += 365 * (t.year - start) + _day
            del t.recovery_targets[c]
    xp(
        t,
        c,
        prior,
        {"rapido": 8, "normal": 12, "prolongado": 18}[mod] + (3 if margin < 0.4 else 0),
    )
    if rev.rules.d113:mat30.project(t,c,"concluidos")
    t.projects += 1
    for a in prior:
        f = attrs[a]["faixas"][t.c]
        t.audit["ganho"] += (
            (best[1][a] - base[a])
            * (1 if attrs[a]["sentido"] == "+" else -1)
            * 100
            / ((f["max"] - f["min"]) * len(prior))
        )


def capacity(level):
    return (0, 1, 1, 1, 3, 3, 3, 4, 4, 4, 5)[level]


def material(t, units, budget):
    # Lote de desenvolvimento. Estoque contratado médio e mercado avulso.
    for price, q in [(40000, 85), (25000, 65), (15000, 45), (8000, 20)]:
        for used in range(min(t.materials, units) + 1):
            value = t.cost(price * (units - used))
            if value <= budget:
                return value, ((units - used) * q + used * 45) / (100 * units), used


def develop(t, day):
    active=rev.rules.hierarquia
    if active:
        levels=hier.queue(t,day)
        for c in levels:
            if not t.versions[c] and c not in t.jobs:
                t.last_block[c]=('divida' if t.due else 'recuperacao' if t.recovery else
                 'sem_quadro' if not t.staff[0] else 'reserva_minima' if not t.optional(t.cost(24000)) else
                 'fim_ano' if day>320 else 'orcamento_minimo' if min(t.budget[0],t.available())<t.cost(24000) else 'ocupados')
    if rev.rules.d113:mat30.reason(t,'avaliacoes')
    if t.due or t.recovery or not t.staff[0]:
        if rev.rules.d113:mat30.reason(t,'divida' if t.due else 'recuperacao' if t.recovery else 'sem_quadro')
        return
    budget = min(t.budget[0], t.available())
    budget_floor=24000 if revision.rules.d113 else 48000
    if not t.optional(t.cost(budget_floor)):
        if rev.rules.d113:mat30.reason(t,'reserva_minima')
        return
    if budget < t.cost(budget_floor) or day > 320:
        if rev.rules.d113:mat30.reason(t,'fim_ano' if day>320 else 'orcamento_minimo')
        return
    current = t.estimates
    cars = [car for car in t.cars if len(car.units) == len(current)]
    scores = m.capability_scores(
        {c: u.d for c, u in cars[0].units.items()} if cars else current, t.catalog, t.c
    )
    choices = []
    for c, d in t.catalog["componentes"].items():
        area, dev, _, days, *_ = DATA[c]
        level = t.f[m.FAC[7 + area]]
        if (
            not level
            or c in t.jobs
            or sum(DATA[k][0] == area for k in t.jobs) >= capacity(level)
        ):
            if active:t.last_block[c]="sem_centro" if not level else "postos"
            if rev.rules.d115:mat30.project(t,c,'sem_centro' if not level else 'em_andamento' if c in t.jobs else 'postos')
            continue
        if revision.rules.d115 and not revision.free_places(level,[job[-1] for k,job in t.jobs.items() if DATA[k][0]==area]):
            if active:t.last_block[c]="vaga"
            mat30.project(t,c,"sem_vaga_engenheiro")
            continue
        weights = {}
        for key, w in t.catalog["capacidades"].items():
            for a, data in d.items():
                coeff = w.get(c + "." + a, w.get("*." + a, 0))
                if not coeff:
                    continue
                f = data["faixas"][t.c]
                room = abs(
                    f["max" if data["sentido"] == "+" else "min"] - current[c][a]
                ) / (f["max"] - f["min"])
                weights[a] = weights.get(a, 0) + coeff * (100 - scores[key]) * room
        prior = sorted(weights, key=weights.get, reverse=True)[:2]
        if active and not prior:
            prior=list(d)[:2]
            weights=dict.fromkeys(prior,0)
        if prior:
            if rev.rules.d115:mat30.project(t,c,"candidato")
            choices.append((sum(weights[a] for a in prior) / dev, c, prior))
    if not choices:
        if rev.rules.d113:mat30.reason(t,'sem_opcao')
        return
    busy = {uid for job in t.jobs.values() for uid in job[-1]}
    free = [p for p in t.staff[0] if p.uid not in busy and (not rev.rules.d115 or not mat30.assigned(t,p.uid))]
    if not free:
        if rev.rules.d113:mat30.reason(t,'ocupados')
        return
    if active:
        j = 1 if t.profile != 6 else int(t.engine.integers(3))
        pick=hier.choose(t,choices,levels,j,budget,day)
        if not pick:return
        c,prior,protected=pick
    else:
        _, c, prior = (
            max(choices) if t.profile != 6 else choices[t.engine.integers(len(choices))]
        )
        j = 1 if t.profile != 6 else int(t.engine.integers(3))
    area, dev, _, days, *_ = DATA[c]
    cost = t.cost(revision.cost_development(dev,t.i,j,revision.rules))
    level=t.f[m.FAC[7+area]]
    days=revision.development(days,c,level,revision.rules)
    n = min(5, len(free))
    if revision.rules.d115:
        n=min(n,revision.free_places(level,[job[-1] for k,job in t.jobs.items() if DATA[k][0]==area]))
        assert n>0
    staff = sorted(free, key=lambda p: p.a[ATTR[0][area]], reverse=True)[:n]
    s = {a: sum(p.a[a] for p in staff) / n for a in ATTR[0]}
    duration = (
        days
        * (1, 1.15, 1.3)[t.i]
        * (0.6, 1, 1.6)[j]
        * (1 - (0, 0.12, 0.2, 0.26, 0.3)[n - 1])
        * (1 - 0.003 * (s["produtividade"] - 50))
    )
    units = DATA[c][5] + t.i * (2 if c in ("motor", "chassi") else 1)
    if revision.rules.d113:
        if cost>budget:
            mat30.reason(t,'teto' if t.available()<cost else 'orcamento')
            mat30.project(t,c,'bloqueio_verba')
            return
        mix=(0,0,0)
    else:
        mix = material(t, units, min(budget, t.cash - t.reserve - 1) - cost)
    if not mix:
        return
    price, mixture, used = mix
    if not t.optional(cost + price) or not t.spend(cost, item="projetos"):
        if rev.rules.d113:
            mat30.reason(t,'reserva')
            mat30.project(t,c,'bloqueio_reserva')
        return
    if rev.rules.d113:
        mat30.reason(t,'iniciados')
        mat30.project(t,c,'iniciados')
    if not revision.rules.d113:
        assert t.spend(price, item="materiais")
        ind.material(t,units,used,True)
    ind.row(t)["inicios"]+=1
    t.materials -= used
    if not revision.rules.d113:t.audit["mix_" + str(round(mixture * 100))] += 1
    quality = (0.7 * s[ATTR[0][area]] + 0.3 * s["inovacao"]) / 100
    if revision.rules.d116:
        # O primeiro ID da alocação identifica o chefe. Preservar o grupo escolhido pela T3.
        staff.sort(key=lambda p:revision.competence(p,ATTR[0][area]),reverse=True)
        quality,mixture=revision.contributions([revision.competence(p,ATTR[0][area]) for p in staff],0)
    base_duration = duration
    essential=active and (levels[c]==1 or protected>0)
    margin, fee = (0.4,0) if essential else pj.test_plan(
        t, c, day, duration, s["precisao"], budget - cost - price
    )
    review = 0
    if fee:
        duration += 3
        while review < 2:
            charge = m.pct(cost, 20)
            if (
                cost + price + fee + (review + 1) * charge > budget
                or not t.optional(charge)
                or not t.spend(charge, item="projetos")
            ):
                break
            review += 1
            duration += base_duration * 0.25
            t.audit["custo_revisoes"] += charge
    if rev.rules.d115:mat30.assign(t,c,staff)
    t.jobs[c] = (
        day + duration,
        prior,
        quality,
        ("rapido", "normal", "prolongado")[j],
        margin,
        review,
        mixture,
        tuple(p.uid for p in staff),
    )
    emitir(t,"projeto",c,day,t.jobs[c])
    t.audit["pico"] = max(t.audit["pico"], len(t.jobs))
    t.budget[0] -= (
        cost + price + (fee if margin < 0.4 else 0) + m.pct(cost, 20) * review
    )
    develop(t, day)


def service(t, day, next_gp, quote=False):
    """Orçar sem consumir caixa, materiais, capacidade ou aleatoriedade."""
    if not quote:
        for c, job in list(t.jobs.items()):
            if job[0] <= day:
                if rev.rules.d115:mat30.release(t,c,t.jobs[c][-1])
                finish(t, c, t.jobs.pop(c))
        t.factory = [x for x in t.factory if x > day]
        for car in sorted(t.cars, key=lambda x: x.uid):
            car.install(day)
    slots = sum(x > day for x in t.factory)
    offers = t.offers.copy()
    skip=set()
    virtual = src.occupied(t)
    materials = t.materials
    reserved = 0
    level = t.f["fabrica"]
    capacity = m.slots(level)
    # Separar as unidades próprias antes de cotar/comprar. Montar na base pré-TL1.
    from collections import Counter

    held = Counter(
        u.c for u in t.spares + [p for p in t.pending if p.ready<=next_gp] if u.hp > 0 and not getattr(u, "broken", False)
    )
    for mandatory in [True] if quote else [True, False]:
        for car in sorted(t.cars, key=lambda x: x.uid):
            tech = t.skill[2]
            for c in sorted(t.versions, key=PARTS.index):
                v = t.versions[c]
                u = car.units.get(c)
                if (
                    c in car.orders
                    or (u and u.hp >= 30 and not getattr(u, "broken", False))
                    or mandatory != (not u or u.hp <= 0 or getattr(u, "broken", False))
                ):
                    continue
                if mandatory and u and held[c]:
                    held[c] -= 1
                    continue
                if not mandatory and (t.delay >= 30 or t.recovery):
                    continue

                _, _, fab, _, days, mat, _, hours = DATA[c]
                assembly = (
                    hours
                    / 24
                    * (1 - 0.004 * (tech["montagem"] - 50))
                    * (1 - 0.004 * (t.skill[3]["manutencao"] - 50))
                )
                fab *= 1000 * t.mult
                material_units = mat + t.i * (2 if c in ("motor", "chassi") else 1)
                mat = material_units * 15000
                if (
                    u
                    and 0 < u.hp < 30
                    and src.occupied(t) < src.capacity(t)
                    and u.repairs < 2
                    and c
                    in (
                        "motor",
                        "turbo",
                        "cambio",
                        "suspensao_dianteira",
                        "suspensao_traseira",
                        "radiador",
                    )
                    and u.hp + (100 - u.hp) * (0.15 + 0.0005 * tech["reparo"]) >= 30
                ):
                    ready = day + max(1, days * (1, 1.1, 1.2)[t.i] / 2) + assembly
                    if (
                        ready <= next_gp
                        and t.optional(t.cost((fab + mat) / 4))
                        and t.spend(t.cost((fab + mat) / 4), item="reparos")
                    ):
                        u.hp += (100 - u.hp) * (0.15 + 0.0005 * tech["reparo"])
                        u.repairs += 1
                        u.d["confiabilidade"] = max(0, u.d["confiabilidade"] - 5)
                        u.ready = ready
                        u.source = "reparo"
                        car.orders[c] = car.units.pop(c)
                        continue
                if not mandatory:
                    # D41 substitui a compra por limiar fixo. Preservar reparos.
                    continue
                duration = (
                    days * (1, 1.1, 1.2)[t.i] * (1 - 0.004 * (tech["velocidade"] - 50))
                )
                own = (
                    bool(v) and (m.ARM!="F2" or day<59 or day in __import__("race").DAYS)
                    and slots < capacity
                    and duration + assembly <= next_gp - day
                )
                from race import DAYS
                from prevention import value_state, funds, warn

                if next_gp not in DAYS:
                    continue
                if (virtual if quote else src.occupied(t)) >= src.capacity(t) and (quote or not trade.make_room(t,day)):
                    if not quote:
                        car.block[c] = "estoque"
                    continue
                stock = min(materials, material_units) if own else 0
                express = not own and next_gp - day < 7 + assembly
                used = False
                selected = None
                if express or (
                    t.market_arm == "C3"
                    or (t.market_arm == "C2" and c not in m.EXCLUDED)
                ):
                    idx = DAYS.index(next_gp)
                    value = m.absence_value(value_state(t, idx), car.uid % 2)
                    minimum = t.minimum(day + int(day in DAYS and day < next_gp), idx)
                    limit = min(value - 1, funds(t, minimum))
                    if t.market_arm == "C3" or (
                        t.market_arm == "C2" and c not in m.EXCLUDED
                    ):
                        selected = src.choose(
                            t,
                            c,
                            day,
                            next_gp - assembly,
                            own,
                            duration,
                            stock,
                            limit,
                            True,
                            offers,skip,
                        )
                        if selected:
                            own = selected["kind"] == "fabrica"
                            used = selected["kind"] == "usada"
                            express = selected["kind"] == "expresso"
                        else:
                            if not quote:
                                car.block[c] = (
                                    ("projeto" if not v else "capacidade" if slots>=capacity else
                                     "prazo" if not own else "caixa" if t.cash<t.cost(fab+(material_units-stock)*8000) else
                                     "teto" if t.available()<t.cost(fab+(material_units-stock)*8000) else "reserva") if rev.rules.hierarquia else
                                    "sem_oferta" if c not in m.EXCLUDED and not t.listed.get(c) else
                                    "caixa"
                                    if t.cash < t.cost(fab * 1.5 + mat)
                                    else "teto"
                                    if t.available() < t.cost(fab * 1.5 + mat)
                                    else "prazo"
                                )
                            continue
                    elif (
                        express
                        and t.cost(fab * 1.5 + mat) + m.express_order(t.c, 1, t.year)
                        > limit
                    ):
                        express = False
                if not own:
                    stock = 0
                ready = (
                    day
                    + (duration if own else 2 if used else 4 if express else 7)
                    + assembly
                )
                if ready > 365:
                    if not quote:
                        car.block[c] = "prazo_ano"
                    continue
                price = (
                    selected["price"] + selected["freight"]
                    if used
                    else t.cost(fab * (1 if own else 1.5) + mat - stock * 15000)
                    + (m.express_order(t.c, 1, t.year) if express else 0)
                )
                if used:
                    offers = [o for o in offers if o["number"] != selected["number"]]
                if own and rev.rules.d119:price=selected["price"]-selected["stock_credit"]
                if quote:
                    if not own and not used: skip.add(selected["pos"])
                    reserved += price
                    materials -= stock
                    slots += int(own)
                    virtual += 1 - stock
                    continue
                if src.observe_order and price <= t.available():
                    src.observe_order(
                        t,
                        car.uid % 2,
                        c,
                        day,
                        next_gp,
                        "kit" if u is None else "obrigatoria",
                        "usada"
                        if used
                        else "fabrica"
                        if own
                        else "expresso"
                        if express
                        else "normal",
                        price,
                        assembly,
                    )
                if express or used:
                    warn(t, minimum, price)
                if not t.spend(price, item="fabricacao" if own else "externa"):
                    car.block[c] = "caixa" if t.cash < price else "teto"
                    continue
                if express:
                    t.express_log.append(
                        [
                            car.uid % 2 + 1,
                            "base",
                            c,
                            "expresso_obrigatorio",
                            next_gp - day,
                            price,
                            value,
                            "ok",
                        ]
                    )
                if rev.rules.hierarquia:
                    assert c not in car.orders and own and ready<=next_gp
                if not u or u.hp <= 0:
                    t.audit["essencial_" + m.insolvency_phase(t.delay)] += 1
                car.block[c] = (
                    "fabrica" if own else "entrega4" if express else "entrega7"
                )
                if u is None and c not in m.EXCLUDED:
                    origin = (
                        "usada"
                        if used
                        else "fabrica"
                        if own
                        else "expresso"
                        if express
                        else "normal"
                    )
                    t.audit[origin + "_kit"] += 1
                    t.audit[origin + "_kit_custo"] += price
                if used:
                    car.block[c] = "entrega2"
                    car.orders[c] = src.take(t, selected, ready, car.uid % 2)
                    src.record(t, car.orders[c], "usada", price, ready - day)
                    continue
                if own:
                    slots += 1
                    materials -= stock
                    ind.material(t,material_units,stock)
                    t.materials -= stock
                    t.estimates[c] = v
                    t.factory.append(day + duration)
                    t.built += 1
                else:
                    v = weekly.take(t,c,selected)
                car.orders[c] = Unit(
                    t, c, v, ready, "fabrica" if own else "externo", car.uid % 2,selected.get("mix") if selected else None,price,selected.get("alternative") if selected else None
                )
                src.record(
                    t,
                    car.orders[c],
                    "fabrica" if own else "expresso" if express else "normal",
                    price,
                    ready - day,
                )
    return reserved
