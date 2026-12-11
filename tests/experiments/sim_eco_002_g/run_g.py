"""Run G treatments against the unmodified SIM-ECO-001 simulator."""
import argparse
from contextlib import contextmanager
import gzip
import hashlib
import os
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
ORIGINAL = Path(os.environ.get("SIM_ECO_ORIGINAL", HERE.parent / "sim_eco_001")).resolve()
if not ORIGINAL.is_dir():
    ORIGINAL = HERE.parent / "FORMULA-EMPIRE-SIM-ECO-001-SOURCE"
EXPECTED = {
    "simulate.py": "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5",
    "verify_results.py": "62ece3c32048e8b6eb9e86171dab06015fec6208c2c15d50cbe957f33b846092",
    "lab_data.json": "eef613aa5e2ebbcf33fbf0f4ba8b66fda2c0efcd897eba63a4631ed7a74d4375",
}
for filename, expected in EXPECTED.items():
    if hashlib.sha256((ORIGINAL / filename).read_bytes()).hexdigest() != expected:
        raise ValueError(f"SHA-256 divergente: {ORIGINAL / filename}")
sys.path.insert(0, str(ORIGINAL))
import simulate as sim

CAPITAL = np.array([20, 25, 30])
TV = np.array([2_500_000, 6_000_000, 16_000_000]) * 100
MARKETING = np.array([
    [5, 8.75, 12.5, 16.25, 20],
    [7.5, 11.875, 16.25, 20.625, 25],
    [10, 15, 20, 25, 30],
])
LOGISTICS = np.array([
    [3, 4, 5, 6, 7],
    [4, 5, 6, 7, 8],
    [4.5, 5.5, 6.5, 7.5, 8.5],
])
FUEL = np.array([
    [1, 1.5, 2, 2.5, 3],
    [1.25, 1.9375, 2.625, 3.3125, 4],
    [1.5, 2.25, 3, 4, 5],
])


class CategoryRates:
    def __init__(self, world, rates):
        self.world = world
        self.rates = rates

    def __getitem__(self, levels):
        return self.rates[self.world.tier, levels]


@contextmanager
def treatment_rates(world):
    # These substitutions apply only during a single world's method call.
    original = sim.MARK, sim.LOGISTICS, sim.FUEL, sim.ECON
    sim.MARK = CategoryRates(world, MARKETING)
    sim.LOGISTICS = CategoryRates(world, LOGISTICS * 10)
    sim.FUEL = CategoryRates(world, FUEL * 10)
    sim.ECON = {**sim.ECON, "tv": TV}
    try:
        yield
    finally:
        sim.MARK, sim.LOGISTICS, sim.FUEL, sim.ECON = original


class World(sim.World):
    def __init__(self, seeds, scenario):
        super().__init__(seeds, sim.SCENARIOS["receita_indexada"])
        self.expenses_and_tv = scenario in {"G2", "G3"}
        self.endowment = np.zeros_like(self.book.cash)
        if scenario in {"G1", "G3"}:
            self.endowment = sim.ratio(sim.CAP[self.tier], CAPITAL[self.size])
            self.book.cash += self.endowment

    def initialize_season(self, year):
        if self.expenses_and_tv:
            with treatment_rates(self):
                return super().initialize_season(year)
        return super().initialize_season(year)

    def credit_and_recovery(self, forecast, day):
        if self.expenses_and_tv:
            # The original credit rule reads the fixed TV guarantee.
            original = sim.ECON
            sim.ECON = {**sim.ECON, "tv": TV}
            try:
                return super().credit_and_recovery(forecast, day)
            finally:
                sim.ECON = original
        return super().credit_and_recovery(forecast, day)

    def output(self, tier):
        data = super().output(tier)
        contribution = self.endowment if self.year == 1 else np.zeros_like(self.endowment)
        return data.assign(opening_endowment=contribution, experimental_opening_equity=contribution)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scenario", choices=("G1", "G2", "G3"))
    parser.add_argument("--runs", type=int, default=128)
    parser.add_argument("--years", type=int, default=100)
    parser.add_argument("--first-seed", type=int, default=530001)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    output = args.output
    output.parent.mkdir(parents=True, exist_ok=True)
    temporary = output.with_suffix(".partial.gz")
    world = World(range(args.first_seed, args.first_seed + args.runs), args.scenario)
    with temporary.open("wb") as raw:
        with gzip.GzipFile(filename="", fileobj=raw, mode="wb", mtime=0, compresslevel=3) as zipped:
            for year, data in enumerate(world.simulate(args.years), 1):
                data.to_csv(zipped, index=False, header=year == 1)
                if year % 10 == 0:
                    print(f"{args.scenario}: {year} temporadas, {args.runs} sementes", flush=True)
    temporary.replace(output)


if __name__ == "__main__":
    main()
