"""SIM-ECO-003 · FEM-CCD — indicadores por mundo, horizontes, janelas e comparações pareadas.

Definições de F/G (#93/#95) sempre que compatíveis: média por mundo de cada grupo, Gini por mundo,
títulos por mundo/categoria/janela; IC95% bootstrap da média das diferenças pareadas por semente.
"""
import argparse
import gzip
from pathlib import Path
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "sim_eco_001"))
import simulate as sim  # noqa: E402  (somente constantes; não executa)

ARMS = ("C0", "S1", "S2", "S3", "S4")
COMPARISONS = (("S1", "C0"), ("S2", "S1"), ("S3", "S2"), ("S4", "S3"), ("S4", "C0"))
YEARS = (1, 2, 3, 4, 5, 10, 20, 30, 50, 100)
WINDOWS = ((1, 25), (26, 50), (51, 75), (76, 100), (51, 100), (1, 100))
TIERS = {1: "Bronze", 2: "Silver", 3: "Gold"}
POLICY = {0: "Conservadora", 1: "Equilibrada", 2: "Agressiva", 3: "Ineficiente"}
MILLION = 100_000_000
N = 128 * 42
ENGINEERING = ["development", "testing", "fabrication", "materials", "repair", "external_parts", "emergency"]


def gini(values):
    x = np.sort(np.clip(np.asarray(values, dtype=float), 0, None))
    n = len(x)
    return np.dot(2 * np.arange(1, n + 1) - n - 1, x) / (n * x.sum()) if x.sum() else 0.0


def metrics(d):
    out = {}
    for name in ("cash", "wealth", "profit", "debt", "income", "expense_in", "expense_out", "investor",
                 "investor_bonus", "investor_fine", "driver_wages", "engineering_wages", "tv",
                 "sponsor_sign", "sponsor_gp", "sponsor_end", "marketing", "logistics", "fuel", "interest"):
        out[name + "_nominal"] = d[name] / MILLION
        out[name + "_real"] = d[name] / d.cpi / MILLION
    eng = d[ENGINEERING].sum(axis=1)
    out["engineering_real"] = eng / d.cpi / MILLION
    out["engineering_acc_real"] = d.engineering_acc_real
    out["tech"] = d.tech
    out["tech_per_engineering_musd"] = d.tech / d.engineering_acc_real.replace(0, np.nan)
    out["arrears_pct"] = 100 * d.arrears.gt(0)
    out["cap_pct"] = d.cap_pct
    out["gps_started"] = 24 - d.blocked_gps
    out["full_schedule_pct"] = 100 * d.blocked_gps.eq(0)
    out["operating_pct"] = 100 * d.blocked_gps.lt(24)
    out["insolvent_pct"] = 100 * d.insolvencies.gt(0)
    out["insolvent_acc_pct"] = 100 * d.insolvent_ever
    out["expired_acc_pct"] = 100 * d.expired_ever
    out["debt_pct_wealth_pos"] = 100 * d.debt.gt(0)
    out["career_end_acc_pct"] = 100 * d.game_over_proxy.where(d.player_proxy).astype(float)
    out["promoted_pct"] = 100 * d.promoted
    out["demoted_pct"] = 100 * d.demoted
    out["reached_silver_pct"] = 100 * d.reached_silver
    out["reached_gold_pct"] = 100 * d.reached_gold
    out["in_gold_pct"] = 100 * d.next_tier.eq(3)
    out["opening_capital_real"] = d.get("opening_capital", 0) / d.cpi / MILLION
    out["investor_reducer_pct"] = d.investor_reducer_pct.where(d.investor.gt(0))
    for col in ("driver_skill_0", "driver_age_0", "eng_skill_mean", "eng_age_mean", "crew_skill_mean",
                "crew_age_mean", "driver_pct_mean", "eng_pct_mean", "hires_driver", "hires_eng", "hires_crew",
                "retired_driver", "retired_staff", "poached", "released"):
        if col in d:
            out[col] = d[col]
    if "driver_skill_1" in d:
        out["driver_skill_mean"] = (d.driver_skill_0 + d.driver_skill_1) / 2
        out["driver_age_mean"] = (d.driver_age_0 + d.driver_age_1) / 2
        out["driver_salary_base_kusd"] = d.driver_salary_base / 100_000
    return pd.DataFrame(out, index=d.index)


def collect(path, arm):
    previous = np.zeros(N, dtype=int)
    titles, horizons, policies = [], [], []
    insolv = np.zeros(N, dtype=int)
    expired = np.zeros(N, dtype=int)
    eng = np.zeros(N)
    for d in pd.read_csv(path, chunksize=N, low_memory=False):
        year = int(d.season.iloc[0])
        win = d.loc[d.championships.to_numpy() > previous, ["seed", "tier", "team", "policy", "season", "points"]]
        assert len(win) == N // 14 and not win.duplicated(["seed", "tier"]).any()
        titles.append(win)
        previous = d.championships.to_numpy()
        insolv += d.insolvencies.to_numpy()
        expired += d.expired.to_numpy()
        eng += (d[ENGINEERING].sum(axis=1) / d.cpi / MILLION).to_numpy()
        d = d.assign(insolvent_ever=insolv > 0, expired_ever=expired > 0, engineering_acc_real=eng.copy())
        if year not in YEARS:
            continue
        v = metrics(d)
        small, bstart = d["size"].eq(0), d.starting_tier.eq(1)
        groups = {"Todas": np.ones(N, dtype=bool), "Pequenas": small, "Bronze inicial": bstart,
                  "Bronze inicial pequenas": bstart & small, "Jogador": d.player_proxy.astype(bool)}
        for t, name in TIERS.items():
            groups[name] = d.tier.eq(t)
            groups[name + " pequenas"] = d.tier.eq(t) & small
        for name, mask in groups.items():
            agg = v[mask].groupby(d.seed[mask]).mean()
            if name in ("Todas",) + tuple(TIERS.values()):
                agg["gini_cash"] = v.cash_real[mask].groupby(d.seed[mask]).agg(gini)
                agg["gini_wealth"] = v.wealth_real[mask].groupby(d.seed[mask]).agg(gini)
            horizons.append(agg.assign(arm=arm, season=year, group=name).reset_index())
        for p, name in POLICY.items():
            mask = d.policy.eq(p)
            sub = v[mask].assign(position=d.position[mask], points=d.points[mask])
            agg = sub.groupby(d.seed[mask]).mean()
            policies.append(agg.assign(arm=arm, season=year, group=name).reset_index())
    return pd.concat(horizons), title_metrics(pd.concat(titles), arm), pd.concat(policies)


def title_metrics(titles, arm):
    rows = []
    for start, end in WINDOWS:
        sel = titles[titles.season.between(start, end)]
        for (seed, tier), world in sel.groupby(["seed", "tier"]):
            counts = world.groupby("team").size()
            shares = counts / counts.sum()
            dom = counts[counts.eq(counts.max())].index
            pol = world.drop_duplicates("team").set_index("team").loc[dom, "policy"]
            rows.append(dict(arm=arm, start=start, end=end, seed=seed, group=TIERS[tier],
                             hhi=(shares ** 2).sum(), top_share_pct=100 * shares.max(),
                             distinct_champions=len(counts), inefficient_dominant_pct=100 * pol.eq(3).mean(),
                             inefficient_title_pct=100 * world.policy.eq(3).mean(),
                             pointless_champion_pct=100 * world.points.eq(0).mean()))
    return pd.DataFrame(rows)


def stats(sample):
    s = pd.Series(sample).dropna().to_numpy()
    if not len(s):
        return dict(n=0, mean=np.nan, median=np.nan, p05=np.nan, p95=np.nan, min=np.nan, max=np.nan)
    lo, me, hi = np.quantile(s, [.05, .5, .95])
    return dict(n=len(s), mean=s.mean(), median=me, p05=lo, p95=hi, min=s.min(), max=s.max())


def tables(worlds, keys, out, name):
    long = worlds.melt(id_vars=["arm", "seed", *keys], var_name="metric", value_name="value")
    comp = {"method": "gzip", "compresslevel": 6, "mtime": 0}
    long.to_csv(out / f"{name}_por_semente.csv.gz", index=False, compression=comp)
    summary = pd.DataFrame([dict(zip(["arm", *keys, "metric"], k), **stats(g.value))
                            for k, g in long.groupby(["arm", *keys, "metric"], sort=False)])
    summary.to_csv(out / f"{name}.csv", index=False)
    wide = long.pivot_table(index=[*keys, "metric", "seed"], columns="arm", values="value", aggfunc="first")
    rows = []
    rng = np.random.default_rng(530900)
    for a, b in COMPARISONS:
        if a not in wide or b not in wide:
            continue
        delta = (wide[a] - wide[b]).rename("delta")
        for k, g in delta.groupby(level=list(range(len(keys) + 1)), sort=False):
            d = g.dropna().to_numpy()
            row = dict(zip([*keys, "metric"], k), comparison=f"{a}-{b}", **stats(d))
            if len(d):
                boot = rng.choice(d, size=(2000, len(d)), replace=True).mean(axis=1)
                row["ic95_inf"], row["ic95_sup"] = np.quantile(boot, [.025, .975])
            rows.append(row)
    pd.DataFrame(rows).to_csv(out / f"{name}_pareado.csv", index=False)
    return summary


def plot(h, t, p, directory):
    directory.mkdir(exist_ok=True)
    panels = [("Bronze inicial pequenas", "insolvent_acc_pct", "Pequenas do Bronze inicial · insolvência acumulada (%)"),
              ("Bronze", "gps_started", "Bronze · GPs iniciados"),
              ("Todas", "cash_real", "Caixa real (US$ mi)"),
              ("Todas", "wealth_real", "Patrimônio real (US$ mi)"),
              ("Bronze inicial pequenas", "reached_gold_pct", "Pequenas do Bronze inicial · chegaram à Gold (%)"),
              ("Todas", "tech", "Capital técnico médio")]
    fig, axes = plt.subplots(2, 3, figsize=(14, 7.5), layout="constrained")
    for ax, (g, m, label) in zip(axes.flat, panels):
        for arm in ARMS:
            s = h.query("group == @g and metric == @m and arm == @arm")
            ax.plot(s.season, s["mean"], marker="o", ms=3, label=arm)
        ax.set_xscale("log")
        ax.set_title(label, fontsize=9)
        ax.grid(alpha=.2)
    axes.flat[0].legend(fontsize=8)
    fig.savefig(directory / "economia.png", dpi=150)
    plt.close(fig)
    fig, axes = plt.subplots(1, 3, figsize=(14, 4), layout="constrained", sharey=True)
    for ax, tier in zip(axes, TIERS.values()):
        for arm in ARMS:
            s = t.query("group == @tier and metric == 'hhi' and arm == @arm").set_index(["start", "end"]).reindex(WINDOWS)
            ax.plot(range(len(WINDOWS)), s["mean"], marker="o", label=arm)
        ax.set_title(tier)
        ax.set_xticks(range(len(WINDOWS)), [f"{a}–{b}" for a, b in WINDOWS], rotation=40)
        ax.grid(alpha=.2)
    axes[0].set_ylabel("HHI médio dos títulos")
    axes[0].legend()
    fig.savefig(directory / "titulos.png", dpi=150)
    plt.close(fig)
    fig, axes = plt.subplots(1, 3, figsize=(14, 4), layout="constrained")
    for ax, m, label in zip(axes, ["driver_skill_mean", "eng_skill_mean", "driver_age_mean"],
                            ["Habilidade média dos pilotos", "Habilidade média dos engenheiros", "Idade média dos pilotos"]):
        for arm in ARMS[1:]:
            s = h.query("group == 'Todas' and metric == @m and arm == @arm")
            ax.plot(s.season, s["mean"], marker="o", ms=3, label=arm)
        ax.set_xscale("log")
        ax.set_title(label)
        ax.grid(alpha=.2)
    axes[0].legend()
    fig.savefig(directory / "pessoas.png", dpi=150)
    plt.close(fig)
    fig, axes = plt.subplots(1, 2, figsize=(11, 4), layout="constrained")
    for ax, m, label in zip(axes, ["position", "in_gold_pct"], ["Posição média (anos 1–100 amostrados)", "% na Gold"]):
        piv = p.query("metric == @m and season == 100").pivot(index="group", columns="arm", values="mean")
        piv.reindex(POLICY.values())[list(ARMS)].plot.bar(ax=ax, rot=0)
        ax.set_title(label + " · ano 100")
        ax.grid(alpha=.2, axis="y")
    fig.savefig(directory / "perfis.png", dpi=150)
    plt.close(fig)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--raw", type=Path, required=True)
    ap.add_argument("--control", type=Path, required=True)
    ap.add_argument("--out", type=Path, default=HERE / "results")
    ap.add_argument("--worlds", type=int, default=128)
    a = ap.parse_args()
    global N
    N = a.worlds * 42
    paths = {"C0": a.control, **{k: a.raw / f"{k}.csv.gz" for k in ARMS[1:]}}
    res = [collect(paths[k], k) for k in ARMS]
    tdir = a.out / "tables"
    tdir.mkdir(parents=True, exist_ok=True)
    h, t, p = [pd.concat(x) for x in zip(*res)]
    hs = tables(h, ["season", "group"], tdir, "horizontes")
    ts = tables(t, ["start", "end", "group"], tdir, "titulos")
    ps = tables(p, ["season", "group"], tdir, "perfis")
    plot(hs, ts, ps, a.out / "charts")
    print(f"{len(h):,} linhas de horizonte; {len(t):,} linhas de títulos; {len(p):,} linhas de perfil.")


if __name__ == "__main__":
    main()
