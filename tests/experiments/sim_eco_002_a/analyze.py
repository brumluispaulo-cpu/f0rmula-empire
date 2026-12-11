"""SIM-ECO-002-A: indicadores, diferenças pareadas por semente e gráficos.

Cenários comparados (mesmas 128 sementes 530001-530128):
- sim_eco_001: dados brutos publicados no PR #87 (principal), remontados das partes.
- protocolo: protocolo comum SIM-ECO-002 sem a estratégia (controle).
- eco_002_a: estratégia de recuperação de receitas.
"""
from pathlib import Path
import gzip
import shutil

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

import eco002

sim = eco002.sim
M = sim.M
HERE = Path(__file__).resolve().parent
RES = HERE / "results"
TAB = RES / "tables"
CHART = RES / "charts"
HORIZONS = [1, 5, 10, 20, 30, 50, 100]
SCEN = ["sim_eco_001", "protocolo", "eco_002_a"]
LABEL = {"sim_eco_001": "SIM-ECO-001 (referência)", "protocolo": "Protocolo comum (controle)",
         "eco_002_a": "SIM-ECO-002-A"}
COLOR = {"sim_eco_001": "#257de0", "protocolo": "#f47230", "eco_002_a": "#00b894"}
STYLE = {"sim_eco_001": ":", "protocolo": "--", "eco_002_a": "-"}
TIERS = {1: "Bronze", 2: "Silver", 3: "Gold"}
SIZES = {0: "pequena", 1: "intermediária", 2: "grande"}
POLICIES = {0: "conservadora", 1: "equilibrada", 2: "agressiva", 3: "ineficiente"}
ENGINEERING = ["development", "fabrication", "materials", "testing", "engineering_wages", "fabrication_wages"]
BOOT_SEED = 530900

def raw_path(s):
    if s == "sim_eco_001":
        target = Path("/tmp/sim_eco_001_principal.csv.gz")
        if not target.exists():
            parts = sorted((eco002.COMMON / "results" / "raw").glob("principal.csv.gz.part-*"))
            with target.open("wb") as out:
                for p in parts:
                    with p.open("rb") as f:
                        shutil.copyfileobj(f, out)
        return target
    return RES / "raw" / f"{s}.csv.gz"

def load(s):
    d = pd.read_csv(raw_path(s), low_memory=False)
    d["scenario"] = s
    for c in ("cash", "wealth", "debt", "arrears", "income", "expense_in", "expense_out", "profit"):
        d["real_" + c + "_m"] = d[c] / d.cpi / M
    d["nominal_cash_m"] = d.cash / M
    d["engineering_real_m"] = d[ENGINEERING].sum(axis=1) / d.cpi / M
    d["gps"] = 24 - d.blocked_gps
    d["arrears_flag"] = (d.arrears > 0).astype(int)
    d["insolvency_flag"] = (d.insolvencies > 0).astype(int)
    d["expired_flag"] = (d.expired > 0).astype(int)
    d["has_debt"] = (d.debt > 0).astype(int)
    d["title"] = ((d.position == 1) & (d.points > 0)).astype(int)
    return d

def q(x):
    x = np.asarray(x, dtype=float)
    return dict(min=x.min(), p05=np.quantile(x, .05), p50=np.median(x), p95=np.quantile(x, .95), max=x.max(),
                mean=x.mean())

def gini(v):
    x = np.sort(np.clip(np.asarray(v, dtype=float), 0, None))
    return 0. if x.sum() == 0 else 2 * np.dot(np.arange(1, len(x) + 1), x) / (len(x) * x.sum()) - (len(x) + 1) / len(x)

def world_metrics(d):
    """One row per seed and horizon. Cumulative events cover seasons 1..h."""
    rows = []
    d = d.sort_values(["seed", "season", "team"])
    cum = d.groupby(["seed", "team"])[["expired_flag", "insolvency_flag", "title", "promoted"]].cumsum()
    d = d.assign(ever_expired=(cum.expired_flag > 0).astype(int), ever_insolvent=(cum.insolvency_flag > 0).astype(int),
                 titles_cum=cum.title, promotions_cum=cum.promoted)
    for h in HORIZONS:
        y = d[d.season == h]
        upto = d[d.season <= h]
        tit = upto[upto.title == 1].groupby(["seed", "tier", "team"]).size()
        for seed, g in y.groupby("seed"):
            small = g[g["size"] == 0]
            w = np.sort(g.real_wealth_m.to_numpy())
            pos = np.clip(w, 0, None)
            t = tit.loc[seed] if seed in tit.index.get_level_values(0) else pd.Series(dtype=float)
            hhi = {}
            for tier in (1, 2, 3):
                s = t.loc[tier] if tier in t.index.get_level_values(0) else pd.Series(dtype=float)
                share = s / s.sum() if len(s) else s
                hhi[tier] = float((share ** 2).sum()) if len(s) else np.nan
                hhi[f"max{tier}"] = float(share.max()) if len(s) else np.nan
            dom = g.sort_values(["titles_cum", "real_wealth_m"], ascending=False).iloc[0]
            rows.append(dict(
                seed=seed, season=h,
                cash_real_p50=g.real_cash_m.median(), cash_nominal_p50=g.nominal_cash_m.median(),
                profit_real_p50=g.real_profit_m.median(), wealth_real_p50=g.real_wealth_m.median(),
                debt_real_p50=g.real_debt_m.median(), debt_teams_pct=100 * g.has_debt.mean(),
                cap_pct_p50=g.cap_pct.median(), gps_mean=g.gps.mean(), full_schedule_pct=100 * (g.gps == 24).mean(),
                engineering_real_p50=g.engineering_real_m.median(),
                insolvency_year_pct=100 * g.insolvency_flag.mean(), expired_year_pct=100 * g.expired_flag.mean(),
                arrears_pct=100 * g.arrears_flag.mean(), ever_expired_pct=100 * g.ever_expired.mean(),
                promotions_cum=g.promotions_cum.sum(),
                gini_wealth=gini(w), top4_share=100 * pos[-4:].sum() / max(pos.sum(), 1e-9),
                richest_real=w[-1], richest_over_median=w[-1] / max(np.median(w), 1e-9) if np.median(w) > 0 else np.nan,
                negative_wealth_pct=100 * (w < 0).mean(),
                hhi_bronze=hhi[1], hhi_silver=hhi[2], hhi_gold=hhi[3], max_title_share_gold=hhi["max3"],
                dominant_titles=dom.titles_cum, dominant_wealth_real=dom.real_wealth_m,
                dominant_over_median=dom.real_wealth_m / np.median(w) if np.median(w) > 0 else np.nan,
                small_cash_real_p50=small.real_cash_m.median(), small_wealth_real_p50=small.real_wealth_m.median(),
                small_arrears_pct=100 * small.arrears_flag.mean(), small_ever_expired_pct=100 * small.ever_expired.mean(),
                small_ever_insolvent_pct=100 * small.ever_insolvent.mean(),
                small_negative_wealth_pct=100 * (small.real_wealth_m < 0).mean(),
                small_full_schedule_pct=100 * (small.gps == 24).mean(),
                small_gold_pct=100 * (small.tier == 3).mean(),
            ))
    return pd.DataFrame(rows)

def title_windows(d, s):
    """Title concentration per tier and window, and who the dominant teams are."""
    rows = []
    t = d[d.title == 1]
    info = d[d.season == 1].set_index(["seed", "team"])[["size", "policy", "starting_tier"]]
    for lo, hi in ((1, 25), (26, 50), (51, 75), (76, 100), (1, 100)):
        w = t[(t.season >= lo) & (t.season <= hi)]
        for tier in (1, 2, 3):
            c = w[w.tier == tier].groupby(["seed", "team"]).size()
            share = c / c.groupby("seed").transform("sum")
            hhi = (share ** 2).groupby("seed").sum()
            top = share.groupby("seed").idxmax()
            dom = info.loc[top.to_list()].reset_index()
            rows.append(dict(scenario=s, window=f"{lo}-{hi}", tier=TIERS[tier], hhi_p50=hhi.median(),
                             hhi_p05=hhi.quantile(.05), hhi_p95=hhi.quantile(.95),
                             max_share_p50=share.groupby("seed").max().median(),
                             max_share_p95=share.groupby("seed").max().quantile(.95),
                             distinct_champions_p50=c.groupby("seed").size().median(),
                             dominant_small_pct=100 * (dom["size"] == 0).mean(),
                             dominant_ineficiente_pct=100 * (dom.policy == 3).mean(),
                             dominant_agressiva_pct=100 * (dom.policy == 2).mean(),
                             dominant_conservadora_pct=100 * (dom.policy == 0).mean()))
    return pd.DataFrame(rows)

def segment_table(d, s):
    rows = []
    metrics = ["real_cash_m", "nominal_cash_m", "real_profit_m", "real_wealth_m", "real_debt_m", "cap_pct", "gps",
               "engineering_real_m"]
    for h in HORIZONS:
        y = d[d.season == h]
        segs = [("todas", "todas", y)]
        segs += [("categoria", TIERS[k], g) for k, g in y.groupby("tier")]
        segs += [("porte", SIZES[k], g) for k, g in y.groupby("size")]
        segs += [("perfil", POLICIES[k], g) for k, g in y.groupby("policy")]
        segs += [("porte_categoria", f"{SIZES[a]}-{TIERS[b]}", g) for (a, b), g in y.groupby(["size", "tier"])]
        for kind, name, g in segs:
            row = dict(scenario=s, season=h, segment=kind, value=name, teams=len(g),
                       insolvency_year_pct=100 * g.insolvency_flag.mean(), expired_year_pct=100 * g.expired_flag.mean(),
                       arrears_pct=100 * g.arrears_flag.mean(), promoted=int(g.promoted.sum()),
                       titles=int(g.title.sum()))
            for m in metrics:
                for k, v in q(g[m]).items():
                    row[f"{m}_{k}"] = v
            rows.append(row)
    return pd.DataFrame(rows)

def accounts_table(d, s):
    rows = []
    accounts = list(sim.INCOME) + list(sim.IN_CAP) + list(sim.OUT_CAP) + ["loan_in", "principal_paid"]
    for h in HORIZONS:
        y = d[d.season == h]
        for tier, g in [("todas", y)] + [(TIERS[k], g) for k, g in y.groupby("tier")]:
            for a in accounts:
                v = g[a] / g.cpi / M
                kind = "receita" if a in sim.INCOME else ("financiamento" if a in ("loan_in", "principal_paid")
                                                          else ("despesa_dentro_teto" if a in sim.IN_CAP else "despesa_fora_teto"))
                rows.append(dict(scenario=s, season=h, tier=tier, account=a, kind=kind, mean_real_m=v.mean(),
                                 p50_real_m=v.median(), p05_real_m=v.quantile(.05), p95_real_m=v.quantile(.95)))
    return pd.DataFrame(rows)

def paired(w, base, alt):
    a = w[w.scenario == alt].set_index(["seed", "season"])
    b = w[w.scenario == base].set_index(["seed", "season"])
    cols = [c for c in a.columns if c not in ("scenario",)]
    rows = []
    for h in HORIZONS:
        for c in cols:
            diff = (a.loc[(slice(None), h), c] - b.loc[(slice(None), h), c]).dropna().to_numpy()
            if not len(diff):
                continue
            rng = np.random.default_rng(BOOT_SEED + h)
            boot = diff[rng.integers(0, len(diff), (2000, len(diff)))].mean(axis=1)
            rows.append(dict(comparison=f"{alt} - {base}", season=h, metric=c, worlds=len(diff),
                             base_p50=b.loc[(slice(None), h), c].median(), alt_p50=a.loc[(slice(None), h), c].median(),
                             diff_mean=diff.mean(), diff_p05=np.quantile(diff, .05), diff_p50=np.median(diff),
                             diff_p95=np.quantile(diff, .95), ci95_low=np.quantile(boot, .025),
                             ci95_high=np.quantile(boot, .975), worlds_up_pct=100 * (diff > 0).mean(),
                             worlds_down_pct=100 * (diff < 0).mean()))
    return pd.DataFrame(rows)

def extremes(w):
    rows = []
    for s in SCEN:
        g = w[(w.scenario == s) & (w.season == 100)]
        for m in ("small_ever_expired_pct", "small_arrears_pct", "gini_wealth", "richest_over_median",
                  "max_title_share_gold", "ever_expired_pct", "wealth_real_p50"):
            lo, hi = g.loc[g[m].idxmin()], g.loc[g[m].idxmax()]
            rows.append(dict(scenario=s, metric=m, min=lo[m], seed_min=int(lo.seed), max=hi[m], seed_max=int(hi.seed)))
    return pd.DataFrame(rows)

def band(ax, frame, col, s):
    g = frame[frame.scenario == s].groupby("season")[col]
    x = g.median().index
    ax.fill_between(x, g.quantile(.05), g.quantile(.95), color=COLOR[s], alpha=.12, lw=0)
    ax.plot(x, g.median(), color=COLOR[s], ls=STYLE[s], lw=2, label=LABEL[s])

def charts(yearly):
    CHART.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({"font.size": 9, "axes.spines.top": False, "axes.spines.right": False,
                         "axes.grid": True, "grid.color": "#e5e5e5", "grid.linewidth": .6})
    panels = [("wealth_real_p50", "Patrimônio real mediano (US$ mi, ano 1)"),
              ("small_wealth_real_p50", "Patrimônio real mediano — equipes pequenas"),
              ("arrears_pct", "Equipes com obrigações vencidas (%)"),
              ("small_ever_expired_pct", "Pequenas com atraso >90 dias acumulado (%)"),
              ("gini_wealth", "Gini do patrimônio real (≥0)"),
              ("max_title_share_gold", "Maior fatia de títulos Gold de uma equipe")]
    fig, axes = plt.subplots(3, 2, figsize=(10, 10), constrained_layout=True)
    for ax, (col, title) in zip(axes.ravel(), panels):
        for s in SCEN:
            band(ax, yearly, col, s)
        ax.set_title(title, loc="left", fontsize=10, color="#191919")
        ax.set_xlabel("Temporada", color="#666666")
    axes[0, 0].legend(frameon=False)
    fig.suptitle("SIM-ECO-002-A — mediana entre 128 mundos e faixa P05–P95", x=.01, ha="left", fontsize=11)
    fig.savefig(CHART / "longitudinal.png", dpi=130)
    plt.close(fig)

def yearly_series(d, s):
    """Cheaper per-season world metrics for charts (all 100 seasons)."""
    d = d.sort_values(["seed", "season", "team"])
    cum = d.groupby(["seed", "team"])[["expired_flag", "title"]].cumsum()
    d = d.assign(ever_expired=(cum.expired_flag > 0).astype(int), tcum=cum.title)
    g = d.groupby(["seed", "season"])
    out = pd.DataFrame({
        "wealth_real_p50": g.real_wealth_m.median(),
        "arrears_pct": 100 * g.arrears_flag.mean(),
        "gini_wealth": g.real_wealth_m.apply(gini),
    })
    sm = d[d["size"] == 0].groupby(["seed", "season"])
    out["small_wealth_real_p50"] = sm.real_wealth_m.median()
    out["small_ever_expired_pct"] = 100 * sm.ever_expired.mean()
    gold = d[(d.tier == 3) & (d.title == 1)][["seed", "season", "team"]]
    shares = []
    for seed, gg in gold.groupby("seed"):
        counts = {}
        for season, team in zip(gg.season, gg.team):
            counts[team] = counts.get(team, 0) + 1
            shares.append((seed, season, max(counts.values()) / sum(counts.values())))
    sh = pd.DataFrame(shares, columns=["seed", "season", "max_title_share_gold"]).set_index(["seed", "season"])
    out = out.join(sh)
    out["scenario"] = s
    return out.reset_index()

def main():
    TAB.mkdir(parents=True, exist_ok=True)
    worlds, segments, accounts, yearly, titles = [], [], [], [], []
    for s in SCEN:
        d = load(s)
        print(f"{s}: {len(d):,} registros", flush=True)
        w = world_metrics(d)
        w["scenario"] = s
        worlds.append(w)
        segments.append(segment_table(d, s))
        accounts.append(accounts_table(d, s))
        yearly.append(yearly_series(d, s))
        titles.append(title_windows(d, s))
        del d
    w = pd.concat(worlds, ignore_index=True)
    w.to_csv(TAB / "mundos_por_horizonte.csv", index=False, float_format="%.6g")
    pd.concat(segments).to_csv(TAB / "segmentos.csv", index=False, float_format="%.6g")
    pd.concat(accounts).to_csv(TAB / "receitas_despesas.csv", index=False, float_format="%.6g")
    pd.concat(titles).to_csv(TAB / "titulos_janelas.csv", index=False, float_format="%.6g")
    y = pd.concat(yearly, ignore_index=True)
    y.to_csv(TAB / "series_anuais.csv", index=False, float_format="%.6g")
    summary = w.groupby(["scenario", "season"]).agg(["median", lambda x: x.quantile(.05), lambda x: x.quantile(.95)])
    summary.columns = [f"{a}_{ {'median': 'p50', '<lambda_0>': 'p05', '<lambda_1>': 'p95'}[b] }" for a, b in summary.columns]
    summary.reset_index().to_csv(TAB / "resumo_mundos.csv", index=False, float_format="%.6g")
    pairs = pd.concat([paired(w, "sim_eco_001", "eco_002_a"), paired(w, "protocolo", "eco_002_a"),
                       paired(w, "sim_eco_001", "protocolo")])
    pairs.to_csv(TAB / "pareado.csv", index=False, float_format="%.6g")
    extremes(w).to_csv(TAB / "extremos.csv", index=False, float_format="%.6g")
    charts(y)
    print("tabelas e gráficos gravados", flush=True)

if __name__ == "__main__":
    main()
