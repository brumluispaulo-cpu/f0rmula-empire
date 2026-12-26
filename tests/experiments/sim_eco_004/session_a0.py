"""Observador A0. Não consome sorteios nem realiza compras."""

import csv
import gzip
import io
import math
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import pandas as pd

from engineering import DATA
from pilot6 import Audit
from simulate import m, world

OUT = Path("sessoes")
BASE = Path("fase7/dados")
SEEDS = (530001, 530002)
STAGES = ("TL1", "TL2", "Q", "GP")


def quote(t, parts):
    price = 0
    for c in parts:
        _, _, fab, _, _, mat, *_ = DATA[c]
        qty = mat + t.i * (2 if c in ("motor", "chassi") else 1)
        price += t.cost(fab * 1500 * t.mult + qty * 15000)
    return price


class Sessions(Audit):
    def __init__(self, writer):
        super().__init__(writer)
        self.failures = []
        self.stats = defaultdict(Counter)

    def session(
        self,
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
    ):
        low = min(initial.values())
        reference = -math.log(0.97) / 305
        expected = (
            reference
            * (1.5 - car.conf / 100)
            * (1 + 4 * (max(0, 30 - low) / 30) ** 2)
            * (1.5 if temp > 110 else 1)
            * [0.6, 0.8, 1, 1.4, 1.9][ag - 1]
        )
        assert math.isclose(hazard, expected, abs_tol=1e-15)
        p = -math.expm1(-hazard * exposure)
        stage = STAGES[j]
        stats = self.stats[t.c, t.year, stage, low < 30]
        stats.update(
            {
                "n": 1,
                "km": km,
                "exposicao": exposure,
                "esperado": p,
                "variancia": p * (1 - p),
                "base": -math.expm1(-reference * exposure),
                "quebra": int(broken is not None),
            }
        )
        if j == 3:
            self.incidents = t.incidents
            return
        assert t.incidents == self.incidents
        if not failure:
            return
        zeros = [c for c, u in car.units.items() if u.hp == 0]
        assert zeros and (broken is None or broken in zeros)
        reason = "quebra" if broken else "desgaste"
        stats["ausencias"] += 1
        primary = broken or min(zeros, key=lambda c: initial[c] / car.units[c].rate)
        cost = quote(t, zeros)
        inventory = Counter(u.c for u in t.spares)
        matches = [c for c in zeros if inventory[c]]
        autonomy = [
            max((u.hp / u.rate for u in t.spares if u.c == c), default=0) for c in zeros
        ]
        self.failures.append(
            {
                "seed": t.seed,
                "year": t.year,
                "id": t.id,
                "category": t.c,
                "profile": m.PROFILES[t.profile],
                "gp": gp + 1,
                "seat": seat + 1,
                "sessao": stage,
                "causa": reason,
                "componente": primary,
                "zeradas": "|".join(zeros),
                "condicoes": "|".join(str(initial[c]) for c in zeros),
                "minima": low,
                "conf": car.conf,
                "km_previsto": exposure,
                "km": km,
                "p": p,
                "caixa": t.cash,
                "preco": cost,
                "caixa_repor": int(t.cash >= cost),
                "disponivel_repor": int(t.available() >= cost),
                "reparo": "inutilizavel",
                "reserva": t.reserve,
                "estoque": len(t.spares),
                "tipos_cobertos": "|".join(matches),
                "alguma": int(bool(matches)),
                "todas": int(len(matches) == len(zeros)),
                "autonomia_min_km": min(autonomy),
                "estoque_por_tipo": "|".join(
                    f"{c}={n}" for c, n in sorted(inventory.items())
                ),
                "extras_mesmo_tipo": sum(u.c == primary for u in t.spares),
            }
        )

    def before(self, t, drivers, gp):
        super().before(t, drivers, gp)
        self.incidents = t.incidents


def run(seed):
    buf = io.StringIO()
    observer = Sessions(csv.writer(buf, lineterminator="\n"))
    rows = list(world(seed, 0, 100, observer))
    annual = io.StringIO()
    writer = csv.DictWriter(annual, rows[0], lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    for name, raw in [
        ("A0", annual.getvalue()),
        ("faltas-A0", buf.getvalue()),
    ]:
        assert raw.encode() == gzip.decompress(
            (BASE / f"{name}-{seed}.csv.gz").read_bytes()
        ), name
    fail = pd.DataFrame(observer.failures)
    keys = ["seed", "year", "id", "category", "profile", "gp", "seat"]
    expected = pd.read_csv(io.StringIO(buf.getvalue())).query("cause=='sessao'")
    assert not fail.duplicated(keys).any()
    pd.testing.assert_frame_equal(fail[keys], expected[keys].reset_index(drop=True))
    assert all(
        set(x.split("|")) == {c.split("=")[0] for c in y.split("|")}
        for x, y in zip(fail.zeradas, expected.components)
    )
    (OUT / f"eventos-{seed}.csv.gz").write_bytes(
        gzip.compress(fail.to_csv(index=False).encode(), mtime=0)
    )
    stats = pd.DataFrame(
        [
            dict(seed=seed, category=c, year=y, sessao=j, abaixo30=low, **v)
            for (c, y, j, low), v in observer.stats.items()
        ]
    ).fillna(0)
    assert stats.quebra.sum() == sum(x["breaks"] for x in rows)
    stats.to_csv(OUT / f"risco-{seed}.csv", index=False)
    print(
        seed,
        len(rows),
        len(fail),
        "registros anuais e faltas idênticos, chaves, componentes e quebras OK",
    )


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    with ProcessPoolExecutor(2) as pool:
        list(pool.map(run, SEEDS))
