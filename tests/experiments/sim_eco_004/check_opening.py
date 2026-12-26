"""Checagem da abertura D10/D11 nas combinações iniciais do piloto."""

from collections import Counter
from statistics import fmean
import model as m
from simulate import Team, initial
from people import stream


def check(seed):
    for tid, values in enumerate(initial(seed)):
        cat, age, p, _ = values
        t = Team(seed, 0, tid, *values)
        plus = m.facility_increments(m.PROFILES[p], cat, age, stream(seed, 0, 4, tid))
        assert sum(plus.values()) == age and min(plus.values()) >= 0
        minimum = 1 + 2 * m.index(cat)
        for k, n in t.f.items():
            assert n == plus[k] + (minimum if k in m.FAC[:4] else 0)
            assert n <= minimum + 2 and (k != "almoxarifado" or n <= 5)
        assert cat != "B" or t.f["centro_hibrido"] == 0
        if not age:
            assert sum(t.f.values()) == 4
    totals = Counter()
    for cat in "BSG":
        extreme = 0
        for i in range(500):
            versions = m.opening_attributes(cat, stream(seed, 0, 10, i))
            relative = []
            for c, vals in versions.items():
                for a in ("confiabilidade", "durabilidade", "complexidade"):
                    assert vals[a] == round(vals[a], 1)
                for name, d in m.CAT["componentes"][c].items():
                    value = vals[name]
                    f = d["faixas"][cat]
                    assert f["min"] <= value <= f["max"]
                    if d["unidade"] == "indice":
                        assert value == round(value, 1)
                    elif value != round(value, 1):
                        totals[cat] += 1
                    relative.append(
                        (value / f["ref"] - 1) * (1 if d["sentido"] == "+" else -1)
                    )
            extreme = max(extreme, abs(fmean(relative)))
        assert extreme <= 0.015 and totals[cat] > 0
        print(
            seed,
            cat,
            "500 versões, máximo |desvio médio|",
            f"{extreme:.12%}",
            "físicos com precisão adicional",
            totals[cat],
        )
    print(seed, "42 equipes com incrementos e mínimos verificados")


if __name__ == "__main__":
    for seed in (530001, 530002):
        check(seed)
