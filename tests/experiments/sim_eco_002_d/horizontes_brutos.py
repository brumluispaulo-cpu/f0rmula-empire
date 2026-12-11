"""Extrai os anos-horizonte (1, 5, 10, 20, 30, 50, 100) dos brutos completos para results/horizontes_brutos/.

Os brutos completos (≈125 MiB por braço) não são versionados; estes recortes são. A compressão é
determinística (gzip sem data nem nome de arquivo). Com --compare-b DIR, o recorte do controle é
comparado, registro a registro, com o recorte publicado pela 002-B no mesmo formato.
"""
from pathlib import Path
import argparse
import gzip

import pandas as pd

HERE = Path(__file__).resolve().parent
HORIZONS = [1, 5, 10, 20, 30, 50, 100]
ARMS = ["controle_indexado", "progressao_categoria"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--compare-b", type=Path)
    args = parser.parse_args()
    out = HERE / "results" / "horizontes_brutos"
    out.mkdir(parents=True, exist_ok=True)
    for arm in ARMS:
        data = pd.read_csv(HERE / "results" / "raw" / f"{arm}.csv.gz", low_memory=False)
        cut = data[data.season.isin(HORIZONS)].reset_index(drop=True)
        with (out / f"{arm}.csv.gz").open("wb") as f, gzip.GzipFile(filename="", fileobj=f, mode="wb", mtime=0,
                                                                     compresslevel=9) as z:
            cut.to_csv(z, index=False)
        print(f"{arm}: {len(cut):,} registros nos anos {HORIZONS}")
        if arm == "controle_indexado" and args.compare_b:
            published = pd.read_csv(args.compare_b / "controle_indexado.csv.gz", low_memory=False)
            pd.testing.assert_frame_equal(cut, published, check_dtype=False)
            print(f"OK recorte do controle idêntico ao publicado pela 002-B: {len(published):,} registros")


if __name__ == "__main__":
    main()
