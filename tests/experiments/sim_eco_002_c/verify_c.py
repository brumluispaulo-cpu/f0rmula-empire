"""Verificações dos dados da SIM-ECO-002-C.

1. Integridade do controle reaproveitado da estratégia B: o arquivo controle_indexado.csv.gz
   gerado aqui tem o mesmo SHA-256 publicado em sim/eco-002-b (results/SHA256SUMS, commit e4fd501).
2. Executa o verificador inalterado da SIM-ECO-001 (../sim_eco_001/verify_results.py) nos dois braços.
3. O controle reproduz, registro a registro, as 16 trajetórias publicadas de "receita_indexada".
4. O braço tratado cobra exatamente os percentuais atribuídos por GP, mantém os níveis e as
   condições iniciais do controle e recebe, na temporada 1, 7/6 do aporte de investidor do controle.
"""
from pathlib import Path
import hashlib
import os
import runpy
import sys

import numpy as np
import pandas as pd

import simulate_c as sc

HERE = Path(__file__).resolve().parent
COMMON = HERE.parent / "sim_eco_001"
RAW = HERE / "results" / "raw"
# results/SHA256SUMS da branch sim/eco-002-b, commit e4fd501 (PR #89).
B_CONTROL_SHA256 = "63cac89da098b629053c9b96a21f18b3985edee856efb171d919a519e95c1b0f"
os.chdir(HERE)  # o verificador comum lê plan.tsv do diretório corrente

digest = hashlib.sha256((RAW / "controle_indexado.csv.gz").read_bytes()).hexdigest()
assert digest == B_CONTROL_SHA256, digest
print(f"OK controle_indexado idêntico ao controle publicado da 002-B: sha256 {digest}")

sys.argv = [str(COMMON / "verify_results.py"), "--results", str(HERE / "results")]
runpy.run_path(str(COMMON / "verify_results.py"), run_name="__main__")

control = pd.read_csv(RAW / "controle_indexado.csv.gz", low_memory=False)
published = pd.read_csv(COMMON / "results" / "raw" / "receita_indexada.csv.gz", low_memory=False)
subset = control[control.seed <= 530016].reset_index(drop=True)
pd.testing.assert_frame_equal(subset, published)
print(f"OK controle_indexado reproduz receita_indexada publicada: {len(published):,} registros idênticos")

treated = pd.read_csv(RAW / "equilibrio_misto.csv.gz", low_memory=False)
for frame, tables in ((treated, sc.C_TABLES), (control, sc.REFERENCE)):
    pct = sc.annual_percent(tables)
    for item, level, key in (("logistics", "logistics_company", "LOGISTICS"), ("fuel", "fuel_company", "FUEL"),
                             ("marketing", "marketing_level", "MARK")):
        expected = 24 * np.floor(frame.cap * pct[key][frame[level] - 1] / 100 / 24 + .5)
        assert np.array_equal(frame[item], expected), item
print("OK cobrança anual = nível × teto, em 24 parcelas, nos dois braços")

cols = ["seed", "team", "tier", "size", "policy", "starting_tier", "open_cash", "logistics_company",
        "fuel_company", "marketing_level", "investor_reducer_pct"]
first = lambda f: f[f.season == 1][cols].reset_index(drop=True)
pd.testing.assert_frame_equal(first(control), first(treated))
print("OK condições iniciais, perfis, níveis escolhidos e redutor idênticos na temporada 1")

c1, k1 = treated[treated.season == 1], control[control.season == 1]
ratio = c1.investor.to_numpy() / k1.investor.to_numpy()
assert np.allclose(ratio, 7 / 6, rtol=1e-6), (ratio.min(), ratio.max())
print(f"OK aporte de investidor na temporada 1 = 7/6 do controle (70% / 60% da base) em {len(c1):,} equipes")
