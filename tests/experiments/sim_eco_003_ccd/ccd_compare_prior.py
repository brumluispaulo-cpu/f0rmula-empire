"""SIM-ECO-003 · FEM-CCD — S3/S4 frente aos resultados publicados de D (#94), F (#93) e G (#95).

Lê apenas tabelas publicadas (sem simular). F e G usam as mesmas definições de horizonte e títulos;
D usa formato próprio (segmento geral/todas), comparado só nos indicadores equivalentes.
Limite: D, F e G rodaram o simulador original (sem as correções estruturais de S1).
"""
import subprocess
import sys
from io import StringIO
from pathlib import Path

import pandas as pd

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
SOURCES = {
    "F (#93)": ("origin/sim/eco-002-f", "tests/experiments/sim_eco_002_f/results/tables", ["estrategia_f"]),
    "G (#95)": ("origin/sim/eco-002-g", "tests/experiments/sim_eco_002_g/results/tables", ["G1", "G2", "G3"]),
}
H_METRICS = [("Bronze inicial pequenas", 5, "insolvent_acc_pct"), ("Bronze inicial pequenas", 100, "insolvent_acc_pct"),
             ("Bronze inicial pequenas", 100, "reached_gold_pct"), ("Bronze", 30, "gps_started"),
             ("Bronze", 100, "gps_started"), ("Todas", 100, "cash_real"), ("Todas", 100, "wealth_real"),
             ("Todas", 100, "gini_cash"), ("Todas", 100, "gini_wealth"), ("Jogador", 100, "career_end_acc_pct")]
T_METRICS = [("Gold", 51, 100, "hhi"), ("Gold", 51, 100, "distinct_champions"), ("Gold", 51, 100, "top_share_pct")]


def show(ref, path):
    return pd.read_csv(StringIO(subprocess.check_output(["git", "-C", str(REPO), "show", f"{ref}:{path}"], text=True)))


def main():
    own_h = pd.read_csv(HERE / "results/tables/horizontes.csv")
    own_t = pd.read_csv(HERE / "results/tables/titulos.csv")
    hs, ts = [own_h.query("arm in ['C0','S3','S4']")], [own_t.query("arm in ['C0','S3','S4']")]
    for label, (ref, folder, arms) in SOURCES.items():
        h, t = show(ref, f"{folder}/horizontes.csv"), show(ref, f"{folder}/titulos.csv")
        hs.append(h[h.arm.isin(arms)].assign(arm=lambda x: label + " " + x.arm))
        ts.append(t[t.arm.isin(arms)].assign(arm=lambda x: label + " " + x.arm))
    h, t = pd.concat(hs), pd.concat(ts)
    rows = []
    for g, y, m in H_METRICS:
        for arm, v in h.query("group == @g and season == @y and metric == @m").set_index("arm")["mean"].items():
            rows.append(dict(indicador=f"{m} · {g} · ano {y}", braço=arm, media=v))
    for g, a, b, m in T_METRICS:
        for arm, v in t.query("group == @g and start == @a and end == @b and metric == @m").set_index("arm")["mean"].items():
            rows.append(dict(indicador=f"{m} · {g} · {a}–{b}", braço=arm, media=v))
    d = show("origin/sim/eco-002-d", "tests/experiments/sim_eco_002_d/results/tables/horizontes.csv")
    d = d.query("segment == 'geral' and value == 'todas' and arm != 'controle_indexado'")
    for _, r in d[d.season.isin([5, 30, 100])].iterrows():
        for m in ("gps_started_mean", "insolvent_pct_mean", "real_cash_mean"):
            rows.append(dict(indicador=f"D:{m} · todas · ano {r.season}", braço=f"D (#94) {r.arm}", media=r[m]))
    out = pd.DataFrame(rows).pivot_table(index="indicador", columns="braço", values="media", aggfunc="first")
    out.round(3).to_csv(HERE / "results/tables/comparacao_d_f_g.csv")
    print(out.round(2).to_string())


if __name__ == "__main__":
    sys.exit(main())
