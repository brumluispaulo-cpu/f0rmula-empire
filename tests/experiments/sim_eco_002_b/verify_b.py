"""Data checks for SIM-ECO-002-B.

1. Runs the unmodified SIM-ECO-001 verifier (../sim_eco_001/verify_results.py) on both arms.
2. Confirms the control arm reproduces, record by record, the 16 published SIM-ECO-001
   "receita_indexada" trajectories (seeds 530001-530016, 100 seasons).
3. Confirms the treatment arm charges exactly the assigned annual percentages per GP and keeps
   the same supplier/marketing levels as the control in season 1.
"""
from pathlib import Path
import os
import runpy
import sys

import numpy as np
import pandas as pd

import simulate_b as sb

HERE = Path(__file__).resolve().parent
COMMON = HERE.parent / "sim_eco_001"
RAW = HERE / "results" / "raw"
os.chdir(HERE)  # the common verifier reads plan.tsv from the working directory

sys.argv = [str(COMMON / "verify_results.py"), "--results", str(HERE / "results")]
runpy.run_path(str(COMMON / "verify_results.py"), run_name="__main__")

control = pd.read_csv(RAW / "controle_indexado.csv.gz", low_memory=False)
published = pd.read_csv(COMMON / "results" / "raw" / "receita_indexada.csv.gz", low_memory=False)
subset = control[control.seed <= 530016].reset_index(drop=True)
pd.testing.assert_frame_equal(subset, published)
print(f"OK controle_indexado reproduz receita_indexada publicada: {len(published):,} registros idênticos")

treated = pd.read_csv(RAW / "reducao_despesas.csv.gz", low_memory=False)
pct = sb.annual_percent(sb.B_PRICES)
for item, level, key in (("logistics", "logistics_company", "LOGISTICS"), ("fuel", "fuel_company", "FUEL"),
                         ("marketing", "marketing_level", "MARK")):
    expected = 24 * np.floor(treated.cap * pct[key][treated[level] - 1] / 100 / 24 + .5)
    assert np.array_equal(treated[item], expected), item
    ref = sb.annual_percent(sb.REFERENCE_PRICES)[key]
    expected = 24 * np.floor(control.cap * ref[control[level] - 1] / 100 / 24 + .5)
    assert np.array_equal(control[item], expected), item
print("OK cobrança anual = nível × teto, em 24 parcelas, nos dois braços")
first = lambda f: f[f.season == 1][["seed", "team", "tier", "size", "policy", "logistics_company",
                                    "fuel_company", "marketing_level"]].reset_index(drop=True)
pd.testing.assert_frame_equal(first(control), first(treated))
print("OK condições iniciais, perfis e níveis escolhidos idênticos na temporada 1")
