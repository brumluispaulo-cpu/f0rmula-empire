"""Estimativas descritivas D26. Unidade do pareamento: mundo, nunca a equipe."""

import itertools
from pathlib import Path
import numpy as np
import pandas as pd
from verify import FILES, validate
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

YEARS = [1, 2, 3, 4, 5, 10, 20, 30, 50, 100]
WINDOWS = [(1, 25), (26, 50), (51, 75), (76, 100), (51, 100), (1, 100)]
METRICS = [
    "cash",
    "real",
    "debt",
    "arrears",
    "assets",
    "income",
    "expenses",
    "spent",
    "points",
    "gps",
    "staff",
    "drivers",
    "crisis",
    "failure",
    "ever_crisis",
    "ever_failed",
    "gold",
    "projects",
    "built",
    "breaks",
    "incidents",
]
OUT = Path("tables")


def write(name, df):
    df.to_csv(OUT / (name + ".csv"), index=False, float_format="%.9g")


def comparisons(x):
    # t(1), quantil bilateral 0,975. Com dois pares, EP = |d1 - d2| / 2.
    rows = []
    for dimension in ("cohort", "category"):
        means = x.groupby(["year", dimension, "arm", "seed"])[METRICS].mean()
        for (year, cat), frame in means.groupby(level=[0, 1]):
            for a, b in itertools.combinations(["A0", "A1", "A2", "A3"], 2):
                diff = frame.xs(b, level=2) - frame.xs(a, level=2)
                assert len(diff) == 2
                v = diff.mean()
                half = 12.7062047364 * diff.std(ddof=1) / np.sqrt(2)
                for key in METRICS:
                    rows.append(
                        [
                            year,
                            dimension,
                            cat,
                            b + "-" + a,
                            key,
                            v[key],
                            v[key] - half[key],
                            v[key] + half[key],
                        ]
                    )
    write(
        "ic95",
        pd.DataFrame(
            rows,
            columns=[
                "year",
                "group",
                "category",
                "contrast",
                "metric",
                "mean",
                "low",
                "high",
            ],
        ),
    )


def summaries(x):
    parts = []
    for dim in ["category", "cohort"]:
        g = x.groupby(["year", "arm", dim])[METRICS]
        frames = [
            g.mean(),
            g.median(),
            g.quantile(0.05),
            g.quantile(0.95),
            g.min(),
            g.max(),
        ]
        for name, f in zip(("media", "mediana", "p05", "p95", "min", "max"), frames):
            parts.append(
                f.rename_axis(["year", "arm", "class"])
                .reset_index()
                .assign(group=dim, stat=name)
            )
    write("distribuicoes", pd.concat(parts, ignore_index=True))
    write(
        "estado",
        x.groupby(["arm", "seed", "year", "cohort", "category", "status"])
        .size()
        .reset_index(name="n"),
    )


def championships(df):
    rows = []
    profiles = []
    winners = df[df["rank"] == 1]
    for (arm, seed, cat), group in winners.groupby(["arm", "seed", "category"]):
        for lo, hi in WINDOWS:
            titles = group[group.year.between(lo, hi)]
            assert len(titles) == hi - lo + 1
            shares = titles.id.value_counts(normalize=True)
            pr = titles.profile.value_counts(normalize=True)
            rows.append(
                [
                    arm,
                    seed,
                    cat,
                    lo,
                    hi,
                    (shares**2).sum(),
                    len(shares),
                    pr.idxmax(),
                    pr.max(),
                ]
            )
            for k, v in pr.items():
                profiles.append([arm, seed, cat, lo, hi, k, v])
    cols = ["arm", "seed", "category", "from", "to"]
    ch = pd.DataFrame(rows, columns=cols + ["HHI", "distinct", "top_profile", "share"])
    write("titulos", ch)
    write("perfis", pd.DataFrame(profiles, columns=cols + ["profile", "share"]))
    return ch


def health(df, ch):
    ages = []
    rows = []
    metrics = []
    for (arm, seed), x in df.groupby(["arm", "seed"]):
        y = x.groupby("year")
        small = x[(x.year == 5) & (x.cohort == "B") & (x.age0 <= 2)]
        assert len(small) == 6
        gold = ch[
            (ch.arm == arm)
            & (ch.seed == seed)
            & (ch.category == "G")
            & (ch["from"] == 51)
            & (ch["to"] == 100)
        ].iloc[0]
        corr = {}
        for (cat, year), g in x[x.year <= 5].groupby(["category", "year"]):
            r = g.age0.corr(g.points)
            ages.append([arm, seed, cat, year, r])
            corr[cat, year] = r
        observed = x.drop_duplicates("year")
        values = dict(
            early=x.early.mean(),
            small=small.ever_crisis.mean(),
            worst_crisis=y.crisis.mean().loc[5:].max(),
            years_over=int((y.crisis.mean().loc[5:] > 0.1).sum()),
            gps=x[x.category == "B"].gps.median(),
            promotion=x[(x.cohort == "B") & (x.year == 100)].gold.mean(),
            HHI=gold.HHI,
            distinct=gold.distinct,
            profile=gold.share,
            high=observed.high.sum() / observed.new_people.sum(),
        )
        for year in (5, 30, 100):
            for k in ("staff", "drivers"):
                values[k + str(year)] = y[k].mean().loc[year]
        for cat in "BSG":
            values["age_" + cat] = abs(corr[cat, 5]) <= abs(corr[cat, 1]) / 2
        checks = dict(
            early=values["early"] < 0.02,
            small=values["small"] <= 0.3,
            annual=values["worst_crisis"] <= 0.1,
            gps=values["gps"] >= 22,
            promotion=0.25 <= values["promotion"] <= 0.70,
            hhi=gold.HHI <= 0.25,
            champions=gold.distinct >= 6,
            profile=gold.share <= 0.4,
        )
        for year in (5, 30, 100):
            checks["market" + str(year)] = (
                values["staff" + str(year)] >= 1
                and values["drivers" + str(year)] >= 0.3
            )
        for cat in "BSG":
            checks["age_" + cat] = values["age_" + cat]
        rows.append(dict(arm=arm, seed=seed, **values))
        metrics.append(dict(arm=arm, seed=seed, **checks))
    write(
        "idade",
        pd.DataFrame(ages, columns=["arm", "seed", "category", "year", "pearson"]),
    )
    write("metas", pd.DataFrame(metrics))
    report = pd.DataFrame(rows)
    write("saude", report)
    print(report.round(4).to_string(index=False))


def plots(df):
    fig, axes = plt.subplots(2, 2, figsize=(12, 7), layout="constrained")
    for color, (arm, x) in zip(
        ["#006560", "#ad4723", "#334d9c", "#926a09"], df.groupby("arm")
    ):
        for ax, series in zip(
            axes.flat,
            [
                100 * x.groupby("year").crisis.mean(),
                100 * x.groupby("year").failure.mean(),
                x[x.category == "B"].groupby("year").gps.median(),
                x[x.cohort == "B"].groupby("year").gold.mean() * 100,
            ],
        ):
            # O indicador de acesso já é acumulado. Os demais têm muito
            # ruído anual, preservado integralmente em anual.csv.
            if ax is not axes[1, 1]:
                series = series.rolling(5, min_periods=1).mean()
            ax.plot(
                series.index,
                series.values,
                label=arm,
                color=color,
                lw=2.2 if arm == "A0" else 1.5,
                ls="--" if arm == "A3" else "-",
            )
    for ax, title in zip(
        axes.flat,
        [
            "Crise de 90 dias ou mais (%)",
            "Insolvência aos 120 dias (%)",
            "GPs disputados na Bronze (mediana)",
            "Da Bronze inicial à Gold, acumulado (%)",
        ],
    ):
        ax.set_title(title, loc="left", size=12)
        ax.set_xlim(1, 100)
        ax.set_ylim(bottom=0)
        ax.grid(axis="y", alpha=0.22)
        ax.spines[["right", "top"]].set_visible(False)
        ax.set_xlabel("Temporada")
    axes[0, 0].set_ylim(top=max(30, axes[0, 0].get_ylim()[1]))
    axes[1, 0].set_ylim(0, 24)
    axes[1, 0].set_yticks([0, 6, 12, 18, 22])
    axes[1, 1].set_ylim(0, 100)
    axes[1, 1].axhspan(25, 70, color="#006560", alpha=0.055)
    axes[0, 0].legend(ncol=4, fontsize=9, loc="upper right", frameon=False)
    axes[0, 0].hlines(10, 5, 100, color="gray", linestyle=":")
    axes[1, 0].axhline(22, color="gray", ls=":")
    fig.suptitle(
        "SIM-ECO-004   /   Dois mundos por braço   •   Média móvel de 5 anos, exceto acesso acumulado",
        fontsize=14,
    )
    fig.savefig(OUT / "trajetorias.png", dpi=145, metadata={"Software": "SIM-ECO-004"})
    plt.close(fig)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    frames = [pd.read_csv(Path("piloto") / f) for f in FILES]
    for data in frames:
        validate(data)
    df = pd.concat(frames, ignore_index=True)
    x = df[df.year.isin(YEARS)]
    summaries(x)
    comparisons(x)
    ch = championships(df)
    health(df, ch)
    plots(df)
    write(
        "anual",
        df.groupby(["arm", "seed", "year", "category"])[METRICS].mean().reset_index(),
    )
