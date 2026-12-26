"""Participação por origem, apenas reposições elegíveis nas duas sementes."""

from pathlib import Path

import matplotlib
import pandas as pd

matplotlib.use("Agg")
from matplotlib import pyplot as plt
from matplotlib.patches import Patch

base = Path("fase12")
data = pd.read_csv(base / "origens_janelas.csv")
colors = {
    "fabrica": "#205482",
    "normal": "#86beda",
    "expresso": "#e8b656",
    "usada": "#087361",
    "emergencia": "#b04a44",
}
labels = ["Fabricada", "Nova normal", "Nova expressa", "Usada", "Emergencial"]
fig, axes = plt.subplots(1, 3, figsize=(12, 5.1), sharey=True)
fig.subplots_adjust(left=0.12, right=0.94, top=0.73, bottom=0.18, wspace=0.35)
fig.text(
    0.025,
    0.91,
    "Origem das reposições com o mercado de usadas",
    fontsize=18,
    weight="bold",
    color="#172943",
)
fig.text(
    0.025,
    0.846,
    "C2   /   A0 · V2   /   Sementes 530001 e 530002   /   Rótulos mostram a participação das usadas",
    fontsize=11,
    color="#405974",
)
for ax, c, name in zip(axes, "BSG", ["Bronze", "Silver", "Gold"]):
    x = data[(data.braco == "C2") & (data.category == c)].pivot(
        index="janela", columns="origem", values="pct_reposicoes"
    )
    left = 0
    for k, color in colors.items():
        ax.barh(range(3), x[k], left=left, height=0.53, color=color)
        left = left + x[k]
    for j, n in enumerate(x.usada):
        ax.text(
            103,
            j,
            f"{n:.1f}%".replace(".", ","),
            va="center",
            weight="bold",
            color=colors["usada"],
        )
    ax.set_xlim(0, 126)
    ax.set_yticks(range(3), ["Anos 1–5", "Anos 6–20", "Anos 21–100"])
    ax.set_xticks([0, 50, 100], ["0%", "50%", "100%"])
    ax.tick_params(length=0, labelcolor="#41566f")
    ax.set_title(name, loc="left", weight="bold", color="#172943")
    ax.spines[:].set_visible(False)
axes[0].invert_yaxis()
fig.legend(
    handles=[Patch(color=c, label=l) for c, l in zip(colors.values(), labels)],
    ncol=5,
    frameon=False,
    loc="lower center",
    bbox_to_anchor=(0.5, 0.017),
)
fig.savefig(base / "origens.png", dpi=160, metadata={"Software": "SIM-ECO-004"})
