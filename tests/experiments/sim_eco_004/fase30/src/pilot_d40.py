"""Apenas dois mundos A0. Reutiliza observador financeiro e de corridas."""

import csv
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from financial import project
from pilot6 import run


def main(folder, variant="V2", market_arm="C1"):
    if market_arm not in ("C1", "C2"):
        raise ValueError(market_arm)
    if variant not in ("V1", "V2"):
        raise ValueError(variant)
    folder.mkdir(exist_ok=False)
    seeds = (530001, 530002)
    with ProcessPoolExecutor(2) as pool:
        list(pool.map(run, [(folder, seed, 0, variant, market_arm) for seed in seeds]))
    n = 0
    with (folder / "registros_financeiros.csv").open("w") as out:
        for seed in seeds:
            with (folder / f"A0-{seed}.csv").open() as f:
                for row in csv.DictReader(f):
                    data = project(row)
                    if not n:
                        writer = csv.DictWriter(out, data, lineterminator="\n")
                        writer.writeheader()
                    writer.writerow(data)
                    n += 1
    assert n == 8400
    print(n, "registros financeiros")


if __name__ == "__main__":
    main(Path(sys.argv[1]), *sys.argv[2:])
