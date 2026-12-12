"""Gráfico do diagnóstico A0 a partir das tabelas auditadas."""

import matplotlib

matplotlib.use("Agg")
from pathlib import Path

import pandas as pd
from matplotlib import pyplot as plt

root = Path("fase11")
df = pd.read_csv(root / "comparacao.csv").query('category=="B"')
colors = ["#677588", "#915b25", "#5151a3", "#006859"]
order = ["0432e1e", "978d237", "V1", "V2"]
labels = ["D40", "D41 + D42", "V1  ·  100%", "V2  ·  50%"]
fig, axes = plt.subplots(2, 2, figsize=(11, 6))
fig.subplots_adjust(
    left=0.14, right=0.96, bottom=0.14, top=0.80, hspace=0.56, wspace=0.53
)
fig.text(
    0.035,
    0.93,
    "Bronze mantém a participação, mas ainda há anos em crise",
    fontsize=17,
    weight="bold",
    color="#172844",
)
fig.text(
    0.035,
    0.875,
    "A0   /   530001 e 530002   /   Percentuais indicam a fração do custo de pneus reservada",
    fontsize=11,
    color="#42566a",
)
for ax, (key, title) in zip(
    axes.flat,
    [
        ("ge22", "Temporadas da Bronze com ≥22 GPs"),
        ("acima10", "Anos acima de 10% em crise · todas as divisões"),
        ("caixa_pneu", "Faltas por caixa para pneus · Bronze"),
        ("caixa_logistica", "Faltas por caixa para viagem · Bronze"),
    ],
):
    v = df.groupby("base")[key].sum().reindex(order)
    ax.barh(range(4), v, color=colors, height=0.62)
    ax.set_yticks(range(4), labels)
    ax.invert_yaxis()
    ax.set_xlim(0, max(v) * 1.24)
    ax.set_xticks([])
    ax.tick_params(length=0, labelcolor="#24354d")
    ax.spines[:].set_visible(False)
    for i, x in enumerate(v):
        ax.text(
            x + max(v) * 0.025,
            i,
            f"{x:,.0f}".replace(",", "."),
            va="center",
            color=colors[i],
            weight="bold",
        )
    ax.set_title(title, loc="left", fontsize=10, color="#172844", weight="bold")
fig.text(
    0.035,
    0.045,
    "Soma das duas sementes. Base de 3.200 temporadas de equipe e 192 anos-mundo (anos 5–100). Faltas por carro e GP.",
    fontsize=9,
    color="#42566a",
)
fig.savefig(root / "comparacao.png", dpi=150, metadata={"Software": "SIM-ECO-004"})
