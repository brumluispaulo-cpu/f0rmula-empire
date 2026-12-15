import materiais30 as mat30, industria30 as rev
import industrial as ind
import weekly
import commerce as trade
"""D41/D42. A condição é percentual e os valores são centavos nominais."""

import model as m
import projects as pj
import sourcing as src
from engineering import DATA, Unit


def funds(t, minimum):
    room = min(t.available(), t.cash - sum(o["valor"] for o in t.due))
    if t.id == 0 and t.career != "fim":
        return room
    return min(room, t.cash - minimum - 1)


def warn(t, minimum, price):
    if t.id == 0 and t.career != "fim" and t.cash - price <= minimum:
        t.audit["alerta_D43"] += 1


def value_state(t, gp):
    return dict(
        prizes=t.prizes, last_place=t.cost(500000 * t.mult), slots=t.slots, gp=gp
    )


def costs(t, c):
    _, _, fab, _, days, mat, _, _ = DATA[c]
    units = mat + t.i * (2 if c in ("motor", "chassi") else 1)
    return fab * 1000 * t.mult, units, days


def normal(t, c):
    fab, units, _ = costs(t, c)
    return t.cost(1.5 * fab + 15000 * units)


def external(t,c,day,seat,choice=None):
    v=weekly.take(t,c,choice) if choice is not None else weekly.emergency(t,c)
    return Unit(t, c, v, day, "externo", seat)


def log(t, seat, session, c, kind, lead, price, value, status):
    t.actions.append([seat + 1, session, c, kind, lead, price, value, status])


def prepare(t, gp, days, day):
    t.actions = []
    t.emergency_used = False
    t.values = value_state(t, gp)
    tech = t.skill[2]
    duration = {
        c: DATA[c][4] * (1, 1.1, 1.2)[t.i] * (1 - 0.004 * (tech["velocidade"] - 50))
        for c in t.versions
        if t.versions[c]
    }
    state = dict(stock=t.spares+t.pending, cars=t.cars, days=days, km_gp=495, duration=duration)
    level = t.f["fabrica"]
    cap = m.slots(level)
    minimum = t.minimum(day, gp)
    for seat, c, left in m.prevention_orders(state, day):
        value = m.absence_value(t.values, seat)
        fab, units, _ = costs(t, c)
        own = duration.get(c, 999) <= left and sum(x > day for x in t.factory) < cap
        stock = min(units, t.materials) if own else 0
        if m.ARM=="F2" and day >= days[0] - 7 and day >= 59:
            own=False
            stock=0
        option = None
        if t.market_arm == "C3" or (t.market_arm == "C2" and c not in m.EXCLUDED):
            option = src.choose(
                t,
                c,
                day,
                day + left,
                own,
                duration.get(c),
                stock,
                min(value - 1, funds(t, minimum)),
            )
            if not option:
                continue
            if option:
                own = option["kind"] == "fabrica"
                if not own:
                    stock = 0
        express = not own and left < 7
        kind = "fabrica" if own else "expresso" if express else "normal"
        price = (
            t.cost(fab + 15000 * (units - stock))
            if own
            else normal(t, c) + (m.express_order(t.c, 1, t.year) if express else 0)
        )
        lead = duration[c] if own else 4 if express else 7
        if option:
            kind = option["kind"]
            price = (
                option["price"]
                + option.get("freight", 0)
                - option.get("stock_credit", 0)
            )
            lead = option["days"]
        status = (
            "prazo"
            if lead > left
            else "valor"
            if price >= value
            else "recursos"
            if price > funds(t, minimum)
            else "estoque"
            if src.occupied(t) >= src.capacity(t) and not trade.make_room(t,day)
            else "ok"
        )
        log(t, seat, "base", c, kind, left, price, value, status)
        if status != "ok":
            continue
        if src.observe_order:
            src.observe_order(
                t, seat, c, day, day + left, "prevencao", kind, price, 0, minimum, value
            )
        warn(t, minimum, price)
        if not t.spend(price, item="fabricacao" if own else "externa"):
            raise ArithmeticError
        if own:
            ind.material(t,units,stock)
            t.materials -= stock
            t.factory.append(day + lead)
            t.built += 1
            t.estimates[c] = t.versions[c]
            u = Unit(t, c, t.versions[c], day + lead, "fabrica", seat,option.get("mix") if option else None,price,option.get("alternative") if option else None)
        elif kind == "usada":
            u = src.take(t, option, day + lead, seat)
        else:
            u = external(t, c, day + lead, seat,option)
        src.record(t, u, kind, price, lead)
        u.preventive = True
        t.spares.append(u)


def rescue(t, car, session, seat, day):
    if ind.A:return
    missing = [
        c for c, u in car.units.items() if u.hp <= 0 or getattr(u, "broken", False)
    ]
    available = {
        u.c for u in t.spares + t.cargo if u.hp > 0 and not getattr(u, "broken", False)
    }
    minimum = t.minimum(day, t.values["gp"], True)
    s = dict(
        t.values,
        missing=missing,
        available=available,
        prices={c: normal(t, c) for c in missing},
        seat=seat,
        used=t.emergency_used,
        hours=4,
        funds=funds(t, minimum),
    )
    result = m.emergency_purchase(s, session)
    value = m.absence_value(s, seat)
    if not result:
        for c in missing:
            price = 2 * s["prices"][c]
            why = (
                "vedada"
                if c in ("motor", "cambio", "ers")
                else "estoque"
                if c in available
                else "limite"
                if t.emergency_used
                else "valor"
                if price >= value
                else "recursos"
            )
            log(t, seat, session, c, "emergencia", 0, price, value, why)
        return
    c, price = result
    if src.observe_order:
        src.observe_order(
            t, seat, c, day, day, session, "emergencia", price, 0, minimum, value
        )
    warn(t, minimum, price)
    if not t.spend(price, item="externa"):
        raise ArithmeticError
    t.emergency_used = True
    t.spares.append(car.units[c])
    t.audit["retiradas"]+=1
    car.units[c] = external(t, c, day + 4 / 24, seat)
    src.record(t, car.units[c], "emergencia", price, 4 / 24)
    src.installed(t.audit, car.units[c], True)
    car.last_origin = "emergencia"
    car.changed = True
    car.saved = "emergencia"
    log(t, seat, session, c, "emergencia", 0, price, value, "ok")
