"""SIM-ECO-003 · FEM-CCD — verificação independente dos dados brutos (lê os CSV; não simula)."""
import argparse
import sys
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "sim_eco_001"))
import simulate as sim  # noqa: E402  (constantes)

GRID = np.array([16, 14, 12])
SEEDS = np.arange(530001, 530129)
CAPITAL_PCT = np.array([20, 25, 30])


def check(path, scenario):
    n = 128 * 42
    rows = 0
    checks = 0
    prev_cash = None
    ids_seen = {}
    capital = None
    for d in pd.read_csv(path, chunksize=n, low_memory=False):
        year = int(d.season.iloc[0])
        assert (d.season == year).all() and len(d) == n
        assert np.array_equal(np.unique(d.seed), SEEDS)
        assert (d.groupby(["seed", "tier"]).size().unstack().to_numpy() == GRID).all()
        income = d[list(sim.INCOME)].sum(axis=1)
        # conservação: caixa final = abertura + receitas + empréstimos − pagamentos
        assert np.array_equal(d.cash, d.open_cash + income + d.loan_in - d.paid)
        if prev_cash is not None:
            assert np.array_equal(d.open_cash, prev_cash)        # o caixa passa de ano sem resgate
        prev_cash = d.cash.to_numpy()
        assert (d.cash >= 0).all() and (d.cap_pct <= 100 + 1e-9).all()
        assert np.array_equal(d.expense_in, d[list(sim.IN_CAP)].sum(axis=1))
        checks += 6
        if "opening_capital" in d:
            if capital is None:
                capital = d.opening_capital.to_numpy()
                if scenario in ("S3", "S4"):
                    exp = (sim.CAP[d.tier - 1] * CAPITAL_PCT[d["size"]] + 50) // 100
                    assert np.array_equal(capital, exp)
                    assert np.array_equal(d.open_cash, capital)     # abertura = capital (antes de receitas)
                else:
                    assert (capital == 0).all()
            assert np.array_equal(d.opening_capital, capital)        # aplicado uma única vez
            checks += 1
        if "driver_id_0" in d:
            for s in (0, 1):
                assert d[f"driver_skill_{s}"].between(0, 100).all()
                assert (d[f"driver_skill_{s}"] <= d[f"driver_pot_{s}"] + 1e-6).all()
                assert (d[f"driver_age_{s}"] >= 18).all()
            ids = pd.concat([d[["seed", "driver_id_0"]].rename(columns={"driver_id_0": "id"}),
                             d[["seed", "driver_id_1"]].rename(columns={"driver_id_1": "id"})])
            assert not ids.duplicated().any()
            for col in ("eng_skill_mean", "crew_skill_mean"):
                assert d[col].between(0, 100).all()
            key = np.concatenate([d.seed.to_numpy() * 10**7 + d.driver_id_0.to_numpy(),
                                  d.seed.to_numpy() * 10**7 + d.driver_id_1.to_numpy()])
            ages = np.concatenate([d.driver_age_0.to_numpy(), d.driver_age_1.to_numpy()])
            for k, a in zip(key, ages):
                last = ids_seen.get(k)
                if last is not None:
                    assert a - last[1] == year - last[0], "envelhecimento inconsistente"
                ids_seen[k] = (year, a)
            checks += 7
        rows += len(d)
    assert rows == 537_600 and year == 100
    return rows, checks


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="+", type=Path)
    for path in ap.parse_args().files:
        scenario = path.name.split(".")[0].replace("controle_indexado", "C0")
        rows, checks = check(path, scenario)
        print(f"{scenario}: {rows:,} registros, {checks:,} verificações por bloco aprovadas")


if __name__ == "__main__":
    main()
