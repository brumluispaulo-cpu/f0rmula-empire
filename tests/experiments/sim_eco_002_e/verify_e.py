"""Verificações dos dados da SIM-ECO-002-E.

1. Integridade do controle reaproveitado das estratégias B e C: SHA-256 idêntico ao publicado em
   sim/eco-002-b (e4fd501) e sim/eco-002-c (68a7f10).
2. Verificador original da SIM-ECO-001 (../sim_eco_001/verify_results.py):
   - controle: executado sem nenhuma alteração;
   - braço E: o verificador fixa a TV de referência (200/600/1.600 mi). Como a TV do braço E é +50%
     por desenho, essa única linha é trocada em memória por 300/900/2.400 mi (ocorrência única
     conferida). O arquivo do verificador não é editado. Todas as demais verificações são as originais.
3. O controle reproduz as 16 trajetórias publicadas de receita_indexada.
4. Braço E: divisão do patrocínio, TV, construtores, prêmios de corrida, marketing, logística,
   combustível, investidores e condições iniciais.
"""
from pathlib import Path
import hashlib
import os
import runpy
import sys

import numpy as np
import pandas as pd

import simulate_e as se

HERE = Path(__file__).resolve().parent
COMMON = HERE.parent / "sim_eco_001"
RAW = HERE / "results" / "raw"
CONTROL_SHA256 = "63cac89da098b629053c9b96a21f18b3985edee856efb171d919a519e95c1b0f"
VERIFIER_SHA256 = hashlib.sha256((COMMON / "verify_results.py").read_bytes()).hexdigest()
TV_LINE = "tv_ref=data.tier.map({1:200_000_000,2:600_000_000,3:1_600_000_000})"
TV_LINE_E = "tv_ref=data.tier.map({1:300_000_000,2:900_000_000,3:2_400_000_000})"
os.chdir(HERE)

digest = hashlib.sha256((RAW / "controle_indexado.csv.gz").read_bytes()).hexdigest()
assert digest == CONTROL_SHA256, digest
print(f"OK controle_indexado idêntico ao controle publicado das estratégias B e C: sha256 {digest}")

argv = ["--results", str(HERE / "results"), "--scenario"]
sys.argv = [str(COMMON / "verify_results.py")] + argv + ["controle_indexado"]
print(f"Verificador original (sha256 {VERIFIER_SHA256[:12]}…), sem alteração, no controle:")
runpy.run_path(str(COMMON / "verify_results.py"), run_name="__main__")

source = (COMMON / "verify_results.py").read_text()
assert source.count(TV_LINE) == 1
sys.argv = [str(COMMON / "verify_results.py")] + argv + ["patrocinio_publico"]
print("Verificador original no braço E, com a TV de referência trocada por +50% (única linha alterada):")
exec(compile(source.replace(TV_LINE, TV_LINE_E), str(COMMON / "verify_results.py") + "<tv+50%>", "exec"),
     {"__name__": "__main__", "__file__": str(COMMON / "verify_results.py")})

control = pd.read_csv(RAW / "controle_indexado.csv.gz", low_memory=False)
published = pd.read_csv(COMMON / "results" / "raw" / "receita_indexada.csv.gz", low_memory=False)
pd.testing.assert_frame_equal(control[control.seed <= 530016].reset_index(drop=True), published)
print(f"OK controle_indexado reproduz receita_indexada publicada: {len(published):,} registros idênticos")

e = pd.read_csv(RAW / "patrocinio_publico.csv.gz", low_memory=False)
core = se.core
tv = e.tier.map({1: 300_000_000, 2: 900_000_000, 3: 2_400_000_000})
assert np.array_equal(e.tv, np.floor(tv * e.cpi + .5))
n = e.tier.map({1: 16, 2: 14, 3: 12})
t = e.tier - 1
champ, last = core.ECON["champion"], core.ECON["last"]
cons = last[t] + (((champ[t] - last[t]) * (n - e.position)) + (n - 1) // 2) // (n - 1)
assert np.array_equal(e.constructor, np.floor(cons * e.cpi + .5))
print("OK TV = 1,5 × referência e construtores = 1,25 × referência, indexados, em todos os registros")
pct = np.array([5, 10, 15, 20, 25])[e.marketing_level - 1]
assert np.array_equal(e.marketing, 24 * np.floor(e.cap * pct / 100 / 24 + .5))
for item, level, table in (("logistics", "logistics_company", se.common.LOGISTICS),
                           ("fuel", "fuel_company", se.common.FUEL)):
    assert np.array_equal(e[item], 24 * np.floor(e.cap * table[e[level] - 1] / 24000 + .5)), item
print("OK marketing 5-25% do teto; logística e combustível com os preços originais")
cols = ["seed", "team", "tier", "size", "policy", "starting_tier", "open_cash", "investor",
        "investor_reducer_pct", "logistics_company", "fuel_company", "marketing_level"]
first = lambda f: f[f.season == 1][cols].reset_index(drop=True)
pd.testing.assert_frame_equal(first(control), first(e))
print("OK condições iniciais, perfis, níveis e investidores (60%, mesmo redutor) idênticos na temporada 1")
# Patrocínio: assinatura = 40% do contrato; desempenho e encerramento limitados a 45% e 15% × 1,25.
# A soma das parcelas de assinatura do controle é 25% do mesmo contrato: razão 40/25 na temporada 1.
s1, k1 = e[e.season == 1], control[control.season == 1]
ratio = s1.sponsor_sign.sum() / k1.sponsor_sign.sum()
assert abs(ratio - 1.6) < 1e-6, ratio
# Por equipe-temporada: GPs ≤ 45/40 da assinatura e encerramento ≤ 15 × 1,25 / 40 (mesma forma do teste original
# test_deliberately_asymmetric_sponsor_schedule, que usa 60/25 = 2,4 e 15 × 1,25 / 25 = 0,75).
assert (e.sponsor_gp <= 45 / 40 * e.sponsor_sign + 8).all()
assert (e.sponsor_end <= 15 * 1.25 / 40 * e.sponsor_sign + 7).all()
print(f"OK assinatura do patrocínio na temporada 1 = {ratio:.6f} × controle (40% / 25% do mesmo contrato)")
