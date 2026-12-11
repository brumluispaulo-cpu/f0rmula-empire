"""Check exact CSV rows for three seeds at all seasons in each treatment."""
import csv
import gzip
from pathlib import Path
import sys

from run_g import World

SEEDS = [530001, 530064, 530128]

for arm in ("G1", "G2", "G3"):
    path = Path(sys.argv[1]) / (arm + ".csv.gz")
    with gzip.open(path, "rt", newline="") as zipped:
        original = csv.reader(zipped)
        header = next(original)
        for year, actual in enumerate(World(SEEDS, arm).simulate(100), 1):
            expected = [row for row in (next(original) for _ in range(128 * 42))
                        if int(row[0]) in SEEDS]
            rows = list(csv.reader(actual.to_csv(index=False, header=False).splitlines()))
            assert list(actual.columns) == header and rows == expected, (arm, year)
        assert next(original, None) is None
    print(f"{arm}: replay exato de 12.600 registros nas sementes {SEEDS}", flush=True)
