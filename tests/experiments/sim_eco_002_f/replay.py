"""Check that selected century-long trajectories replay independently of batch size."""
import argparse
from pathlib import Path

import pandas as pd

from run import engine

parser = argparse.ArgumentParser()
parser.add_argument("raw", type=Path)
args = parser.parse_args()
seeds = (530001, 530064, 530128)
for arm in ("controle_indexado", "estrategia_f"):
    sim = engine(arm == "estrategia_f")
    replay = sim.World(seeds, sim.SCENARIOS[arm]).simulate(100)
    source = pd.read_csv(args.raw / (arm + ".csv.gz"), chunksize=128 * 42,
                         float_precision="round_trip", low_memory=False)
    count = 0
    for current, expected in zip(replay, source, strict=True):
        expected = expected[expected.seed.isin(seeds)].reset_index(drop=True)
        pd.testing.assert_frame_equal(current, expected, check_dtype=False, check_exact=True)
        count += len(current)
    assert count == len(seeds) * 42 * 100
    print(f"{arm}: {count} registros reproduzidos exatamente nas sementes {seeds}", flush=True)
