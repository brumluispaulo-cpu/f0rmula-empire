import commerce
"""Medição de unidades físicas e seleção D52. Sem sorteios no orçamento."""

import model as m
from people import stream


def occupied(t):
    return t.materials + len(t.spares) + len(t.pending) + sum(len(car.orders) for car in t.cars)


def capacity(t):
    return m.warehouse_capacity(t.f["almoxarifado"])


def sample(t):
    n = occupied(t)
    t.audit["ocupacao_n" + str(t.f["almoxarifado"])] += n
    t.audit["amostras_n" + str(t.f["almoxarifado"])] += 1
    limit = capacity(t)
    assert n >= 0
    t.audit["vagas_amostras"] += 1
    t.audit["vagas_ocupadas"] += n
    t.audit["vagas_fracao"] += n / limit
    t.audit["vagas_max"] = max(n, t.audit["vagas_max"])


def expire(t):
    t.audit["expiradas"] += len(t.offers)
    t.offers.clear()


def month(t, mo):
    from prevention import normal

    expire(t)
    t.offer_month = mo
    if t.market_arm in ("C2", "C3"):
        if m.COMPLETE:
            t.offers=commerce.catalog(t)
            t.audit["ofertadas"]+=len(t.offers)
            return
        prices = {c: normal(t, c) for c in t.versions if c not in m.EXCLUDED}
        t.offers = m.used_offer(
            dict(category=t.c, prices=prices, year=t.year), mo, t.offer_rng
        )
        t.audit["ofertadas"] += len(t.offers)


def opening(t):
    if m.COMPLETE:
        commerce.start(t)
    t.offers = []
    t.offer_month = -1
    t.offer_rng = stream(t.seed, t.year, 520, t.id)


def record(t, u, kind, price, lead):
    import metrics
    if m.COMPLETE and kind!='fabrica':
        commerce.record(t,u,price)
    metrics.acquire(t,u,kind,price,lead)
    if u.adapted:
        t.audit["adaptadas_fabricadas"] += 1
    u.origin = kind
    a = t.audit
    a[kind + "_unidades"] += 1
    a[kind + "_gasto"] += price
    a[kind + "_prazo"] += lead


def installed(a, u, replaced):
    import metrics
    metrics.install(u)
    kind = getattr(u, "origin", None)
    if not kind or a is None:
        return
    a[kind + "_instalacoes"] += 1
    a[kind + "_condicao"] += u.hp
    a[kind + "_conf"] += u.d["confiabilidade"]
    a[kind + "_trocas"] += int(replaced)


def choose(
    t, c, day, deadline, own, duration, stock, limit, essential=False, offers=None
):
    from prevention import normal, costs

    fab, units, _ = costs(t, c)
    full = t.cost(fab + 15000 * units)
    new = normal(t, c)
    base = dict(
        component=c,
        condition=100,
        reliability=50, durability=50,
    )
    regular = t.available() if essential else limit
    options = [
        dict(base, kind="normal", price=new, days=7, limit=regular),
        dict(
            base,
            kind="expresso",
            price=new + m.express_order(t.c, 1, t.year),
            days=4,
            limit=limit,
        ),
    ]
    if m.COMPLETE:
        options=[]
        if c in t.new:
            options.append(dict(base,kind='normal',days=2,limit=regular,**t.new[c]))
    if own:
        options.append(
            dict(
                base,
                kind="fabrica",
                price=full,
                days=duration,
                stock_credit=full - t.cost(fab + 15000 * (units - stock)),
                reliability=t.versions[c]["confiabilidade"], durability=t.versions[c]["durabilidade"],
                limit=regular,
            )
        )
    options.extend(
        dict(o, limit=limit)
        for o in (t.offers if offers is None else offers)
        if o["component"] == c
    )
    return m.sourcing_choice(
        dict(month=t.offer_month, options=options),
        dict(component=c, deadline=deadline),
        day,
    )


def take(t, option, ready, seat):
    from engineering import Unit

    c = option["component"]
    assert option["month"] == t.offer_month
    t.offers.remove(next(o for o in t.offers if o["number"] == option["number"]))
    unit = Unit(t, c, option["attrs"], ready, "usada", seat)
    unit.offer=option
    unit.hp = option["condition"]
    t.audit["compradas"] += 1
    return unit


def liquidate_used(t):
    from prevention import costs

    for u in t.spares[:]:
        if getattr(u, "origin", None) == "usada":
            fab, units, _ = costs(t, u.c)
            t.receive(m.resale_value(t.cost(fab + 15000 * units), u.hp), "R_liquidacao")
            t.spares.remove(u)
            t.audit["usadas_vendidas"] += 1


# Observador opcional MED-01. Não participa da escolha nem consome aleatoriedade.
observe_order = None
