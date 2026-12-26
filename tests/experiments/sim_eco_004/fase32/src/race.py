from registro32 import emitir
import prioridade as hier, industria30 as rev
import industrial as ind
import weekly
import commerce as trade
import json
import metrics
import planning
import math
from pathlib import Path

import model as m
import sourcing as src
import prevention as pv
from engineering import service, DATA, PARTS

TRACKS = json.loads(Path("model/catalogo-pistas.json").read_text())["pistas"]
DEMAND = [
    [
        sum(s["fracao_tempo"] * s["exigencias"][k] / 100 for s in p["setores"])
        for k in m.CAT["capacidades"]
    ]
    for p in TRACKS
]
MONTHS = [2, 2, 3, 3, 3, 4, 4, 5, 5, 5, 6, 6, 7, 7, 8, 8, 8, 9, 9, 10, 10, 10, 11, 11]
FIRST = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365]
DAYS = [
    FIRST[mo] + (j + 1) * (FIRST[mo + 1] - FIRST[mo]) // MONTHS.count(mo) - 2
    for mo in range(2, 12)
    for j in range(MONTHS.count(mo))
]
POINTS = (25, 18, 15, 12, 10, 8, 6, 4, 2, 1)
PRIZES = (150, 120, 100, 80, 65, 50, 40, 30, 20, 10)


def penalty(x):
    return (
        0
        if x <= 20
        else 0.005
        if x <= 40
        else 0.015
        if x <= 60
        else 0.03
        if x <= 80
        else 0.05
    )


def complete(t, car):
    return len(car.units) == len(t.versions) and all(
        u.hp > 0 and not getattr(u, "broken", False) for u in car.units.values()
    )


def register_units(t, car):
    grid_penalty = False
    for key, limit in [
        ("motor", 5 if t.i < 2 else 4),
        ("turbo", 5 if t.i < 2 else 4),
        ("ers", 5 if t.i < 2 else 4),
        ("cambio", 6 - t.i),
        ("escape", 8),
        ("chassi", 4),
    ]:
        if key not in car.units:
            continue
        used = car.quota.setdefault(key, set())
        if car.units[key] not in used:
            used.add(car.units[key])
            grid_penalty |= len(used) > limit
    return grid_penalty


def pace(t, car, p, weather, ag, track):
    s = t.skill[1]
    a = p.a
    temp = 98 + 4 * (ag - 3) + 6 * (weather == "calor") + (50 - car.cool) / 10
    wear = (0.75, 0.90, 1, 1.2, 1.45)[ag - 1] * (1.5 if temp > 110 else 1)
    score = sum(x * y for x, y in zip(car.scores, DEMAND[track]))
    exp = p.experience.get(track, 0)
    setup = t.setup.get(track, 0)
    delta = m.lap_delta(
        score,
        p.value,
        (s["acerto"] + setup) / 2,
        0.7 * s["estrategia"] + 0.3 * s["analise_dados"],
        (exp + a["adaptabilidade"]) / 2,
        0,
    )
    return temp, wear, delta


def manifest(t, capacity):
    def priority(u):
        hp = min((car.units[u.c].hp if u.c in car.units else 0) for car in t.cars)
        _, _, fab, _, _, mat, *_ = DATA[u.c]
        cost = fab * 1000 * t.mult + 15000 * (
            mat + t.i * (2 if u.c in ("motor", "chassi") else 1)
        )
        return not getattr(u, "preventive", False), hp, -cost, PARTS.index(u.c), -u.hp

    return sorted((u for u in t.spares if trade.usable(u)), key=priority)[:capacity]


def swap(t, car, session):
    state = dict(units=car.units, estoque=t.spares, transportada=t.cargo)
    plan = m.mandatory_swaps(state, session)
    for c, origin, u in plan:
        t.spares.remove(u)
        if origin == "transportada":
            t.cargo.remove(u)
        old = car.units[c]
        t.spares.append(old)
        t.audit["retiradas"]+=1
        car.units[c] = u
        src.installed(t.audit, u, True)
        car.last_origin = getattr(u, "origin", None)
        car.changed = True
        car.saved = "prevencao" if getattr(u, "preventive", False) else "D40"
        ind.row(t)["trocas_"+session]+=1
        car.swaps.append((session, origin, c, old.hp, u.hp))
    return bool(plan)


def drive(t, car, p, track, weather, gp, seat):
    r = car.rng
    units = list(car.units.values())
    if not complete(t, car):
        return None
    grid_penalty = register_units(t, car)
    car.refresh(t)
    s = t.skill[1]
    mech = t.skill[3]
    a = p.a
    rain = weather == "chuva"
    ag = int(r.integers(1, 6)) if t.profile == 6 else 3
    temp, wear, delta = pace(t, car, p, weather, ag, track)
    exp = p.experience.get(track, 0)
    setup = t.setup.get(track, 0)
    f = m.fatigue_per_minute(a["resistencia_fisica"], weather, ag)
    fat = 0
    qual = 0
    failure = False
    fraction = 1.0
    pit = 0
    distance = 0
    trace = getattr(t.observer, "session", None)
    for j, minutes in enumerate((21, 21, 15, 90)):
        if trace:antes=[(u.identity,u.hp) for u in units]
        car.sessions=j+1
        if j >= 2:
            fat *= 0.5
        fat = min(100, fat + minutes * f)
        if j == 3:
            assert math.isclose(
                fat,
                m.fatigue_after_event(
                    [42, 15, 90], a["resistencia_fisica"], weather, ag
                ),
            )
        loss = penalty(fat)
        lap = 90 * (1 + delta + loss)
        km = 305 if j == 3 else minutes * 300 / lap
        if j == 2:
            qual = lap + r.normal(0, 0.002 * 90 * (1 - a["consistencia"] / 200))
        if j == 3:
            p.starts += 1
            t.starts += 1
            t.sponsor_gp += m.sponsor_gp_payment(t.slots, gp, seat == 0, seat == 1)
            pit = (
                20
                + 2.5
                + 2.5 * (1 - (mech["velocidade"] + mech["trabalho_equipe"]) / 200)
            )
            if r.random() < 0.01 + 0.04 * (1 - mech["precisao"] / 100):
                pit += r.uniform(1, 8)
            if r.random() < 0.04 * m.AGR[ag - 1] * (
                1.3 - a["concentracao"] / 200 - a["consistencia"] / 200
            ) * (1.3 if rain else 1) * (1 + 10 * loss):
                severity = m.incident_severity(r.random())
                t.incidents += 1
                lo, hi, x, y = {
                    "leve": (1, 2, 5, 15),
                    "moderado": (2, 3, 15, 35),
                    "grave": (3, 5, 35, 70),
                    "total": (5, 8, 70, 100),
                }[severity]
                for idx in r.choice(len(units), r.integers(lo, hi + 1), replace=False):
                    u = units[idx]
                    u.hp = max(0, u.hp - r.uniform(x, y))
                if severity == "total" or min(u.hp for u in units) == 0:
                    failure = True
                    fraction = r.random()
                    km *= fraction
        if trace:
            initial = {u.c: u.hp for u in units}
            exposure = km
            broken = None
        hazard = m.failure_hazard(car.conf, min(u.hp for u in units), temp, ag)
        if car.wear_rng.random() < -math.expm1(-hazard * km):
            weights = [u.d["complexidade"] * (1.1 - u.hp / 100) for u in units]
            draw = car.wear_rng.random() * sum(weights)
            for u, w in zip(units, weights):
                draw -= w
                if draw <= 0:
                    car.mech_failed = True
                    broken = u.c
                    if hasattr(u, "origin"):
                        t.audit[u.origin + "_falhas"] += 1
                    u.hp = 0
                    break
            t.breaks += 1
            failure = True
            portion = car.wear_rng.random()
            fraction *= portion
            km *= portion
        distance += km
        for u in units:
            u.distance += km
            u.hp = max(0, u.hp - u.rate * km * wear)
            if u.hp==0 and not u.failed:
                metrics.fail(u)
            if u.hp == 0:
                failure = True
        if trace:
            emitir(t,"sessao",gp,seat,j,antes,initial,km,wear,hazard,temp,ag,broken,failure,[u.hp for u in units])
            trace(
                t,
                car,
                gp,
                seat,
                j,
                initial,
                exposure,
                km,
                hazard,
                temp,
                ag,
                broken,
                failure,
            )
        for u in units:
            t.audit["vida_" + u.c] += km * wear * u.rate / 100
        if j < 3:
            yield
            if failure:
                swap(t, car, ("TL1", "TL2", "Q", "GP")[j + 1])
                if not complete(t, car):
                    pv.rescue(t, car, ("TL2", "Q", "GP")[j], seat, DAYS[gp])
                if not complete(t, car):
                    break
                units = list(car.units.values())
                grid_penalty |= register_units(t, car)
                car.refresh(t)
                temp, wear, delta = pace(t, car, p, weather, ag, track)
                failure = False
                fraction = 1.0
    t.km += distance
    t.audit["km"] += distance
    t.setup[track] = min(
        100,
        setup
        + distance
        / 90
        * (0.8 + 0.004 * s["comunicacao"])
        * (0.5 + a["feedback_tecnico"] / 100),
    )
    p.experience[track] = min(
        100, exp + sum((2, 2, 1, 4)[: j + 1]) * (0.75 + 0.005 * a["aprendizado"])
    )
    if j < 3:
        return None
    if failure and fraction == 1:
        fraction = 0.89
    time = lap * 61 + pit + r.normal(0, 0.004 * (1 - a["consistencia"] / 200) * 5490)
    return (
        qual + 1000 * grid_penalty,
        car.uid,
        time,
        fraction,
        t,
        p,
        lap + r.normal(0, 0.18),
    )


def transport(t, gp, day, eligible):
    extras = len(t.spares)
    t.logistics = m.logistics_cost(t.c, "E1", t.base_cap, t.year)
    company = ""
    paid = sent = 0
    if eligible:
        if extras > (28 if ind.B else 10):
            committed = t.forecast(day, MONTHS[gp] + 1)
            state = dict(
                category=t.c,
                year=t.year,
                normal_cap_cents=t.base_cap,
                extras=extras,
                cash=t.cash,
                flows=[(day, committed)],
                buffer=t.policy[0] * (t.wage + t.maintenance),
                restricted=t.delay >= 30 or t.recovery,
                available=t.available(),
            )
            company = m.choose_logistics(state, day)
            if t.id == 0 and company == "E1":
                wanted = m.choose_logistics(dict(state, human=True), day)
                difference = (
                    m.logistics_cost(t.c, wanted, t.base_cap, t.year) - t.logistics
                )
                if (
                    t.cash >= t.logistics + difference
                    and t.cash - difference < committed
                ):
                    t.audit["proxy_logistica"] += 1
        else:
            company = "E1"
        t.logistics = m.logistics_cost(t.c, company, t.base_cap, t.year)
        if t.spend(t.logistics, item="logistica"):
            paid = t.logistics
            sent = min(extras, m.logistics_capacity(company, t.c)["extras"])
        else:
            company = ""
    ind.carrier=company
    t.sent = sent
    if getattr(t.observer, "shipping", None):
        t.observer.shipping.writerow(
            [
                t.seed,
                t.arm,
                t.year,
                t.id,
                t.c,
                gp + 1,
                company,
                paid,
                extras,
                sent,
                extras - sent,
            ]
        )
    return bool(company)


def event(group, gp, track, weather, day, nextday):
    results = []
    for t in group:
        pre=max(day-7,t.last_settle,t.clock)
        planning.until(t,pre)
        if rev.rules.hierarquia and hier.unmet(t):
            service(t,pre,day)
            if hier.unmet(t):
                t.actions=[]
                t.emergency_used=False
                t.values=pv.value_state(t,gp)
            else:pv.prepare(t,gp,DAYS[gp:],pre)
        else:pv.prepare(t,gp,DAYS[gp:],pre)
        planning.until(t,day)
        planning.deliver(t,day)
        t.settle(day)
        if gp == 0 and t.year == 1:
            t.early = t.insolvent
        t.km = t.sponsor_gp = 0
        t.cargo = []
        for car in t.cars:
            car.sessions=0
            car.last_origin = None
            car.mech_failed = False
            car.saved = ""
            car.swaps = []
            car.started = False
            car.install(day)
            swap(t, car, "TL1")
        drivers = [p for p in t.staff[7] if not p.reserve] + [
            p for p in t.staff[7] if p.reserve
        ]
        src.sample(t)
        for car in t.cars:
            if any(u.adapted for u in car.units.values()):
                t.audit["carro_gp_adaptado"] += 1
            assert all(u.regulation == (t.year - 1) // 5 for u in car.units.values())
        if gp==0 and rev.rules.hierarquia:hier.gp1(t)
        ind.gp(t)
        old = t.starts
        if t.observer:
            t.observer.before(t, drivers, gp)
        travel = transport(
            t, gp, day, any(complete(t, car) for car in t.cars[: len(drivers)])
        )
        if travel:
            t.cargo = manifest(t, t.sent) if t.sent else []
            ind.load(t,ind.carrier,t.cargo)
            t.audit["transportadas"]+=len(t.cargo)
            t.audit["viagens"] += 1
            active = []
            for seat, p in enumerate(drivers[:2]):
                car = t.cars[seat]
                if not complete(t, car) or not t.spend(t.tyre_price, item="pneus"):
                    continue
                car.paid = True
                used = (0, 0, 0, 3, 3) if weather == "chuva" else (2, 2, 2, 0, 0)
                car.tyres = [
                    v + b - u for v, b, u in zip(car.tyres, (2, 2, 3, 4, 4), used)
                ]
                active.append((car, drive(t, car, p, track, weather, gp, seat)))
            # Uma fronteira de sessão por vez. Desempate pelo assento.
            for _ in range(4):
                for car, runner in active[:]:
                    try:
                        next(runner)
                    except StopIteration as end:
                        active.remove((car, runner))
                        car.started = bool(end.value)
                        if end.value:
                            results.append(end.value)
            assert not active
            liters = (24, 30, 35)[t.i] * t.km / 100
            reference = (24, 30, 35)[t.i] * 9.9
            t.audit["D_combustivel"] += round(t.fuel * liters / reference)
            t.invoice("fornecedor", round(t.fuel * liters / reference), day, True)
        for car in t.cars:
            if car.started and car.last_origin:
                t.audit[car.last_origin + "_evitadas"] += 1
        t.participation += int(t.starts > old)
        attended=max(car.sessions for car in t.cars)
        t.audit["sessoes"]+=attended
        t.audit["sessoes_carros"]+=sum(car.sessions for car in t.cars)
        for j in range(attended): t.audit["sessao_"+str(j)]+=1
        assert (attended==4)==(t.starts>old)
        t.session_causes={}

        if t.observer:
            t.observer.after(t, gp)
        if attended<4:
            causes=sorted(set(t.session_causes[car.uid%2] for car in t.cars if car.sessions==attended))
            t.audit["ausencia_m1_"+"+".join(causes)]+=4-attended
        t.cargo=[]
        t.receive(t.sponsor_gp, "R_gp")
        if t.due:
            t.settle(day)
        if gp < 23:
            t.commitment = t.forecast(day + 1, MONTHS[gp] + 1)
            t.reserve = t.commitment + t.policy[0] * (t.wage + t.maintenance)
            service(t, day, nextday)
        planning.step(t,day,True)
    results.sort()
    finish = sorted(
        (
            (-frac, time + pos * 0.25, uid, t, p, fast)
            for pos, (_, uid, time, frac, t, p, fast) in enumerate(results)
            if frac >= 0.9
        )
    )
    if not finish:
        return
    best = min(finish, key=lambda row: row[-1])[2]
    for j, (_, _, uid, t, p, _) in enumerate(finish):
        points = (POINTS[j] if j < 10 else 0) + int(uid == best)
        t.points += points
        p.points += points
        if j < 10:
            t.receive(t.cost(PRIZES[j] * 1000 * t.mult), "R_premios")
        if j < 3:
            t.reputation(0.5 if not j else 0.2)
            t.audit["D_piloto"] += m.pct(p.salary, (30, 20, 10)[j])
            t.invoice("salario", m.pct(p.salary, (30, 20, 10)[j]), day, creditor=p)
    if results:
        _, _, _, _, t, p, _ = results[0]
        t.audit["D_piloto"] += m.pct(p.salary, 10)
        t.invoice("salario", m.pct(p.salary, 10), day, creditor=p)
