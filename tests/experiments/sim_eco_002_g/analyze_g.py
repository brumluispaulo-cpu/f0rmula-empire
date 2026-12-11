"""Aggregate comparable world-level outcomes and bootstrap paired mean effects."""
import argparse
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

from run_g import sim

ARMS = ("controle_indexado", "G1", "G2", "G3")
CONTRASTS = ("G1 − Controle", "G2 − Controle", "G3 − Controle", "G3 − G1", "G3 − G2", "Interação")
YEARS = (1, 5, 10, 20, 30, 50, 100)
WINDOWS = ((1, 25), (26, 50), (51, 75), (76, 100), (51, 100), (1, 100))
TIERS = {1: "Bronze", 2: "Silver", 3: "Gold"}
MILLION = 100_000_000
N = 128 * 42


def gini(values):
    x = np.sort(np.clip(values.to_numpy(dtype=float), 0, None))
    n = len(x)
    return np.dot(2 * np.arange(1, n + 1) - n - 1, x) / (n * x.sum()) if x.sum() else 0.0


def metrics(data, flows):
    out = {}
    for name in ("cash", "wealth", "profit", "debt", "income", "expense_in", "expense_out", *flows):
        out[name + "_nominal"] = data[name] / MILLION
        out[name + "_real"] = data[name] / data.cpi / MILLION
    engineering = data[["development", "testing", "fabrication", "materials"]].sum(axis=1)
    out["engineering_real"] = engineering / data.cpi / MILLION
    out["engineering_nominal"] = engineering / MILLION
    out["engineering_wages_nominal"] = (data.engineering_wages + data.fabrication_wages) / MILLION
    out["engineering_wages_real"] = (data.engineering_wages + data.fabrication_wages) / data.cpi / MILLION
    out["engineering_cap_pct"] = 100 * engineering / data.cap
    out["engineering_acc_real"] = data.engineering_acc_real
    out["investor_share_pct"] = 100 * data.investor / data.income.replace(0, np.nan)
    out["arrears_pct"] = 100 * data.arrears.gt(0)
    out["cap_pct"] = data.cap_pct
    out["gps_started"] = 24 - data.blocked_gps
    out["full_schedule_pct"] = 100 * data.blocked_gps.eq(0)
    out["insolvent_pct"] = 100 * data.insolvencies.gt(0)
    out["insolvent_acc_pct"] = 100 * data.insolvent_ever
    out["insolvencies_acc"] = data.insolvencies_acc
    out["expired_pct"] = 100 * data.expired.gt(0)
    out["expired_acc_pct"] = 100 * data.expired_ever
    out["never_expired_pct"] = 100 * ~data.expired_ever
    out["career_end_acc_pct"] = 100 * data.game_over_proxy.where(data.player_proxy).astype(float)
    out["promoted_pct"] = 100 * data.promoted
    out["reached_silver_pct"] = 100 * data.reached_silver
    out["reached_gold_pct"] = 100 * data.reached_gold
    out["demoted_pct"] = 100 * data.demoted
    opening = data.get("opening_endowment", pd.Series(0, index=data.index))
    for name, value in {
        "opening_endowment": opening,
        "open_cash": data.open_cash,
        "arrears": data.arrears,
        "paid_expenses": data.paid_expenses,
        "operating_construction": data.construction,
        "endowment_spent_min": (opening - data.cash).clip(lower=0),
        "endowment_spent_max": np.minimum(opening, data.paid),
    }.items():
        out[name + "_nominal"] = value / MILLION
        out[name + "_real"] = value / data.cpi / MILLION
    out["investor_approval_pct"] = data.investor_reducer_pct.where(data.investor_reducer_pct > 0)
    first = data.season.eq(1)
    scheduled = data.investor / (data.investor_reducer_pct.where(first) / 100)
    out["first_year_reducer_discount_real"] = (scheduled - data.investor) / data.cpi / MILLION
    return pd.DataFrame(out, index=data.index)


def summarize(data, values):
    aggregated = values.groupby(data.seed).mean()
    ginis = values[["cash_real", "wealth_real"]].groupby(data.seed).agg(gini)
    return aggregated.join(ginis.rename(columns={"cash_real": "gini_cash", "wealth_real": "gini_wealth"}))


def collect(path, arm, flows):
    previous_title = np.zeros(N, dtype=int)
    titles = []
    horizons = []
    insolvencies = np.zeros(N, dtype=int)
    expiries = np.zeros(N, dtype=int)
    engineering = np.zeros(N)
    for data in pd.read_csv(path, chunksize=N, low_memory=False):
        year = int(data.season.iloc[0])
        winners = data.loc[data.championships.to_numpy() > previous_title,
                           ["seed", "tier", "team", "policy", "season"]]
        assert len(winners) == 128 * 3 and not winners.duplicated(["seed", "tier"]).any()
        titles.append(winners)
        previous_title = data.championships.to_numpy()
        insolvencies += data.insolvencies.to_numpy()
        expiries += data.expired.to_numpy()
        engineering += data[["development", "testing", "fabrication", "materials"]].sum(axis=1) / data.cpi / MILLION
        if year not in (*YEARS, 2, 3, 4):
            continue
        data = data.assign(insolvent_ever=insolvencies > 0, expired_ever=expiries > 0,
                           insolvencies_acc=insolvencies, engineering_acc_real=engineering)
        small = data["size"].eq(0)
        bronze_start = data.starting_tier.eq(1)
        groups = {"Todas": np.ones(N, dtype=bool), "Pequenas": small,
                  "Bronze inicial": bronze_start, "Bronze inicial pequenas": bronze_start & small}
        for tier, name in TIERS.items():
            groups[name] = data.tier.eq(tier)
            groups[name + " pequenas"] = data.tier.eq(tier) & data["size"].eq(0)
        values = metrics(data, flows)
        for group, mask in groups.items():
            current = summarize(data[mask], values[mask])
            horizons.append(current.assign(arm=arm, season=year, group=group).reset_index())
    return pd.concat(horizons), title_metrics(pd.concat(titles), arm)


def title_metrics(titles, arm):
    rows = []
    for start, end in WINDOWS:
        selection = titles[titles.season.between(start, end)]
        for (seed, tier), world in selection.groupby(["seed", "tier"]):
            counts = world.groupby("team").size()
            shares = counts / counts.sum()
            dominant = counts[counts.eq(counts.max())].index
            policies = world.drop_duplicates("team").set_index("team").loc[dominant, "policy"]
            rows.append(dict(arm=arm, start=start, end=end, seed=seed, group=TIERS[tier],
                             hhi=(shares ** 2).sum(), top_share_pct=100 * shares.max(),
                             distinct_champions=len(counts), inefficient_dominant_pct=100 * policies.eq(3).mean(),
                             inefficient_title_pct=100 * world.policy.eq(3).mean()))
    return pd.DataFrame(rows)


def stats(values):
    sample = values.dropna().to_numpy()
    if not len(sample):
        return pd.Series(dict(n=0, mean=np.nan, median=np.nan, p05=np.nan, p95=np.nan,
                              min=np.nan, max=np.nan))
    low, median, high = np.quantile(sample, [.05, .5, .95])
    return pd.Series(dict(n=len(sample), mean=sample.mean(), median=median, p05=low, p95=high,
                          min=sample.min(), max=sample.max()))


def tables(worlds, keys, out, name):
    long = worlds.melt(id_vars=["arm", "seed", *keys], var_name="metric", value_name="value")
    compression = {"method": "gzip", "compresslevel": 3, "mtime": 0}
    long.to_csv(out / f"{name}_por_semente.csv.gz", index=False, compression=compression)
    summary = long.groupby(["arm", *keys, "metric"], sort=False).value.apply(stats).unstack()
    summary.reset_index().to_csv(out / f"{name}.csv", index=False)
    paired = long.pivot(index=[*keys, "metric", "seed"], columns="arm", values="value")
    c, g1, g2, g3 = (paired[arm] for arm in ARMS)
    for label, values in zip(CONTRASTS, (g1-c, g2-c, g3-c, g3-g1, g3-g2, g3-g2-g1+c), strict=True):
        paired[label] = values
    paired.reset_index().to_csv(out / f"{name}_deltas_por_semente.csv.gz", index=False, compression=compression)
    rows = []
    for idx, group in paired.groupby(level=list(range(len(keys) + 1)), sort=False):
        for contrast in CONTRASTS:
            d = group[contrast].dropna()
            row = stats(d).to_dict()
            if len(d):
                rng = np.random.default_rng(530900)
                samples = rng.choice(d.to_numpy(), size=(2000, len(d)), replace=True).mean(axis=1)
                row["ic95_inf"], row["ic95_sup"] = np.quantile(samples, [.025, .975])
            rows.append(dict(zip([*keys, "metric"], idx), contrast=contrast, **row))
    pd.DataFrame(rows).to_csv(out / f"{name}_pareado.csv", index=False)
    return summary.reset_index()


def plot(horizons, titles, directory):
    directory.mkdir(exist_ok=True)
    fig, axes = plt.subplots(2, 3, figsize=(13, 7), layout="constrained")
    for axis, (tier, metric, label) in zip(axes.flat, [
        ("Bronze", "gps_started", "Bronze · GPs iniciados"), ("Bronze", "expired_pct", "Bronze · atraso ≥90 dias (%)"),
        ("Silver", "cash_real", "Silver · caixa real (US$ mi)"), ("Silver", "engineering_real", "Silver · engenharia real (US$ mi)"),
        ("Todas", "investor_share_pct", "Aporte / receita (%)"), ("Pequenas", "never_expired_pct", "Pequenas · sem atraso ≥90 dias (%)")
    ]):
        for arm, series in horizons.query("group == @tier and metric == @metric").groupby("arm"):
            axis.plot(series.season, series["mean"], marker="o", label=arm.replace("_", " "))
        axis.set_title(label)
        axis.set_xlabel("Temporada")
        axis.grid(alpha=.2)
    axes.flat[0].legend()
    fig.savefig(directory / "economia.png", dpi=150)
    plt.close(fig)
    fig, axes = plt.subplots(1, 3, figsize=(13, 4), layout="constrained", sharey=True)
    for axis, tier in zip(axes, TIERS.values()):
        for arm, series in titles.query("group == @tier and metric == 'hhi'").groupby("arm"):
            series = series.set_index(["start", "end"]).reindex(WINDOWS)
            axis.plot(range(len(WINDOWS)), series["mean"], marker="o", label=arm.replace("_", " "))
        axis.set_title(tier)
        axis.set_xticks(range(len(WINDOWS)), [f"{a}–{b}" for a, b in WINDOWS], rotation=40)
        axis.grid(alpha=.2)
    axes[0].set_ylabel("HHI médio dos títulos")
    axes[0].legend()
    fig.savefig(directory / "titulos.png", dpi=150)
    plt.close(fig)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("results", type=Path)
    path = parser.parse_args().results
    flows = (*sim.INCOME, *sim.IN_CAP, *sim.OUT_CAP)
    results = [collect(path / "raw" / (arm + ".csv.gz"), arm, flows) for arm in ARMS]
    out = path / "tables"
    out.mkdir(exist_ok=True)
    h, t = [pd.concat(items) for items in zip(*results)]
    horizon = tables(h, ["season", "group"], out, "horizontes")
    titles = tables(t, ["start", "end", "group"], out, "titulos")
    plot(horizon, titles, path / "charts")
    print(f"{len(h):,} linhas de indicadores por mundo, horizonte e grupo.")
    print(f"{len(t):,} linhas de títulos por mundo, janela e categoria.")


if __name__ == "__main__":
    main()
