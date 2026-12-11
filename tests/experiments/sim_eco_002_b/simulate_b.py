"""SIM-ECO-002-B: expense-reduction strategy on top of the unmodified SIM-ECO-001 simulator.

The common simulator (../sim_eco_001/simulate.py, commit 1a751dfc) is imported, never edited.
Only three price tables are swapped in the treatment process. Every other parameter, policy,
initial condition and random stream is the common one. Not a normative decision.
"""
from dataclasses import replace, fields
from pathlib import Path
import argparse
import gzip
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
COMMON_DIR = HERE.parent / "sim_eco_001"
if str(COMMON_DIR) not in sys.path:
    sys.path.insert(0, str(COMMON_DIR))
import simulate as common  # noqa: E402  (the SIM-ECO-001 module, unchanged)

# Per-GP charge = annual cap × level / 24. Units follow the common simulator:
# LOGISTICS and FUEL in per-mille of the annual cap (divisor 24000), MARK in percent (divisor 2400).
REFERENCE_PRICES = {
    "MARK": common.MARK.copy(),            # 10, 15, 20, 25, 30 % of cap a year
    "LOGISTICS": common.LOGISTICS.copy(),  # 4.5, 5.5, 6.5, 7.5, 8.5 %
    "FUEL": common.FUEL.copy(),            # 1.5, 2.25, 3, 4, 5 %
}
B_PERCENT = {  # Assigned by the SIM-ECO-002-B task, annual % of the cap.
    "MARK": [5, 8.75, 12.5, 16.25, 20],
    "LOGISTICS": [3, 4, 5, 6, 7],
    "FUEL": [1, 1.5, 2, 2.5, 3],
}
UNIT = {"MARK": 1, "LOGISTICS": 10, "FUEL": 10}
B_PRICES = {k: np.array(v, dtype=float) * UNIT[k] for k, v in B_PERCENT.items()}

# Common protocol SIM-ECO-002: full 3% indexation of TV and prizes, 40% investor cut (60% of base)
# and the free-cash reducer kept. This is exactly the SIM-ECO-001 "receita_indexada" configuration.
CONTROL = replace(common.MAIN, indexed_public=True)
assert CONTROL == common.SCENARIOS["receita_indexada"]
assert CONTROL.cut and CONTROL.reducer and CONTROL.inflation == .03

ARMS = {
    "controle_indexado": (CONTROL, REFERENCE_PRICES),
    "reducao_despesas": (CONTROL, B_PRICES),
}
# Registered so the common verifier can read the configuration of each arm.
for _name, (_cfg, _) in ARMS.items():
    common.SCENARIOS.setdefault(_name, _cfg)


def use_prices(prices):
    """Install a price table in the common module and return the previous one."""
    previous = {k: getattr(common, k) for k in prices}
    for key, value in prices.items():
        setattr(common, key, np.asarray(value))
    return previous


def annual_percent(prices):
    return {k: np.asarray(v, dtype=float) / UNIT[k] for k, v in prices.items()}


def config_differences(a, b):
    return [f.name for f in fields(a) if getattr(a, f.name) != getattr(b, f.name)]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("arm", choices=ARMS)
    parser.add_argument("--years", type=int, default=100)
    parser.add_argument("--runs", type=int, default=128)
    parser.add_argument("--first-seed", type=int, default=530001)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    cfg, prices = ARMS[args.arm]
    use_prices(prices)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temp = args.output.with_suffix(".partial.gz")
    world = common.World(list(range(args.first_seed, args.first_seed + args.runs)), cfg)
    with temp.open("wb") as f, gzip.GzipFile(filename="", fileobj=f, mode="wb", mtime=0, compresslevel=3) as zipped:
        for year, data in enumerate(world.simulate(args.years), 1):
            data.to_csv(zipped, index=False, header=year == 1)
            if year % 10 == 0:
                print(f"{args.arm}: {year} temporadas, {args.runs} sementes", flush=True)
    temp.replace(args.output)


if __name__ == "__main__":
    main()
