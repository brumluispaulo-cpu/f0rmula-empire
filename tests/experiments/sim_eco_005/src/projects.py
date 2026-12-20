"""D53–56. Uma entrada por componente, estimativas sem efeito sobre o carro."""

from functools import lru_cache
import model as m


@lru_cache(None)
def limits(cat, cycle, c):
    from engineering import regulation

    return {
        k: dict(a["faixas"][cat], sentido=a["sentido"])
        for k, a in regulation(cat, cycle)["componentes"][c].items()
    }


def adapt(t, old, oldcat):
    cycle = (t.year - 1) // 5
    t.recovery_targets = {}
    for c in t.versions:
        if not old.get(c):
            continue
        a = limits(oldcat, cycle - 1, c)
        b = limits(t.c, cycle, c)
        before = m.performance(old[c], a)
        v = m.adapted_version(old[c], a, b)
        after = m.performance(v, b)
        assert abs(after - before * 0.5) < 1e-9
        t.versions[c] = v
        t.estimates[c] = v.copy()
        t.version[c]+=1
        t.design[c] = "adaptado"
        t.recovery_targets[c] = (t.year, before)
        t.audit["adaptacoes"] += 1
        t.audit["antes_adaptar"] += before
        t.audit["apos_adaptar"] += after


def external_design(t, c):
    if m.COMPLETE:
        return t.new[c]["attrs"].copy()
    v = {a: d["faixas"][t.c]["ref"] for a, d in t.catalog["componentes"][c].items()}
    return dict(v, confiabilidade=50, durabilidade=50, complexidade=50, condicao=100)


def acquire(t, c, u):
    if not t.versions[c]:
        t.versions[c] = dict(u.d, condicao=100)
        t.estimates[c] = t.versions[c].copy()
        t.design[c] = "adquirido"


def aero(c):
    from engineering import DATA

    return DATA[c][0] in (0, 1)


def test_effect(t, c, kind, scope, precision, level):
    """Aplica apenas às estimativas e margens do conjunto testado."""
    components = (
        [c]
        if scope == "projeto"
        else [k for k in t.versions if kind != "tunel" or aero(k)]
    )
    for k in components:
        if k != c and not t.versions[k]:
            continue
        t.audit["testado_" + k] += 1
        if k == c:
            continue
        if k in t.jobs:
            job = list(t.jobs[k])
            job[4] = m.test_margin(job[4], precision, level, kind)
            t.jobs[k] = tuple(job)
        if t.design.get(k) == "adaptado":
            continue
        estimate = t.estimates[k].copy()
        v = t.versions[k]
        before = t.margins.get(k, 0.4)
        after = m.test_margin(before, precision, level, kind)
        for key in t.catalog["componentes"][k]:
            estimate[key] = v[key] + (estimate[key] - v[key]) * after / before
        if kind == "pista":
            estimate["confiabilidade"] = m.clip(
                v["confiabilidade"] * (1 + t.engine.uniform(-after, after))
            )
        t.estimates[k] = estimate
        t.margins[k] = after
    return m.test_margin(0.4, precision, level, kind)


def test_plan(t, c, day, duration, precision, budget):
    # Uma simulação por decisão. Escopo integrado quando há mais projetos.
    for kind in ("tunel", "sc") if aero(c) else ("sc",):
        if day < t.test_until[kind]:
            continue
        level = t.f["tunel" if kind == "tunel" else "supercomputador"]
        quota = ((10, 15, 20) if kind == "tunel" else (50, 60, 70))[t.i]
        if t.tests[kind] >= quota:
            continue
        owner = (
            "proprio"
            if t.tests[kind] < (2 if kind == "tunel" else 7) * level
            else "externo"
        )
        scope = "carro" if kind == "tunel" or t.jobs else "projeto"
        price = m.test_cost(kind, scope, owner, t.c, t.year)
        if price > budget or not t.optional(price) or not t.spend(price, item="testes"):
            continue
        before = [
            tuple((k, id(u), tuple(u.d.items())) for k, u in car.units.items())
            for car in t.cars
        ]
        margin = test_effect(
            t, c, kind, scope, precision, level if owner == "proprio" else 0
        )
        assert before == [
            tuple((k, id(u), tuple(u.d.items())) for k, u in car.units.items())
            for car in t.cars
        ]
        t.test_until[kind] = day + duration + 3
        t.tests[kind] += 1
        key = kind + "_" + scope + "_" + owner
        t.audit[key] += 1
        t.audit["custo_" + key] += price
        if hasattr(t.observer, "test"):
            t.observer.test(t, day, c, kind, scope, owner, price)
        return margin, price
    return 0.4, 0
