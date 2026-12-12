"""Piloto instrumentado A0–A3 com registro por equipe e GP."""

import csv
import sys
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import pandas as pd
from simulate import world, m


def missing(t, car):
    return [c for c in t.versions if c not in car.units or car.units[c].hp <= 0]


class Audit:
    def __init__(self, writer):
        self.writer = writer
        self.rows = []
        writer.writerow(
            "seed year id category profile gp seat cause components reset paid cash margin drivers phase slot".split()
        )

    def before(self, t, drivers, gp):
        self.start = t.starts
        self.cash = t.cash
        self.margin = t.available()
        self.drivers = len(drivers)
        self.travel = t.audit["viagens"]
        for car in t.cars:
            car.started = car.paid = False
            car.lack = missing(t, car)

    def after(self, t, gp):
        if hasattr(self, "actions"):
            key = [t.seed, t.year, t.id, t.c, gp + 1]
            for row in t.express_log + t.actions:
                self.actions.writerow(key + row)
            t.express_log.clear()
            self.actions.writerow(
                key + [0, "fim", "", "sobras", 0, 0, 0, "|".join(u.c for u in t.cargo)]
            )
            for seat, car in enumerate(t.cars, 1):
                if car.started and car.saved:
                    self.actions.writerow(
                        key + [seat, "fim", "", "evitada", 0, 0, 0, car.saved]
                    )
        if hasattr(self, "swaps"):
            for seat, car in enumerate(t.cars, 1):
                for n, row in enumerate(car.swaps):
                    self.swaps.writerow(
                        [
                            t.seed,
                            t.year,
                            t.id,
                            t.c,
                            gp + 1,
                            seat,
                            *row,
                            int(car.started),
                            int(
                                car.started
                                and car.saved != "emergencia"
                                and n == len(car.swaps) - 1
                            ),
                        ]
                    )
        assert t.starts - self.start == sum(car.started for car in t.cars)
        assert t.sponsor_gp == sum(
            t.slots[2 * gp + i] for i, car in enumerate(t.cars) if car.started
        )
        left = self.cash
        margin = self.margin
        travel = t.audit["viagens"] > self.travel
        if travel:
            left -= t.logistics
            margin -= t.logistics
        for i, car in enumerate(t.cars):
            if car.paid:
                left -= t.tyre_price
                margin -= t.tyre_price
            if car.started:
                continue
            parts = car.lack
            if parts:
                reasons = [car.block.get(c, "sem_pedido") for c in parts]
                cause = reasons[0]
                if car.paid:
                    t.audit["pneu_incompleto"] += t.tyre_price
            elif car.paid:
                parts = missing(t, car)
                cause = "sessao"
                reasons = [cause] * len(parts)
                t.audit["pneu_sessao"] += t.tyre_price
            elif self.drivers <= i:
                cause = "sem_piloto"
                reasons = []
            else:
                cost = t.tyre_price if travel else t.logistics
                cause = ("caixa" if left < cost else "teto") + (
                    "_pneu" if travel else "_logistica"
                )
                reasons = []
            self.writer.writerow(
                [
                    t.seed,
                    t.year,
                    t.id,
                    t.c,
                    (m.PROFILES + ["ineficiente"])[t.profile],
                    gp + 1,
                    i + 1,
                    cause,
                    "|".join(c + "=" + r for c, r in zip(parts, reasons)),
                    t.reset_reason,
                    int(car.paid),
                    self.cash,
                    self.margin,
                    self.drivers,
                    m.insolvency_phase(t.delay),
                    t.slots[2 * gp + i],
                ]
            )

    def annual(self, t, market):
        row = t.record(market)
        rev = sum(v for k, v in t.audit.items() if k.startswith("R_"))
        exp = sum(v for k, v in t.audit.items() if k.startswith("D_"))
        assert (
            rev == t.inflow
            and exp + t.audit["atraso_inicial"] - row["arrears"] == t.outflow
        ), (rev, t.inflow, exp, t.outflow, t.audit)
        self.rows.append(row | dict(t.audit))


def run(task):
    folder, seed, arm, *options = task
    variant = options[0] if options else "V2"
    path = folder / f"A{arm}-{seed}.csv"
    with (
        (folder / f"faltas-A{arm}-{seed}.csv").open("w") as f,
        path.open("w") as out,
        (folder / f"acoes-A{arm}-{seed}.csv").open("w") as actions,
        (folder / f"trocas-A{arm}-{seed}.csv").open("w") as swaps,
        (folder / f"logistica-A{arm}-{seed}.csv").open("w") as ship,
    ):
        observer = Audit(csv.writer(f, lineterminator="\n"))
        observer.actions = csv.writer(actions, lineterminator="\n")
        observer.actions.writerow(
            "seed year id category gp seat session component kind days price value status".split()
        )
        observer.swaps = csv.writer(swaps, lineterminator="\n")
        observer.swaps.writerow(
            [
                "seed",
                "year",
                "id",
                "category",
                "gp",
                "seat",
                "sessao",
                "origem",
                "componente",
                "anterior",
                "condicao",
                "largou",
                "evitada",
            ]
        )
        observer.shipping = csv.writer(ship, lineterminator="\n")
        observer.shipping.writerow(
            [
                "seed",
                "arm",
                "year",
                "id",
                "category",
                "gp",
                "empresa",
                "centavos",
                "extras",
                "levadas",
                "terra",
            ]
        )
        for j, row in enumerate(
            world(
                seed,
                arm,
                100,
                observer,
                variant,
                options[1] if len(options) > 1 else "C1",
            )
        ):
            if not j:
                w = csv.DictWriter(out, row, lineterminator="\n")
                w.writeheader()
            w.writerow(row)
            if (j + 1) % 420 == 0:
                print(seed, j + 1, flush=True)
    pd.DataFrame(observer.rows).fillna(0).to_csv(
        folder / f"contas-A{arm}-{seed}.csv", index=False
    )
    print(
        seed,
        "igual a 40d95be",
        path.read_bytes() == (Path("piloto") / path.name).read_bytes(),
    )


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    folder.mkdir(exist_ok=True)
    with ProcessPoolExecutor(2) as pool:
        list(
            pool.map(run, [(folder, s, a) for a in range(4) for s in (530001, 530002)])
        )
