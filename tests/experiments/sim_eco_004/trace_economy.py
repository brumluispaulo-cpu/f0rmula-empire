"""Apenas A0. Observadores em processo isolado, sem gravar no estado da equipe."""

import csv
import gzip
import tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from unittest.mock import patch

import pilot6
import race
from session_a0 import quote
from simulate import Team

OUT = Path("fase9")
SEEDS = (530001, 530002)


def run(seed):
    swap = race.swap
    settle = Team.settle
    before = pilot6.Audit.before
    after = pilot6.Audit.after
    blocked = {}
    gaps = {}

    def observe_settle(t, day):
        now = 365 * (t.year - 1) + day
        if t.due and now - min(o["vencimento"] for o in t.due) >= 90:
            k = t.year, t.id, t.c
            values = sum(o["valor"] for o in t.due)
            if k not in gaps or values > gaps[k][1]:
                gaps[k] = day, values, t.cash, max(0, values - t.cash)
        return settle(t, day)

    def snapshot(t, car, stage):
        missing = pilot6.missing(t, car)
        stock = sum(any(u.c == c and u.hp > 0 for u in t.spares) for c in missing)
        cargo = sum(any(u.c == c and u.hp > 0 for u in t.cargo) for c in missing)
        return [
            stage,
            "|".join(missing),
            len(missing),
            stock,
            cargo,
            len(t.spares),
            len(t.cargo),
            t.cash,
            t.available(),
            quote(t, missing),
            t.logistics,
            t.tyre_price,
        ]

    def observe_swap(t, car, session):
        result = swap(t, car, session)
        if t.c == "B" and session != "TL1" and not race.complete(t, car):
            blocked[car.uid] = snapshot(t, car, session)
        return result

    def observe_before(self, t, drivers, gp):
        before(self, t, drivers, gp)
        if t.c == "B":
            for car in t.cars:
                blocked[car.uid] = snapshot(t, car, "base")

    def observe_after(self, t, gp):
        if t.c == "B":
            for i, car in enumerate(t.cars):
                if not car.started:
                    row = blocked[car.uid]
                    assert not car.paid or row[0] != "base"
                    writer.writerow([seed, t.year, t.id, gp + 1, i + 1, *row])
        after(self, t, gp)

    with tempfile.TemporaryDirectory() as root:
        path = Path(root)
        with (path / "extra").open("w") as file:
            writer = csv.writer(file, lineterminator="\n")
            writer.writerow(
                "seed year id gp seat etapa tipos n estoque carga estoque_total carga_total saldo margem preco viagem pneus".split()
            )
            with (
                patch.object(Team, "settle", observe_settle),
                patch.object(race, "swap", observe_swap),
                patch.object(pilot6.Audit, "before", observe_before),
                patch.object(pilot6.Audit, "after", observe_after),
            ):
                pilot6.run((path, seed, 0))
        files = list(path.glob("*.csv"))
        assert len(files) == 5
        for p in files:
            assert p.read_bytes() == gzip.decompress(
                (Path("fase8/dados") / (p.name + ".gz")).read_bytes()
            ), p
        (OUT / f"extra-{seed}.csv.gz").write_bytes(
            gzip.compress((path / "extra").read_bytes(), mtime=0)
        )
        with (OUT / f"crise-{seed}.csv").open("w") as f:
            w = csv.writer(f, lineterminator="\n")
            w.writerow("seed year id category dia devido caixa falta".split())
            for k, v in gaps.items():
                w.writerow([seed, *k, *v])
        print(seed, "5 CSVs iguais a fase8", len(gaps), "crises")


if __name__ == "__main__":
    with ProcessPoolExecutor(2) as pool:
        list(pool.map(run, SEEDS))
