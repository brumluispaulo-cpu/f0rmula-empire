"""Reprojetar os dados anuais sem simular. Executar a partir de sim_eco_004."""
import csv
import sys
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from financial import project
from relatorio14 import read, BASE

assert __debug__
with Path(sys.argv[1]).open("x", newline="", encoding="utf-8") as f:
    writer = None
    for seed in range(530097, 530129):
        assert len(read(seed)[-1]) == 4200
        df = pd.read_csv(BASE / str(seed) / "anual.csv.zst", dtype=str, low_memory=False)
        for row in df.to_dict("records"):
            data = project(row)
            if writer is None:
                writer = csv.DictWriter(f, data.keys(), lineterminator="\n")
                writer.writeheader()
            writer.writerow(data)
