"""Verificações dos dados da SIM-ECO-002-D.

1. Integridade do controle reaproveitado das estratégias B, C e E-R1 (SHA-256 idêntico).
2. Verificador original da SIM-ECO-001 (../sim_eco_001/verify_results.py), SEM NENHUMA ADAPTAÇÃO,
   nos dois braços (a estratégia D não muda TV nem prêmios, únicas referências fixas do verificador).
3. O controle reproduz as 16 trajetórias publicadas de receita_indexada.
4. Braço D: logística, combustível e marketing pelas tabelas da categoria; investidores pela
   porcentagem mantida da categoria; TV e construtores inalterados; condições iniciais idênticas;
   integridade dos registros (537.600, chaves únicas, 42 equipes 16/14/12 por mundo e temporada).
"""
from pathlib import Path
import hashlib
import os
import runpy
import sys

import numpy as np
import pandas as pd

import simulate_d as sd

HERE = Path(__file__).resolve().parent
COMMON = HERE.parent / "sim_eco_001"
RAW = HERE / "results" / "raw"
CONTROL_SHA256 = "63cac89da098b629053c9b96a21f18b3985edee856efb171d919a519e95c1b0f"
VERIFIER_SHA256 = hashlib.sha256((COMMON / "verify_results.py").read_bytes()).hexdigest()
os.chdir(HERE)

digest = hashlib.sha256((RAW / "controle_indexado.csv.gz").read_bytes()).hexdigest()
assert digest == CONTROL_SHA256, digest
print(f"OK controle_indexado idêntico ao controle publicado das estratégias B, C e E-R1: sha256 {digest}")

for arm in sd.ARMS:
    sys.argv = [str(COMMON / "verify_results.py"), "--results", str(HERE / "results"), "--scenario", arm]
    print(f"Verificador original (sha256 {VERIFIER_SHA256[:12]}…), sem alteração, em {arm}:")
    runpy.run_path(str(COMMON / "verify_results.py"), run_name="__main__")

control = pd.read_csv(RAW / "controle_indexado.csv.gz", low_memory=False)
published = pd.read_csv(COMMON / "results" / "raw" / "receita_indexada.csv.gz", low_memory=False)
pd.testing.assert_frame_equal(control[control.seed <= 530016].reset_index(drop=True), published)
print(f"OK controle_indexado reproduz receita_indexada publicada: {len(published):,} registros idênticos")

core = sd.core
d = pd.read_csv(RAW / "progressao_categoria.csv.gz", low_memory=False)
for name, f in (("controle_indexado", control), ("progressao_categoria", d)):
    assert len(f) == 128 * 100 * 42, len(f)
    assert not f.duplicated(["seed", "season", "team"]).any()
    assert sorted(f.seed.unique()) == list(range(530001, 530129)) and f.season.max() == 100
    counts = f.groupby(["seed", "season", "tier"]).size().unstack()
    assert (counts[1] == 16).all() and (counts[2] == 14).all() and (counts[3] == 12).all()
print("OK integridade: 2 × 537.600 registros, chaves únicas, 16/14/12 equipes por categoria em todo mundo-temporada")

t = d.tier.to_numpy() - 1
for item, level, table, div in (("logistics", "logistics_company", core.LOGISTICS, 24000),
                                ("fuel", "fuel_company", core.FUEL, 24000),
                                ("marketing", "marketing_level", core.MARK, 2400)):
    assert np.array_equal(d[item], 24 * np.floor(d.cap * table[t, d[level].to_numpy() - 1] / div + .5)), item
print("OK logística, combustível e marketing pelas tabelas da categoria em todos os registros")
tv = d.tier.map({1: 200_000_000, 2: 600_000_000, 3: 1_600_000_000})
assert np.array_equal(d.tv, np.floor(tv * d.cpi + .5))
n = d.tier.map({1: 16, 2: 14, 3: 12})
champ, last = core.ECON["champion"], core.ECON["last"]
cons = last[t] + (((champ[t] - last[t]) * (n - d.position)) + (n - 1) // 2) // (n - 1)
# A reconstrução em ponto flutuante difere do simulador em 1 centavo em casos raros (128 registros
# idênticos também no controle, p. ex. Bronze 16º no ano 5): tolerância de 1 centavo.
diff = (d.constructor - np.floor(cons * d.cpi + .5)).abs()
assert diff.max() <= 1, diff.max()
print(f"   construtores: {int((diff > 0).sum())} registros com diferença de 1 centavo na reconstrução (máx. {int(diff.max())})")
print("OK TV e construtores com os valores originais, indexados a 3%")
cols = ["seed", "team", "tier", "size", "policy", "starting_tier", "open_cash", "investor_reducer_pct",
        "logistics_company", "fuel_company", "marketing_level", "cap"]
first = lambda f: f[f.season == 1].reset_index(drop=True)
d1, k1 = first(d), first(control)
pd.testing.assert_frame_equal(d1[cols], k1[cols])
keep = sd.INVESTOR_KEEP[d1.tier.to_numpy() - 1]
pos = k1.investor.to_numpy() > 0
assert np.array_equal(d1.investor.to_numpy() > 0, pos)
r = d1.investor.to_numpy()[pos] / k1.investor.to_numpy()[pos]
assert np.allclose(r, keep[pos] / 60, rtol=2e-3), (r.min(), r.max())
print("OK condições iniciais idênticas; investidores da temporada 1 = controle × (80, 70, 60)/60 por categoria")
