"""SIM-ECO-002-E: indicadores, diferenças pareadas por semente, comparação A/B/E e gráficos.

Indicadores e critérios reaproveitados de SIM-ECO-002-A (`analyze.py`, PR #88: métricas por mundo,
janelas de títulos, segmentos, contas, extremos) e de SIM-ECO-002-B (`analyze_b.py`, PR #89: médias
por categoria pareadas por semente, títulos 51-100, campeãs recorrentes, sobrevivência).
IC95%: 2.000 reamostragens dos 128 mundos, semente 530900 + horizonte, como em SIM-ECO-001.

Braços (mesmas 128 sementes):
  sim_eco_001        principal publicado no PR #87 (partes em ../sim_eco_001/results/raw)
  protocolo          controle de A e de E (results/raw/protocolo.csv.gz)
  eco_002_e          estratégia E (results/raw/eco_002_e.csv.gz)
  controle_indexado  controle de B (results/raw/controle_indexado.csv.gz)
  eco_002_a          estratégia A: dados publicados no PR #88 (--a-raw, opcional)
  reducao_despesas   estratégia B reexecutada com o simulate_b.py do PR #89 (--b-raw, opcional)
"""
from pathlib import Path
import argparse
import gzip
import io

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

import eco002e

sim = eco002e.sim
M = sim.M
HERE = Path(__file__).resolve().parent
RES = HERE / "results"
TAB = RES / "tables"
CHART = RES / "charts"
HORIZONS = [1, 5, 10, 20, 30, 50, 100]
TIERS = {1: "Bronze", 2: "Silver", 3: "Gold"}
SIZES = {0: "pequena", 1: "intermediária", 2: "grande"}
POLICIES = {0: "conservadora", 1: "equilibrada", 2: "agressiva", 3: "ineficiente"}
ENG_A = ["development", "fabrication", "materials", "testing", "engineering_wages", "fabrication_wages"]
ENG_B = ["development", "testing", "fabrication", "materials"]
RECURRING = ["marketing", "logistics", "fuel"]
SPONSOR = ["sponsor_sign", "sponsor_gp", "sponsor_end"]
PUBLIC = ["tv", "race_prize", "constructor"]
BOOT_SEED = 530900
MAIN = ["sim_eco_001", "protocolo", "eco_002_e"]
LABEL = {"sim_eco_001": "SIM-ECO-001 (referência)", "protocolo": "Protocolo comum (controle)",
         "eco_002_e": "SIM-ECO-002-E", "controle_indexado": "Controle de B", "eco_002_a": "SIM-ECO-002-A",
         "reducao_despesas": "SIM-ECO-002-B"}
COLOR = {"sim_eco_001": "#257de0", "protocolo": "#f47230", "eco_002_e": "#7c5cd6",
         "eco_002_a": "#00b894", "reducao_despesas": "#d6336c", "controle_indexado": "#888888"}
STYLE = {"sim_eco_001": ":", "protocolo": "--", "eco_002_e": "-"}
STRATEGIES = [("eco_002_a", "protocolo", "A"), ("reducao_despesas", "controle_indexado", "B"),
              ("eco_002_e", "protocolo", "E")]

def bootstrap_ci(diff, h):
    rng = np.random.default_rng(BOOT_SEED + h)
    boot = diff[rng.integers(0, len(diff), (2000, len(diff)))].mean(axis=1)
    return np.quantile(boot, .025), np.quantile(boot, .975)

def raw_stream(arm, extra):
    if arm == "sim_eco_001":
        parts = sorted((eco002e.COMMON / "results" / "raw").glob("principal.csv.gz.part-*"))
        return gzip.open(io.BytesIO(b"".join(p.read_bytes() for p in parts)))
    if arm in extra:
        return extra[arm]
    path = RES / "raw" / f"{arm}.csv.gz"
    if not path.exists():
        parts = sorted((RES / "raw").glob(f"{arm}.csv.gz.part-*"))
        return gzip.open(io.BytesIO(b"".join(p.read_bytes() for p in parts)))
    return path

def load(arm, extra):
    d = pd.read_csv(raw_stream(arm, extra), low_memory=False)
    d["scenario"] = arm
    for c in ("cash", "wealth", "debt", "arrears", "income", "expense_in", "expense_out", "profit"):
        d["real_" + c + "_m"] = d[c] / d.cpi / M
    real = lambda cols: d[cols].sum(axis=1) / d.cpi / M
    d["nominal_cash_m"] = d.cash / M
    d["engineering_real_m"] = real(ENG_A)
    d["engineering_b_real_m"] = real(ENG_B)
    d["recurring_real_m"] = real(RECURRING)
    d["sponsor_real_m"] = real(SPONSOR)
    d["public_real_m"] = real(PUBLIC)
    d["investor_real_m"] = real(["investor"])
    d["investor_fine_real_m"] = real(["investor_fine"])
    d["marketing_real_m"] = real(["marketing"])
    d["gps"] = 24 - d.blocked_gps
    d["full_pct"] = 100 * (d.blocked_gps == 0)
    d["arrears_flag"] = (d.arrears > 0).astype(int)
    d["insolvency_flag"] = (d.insolvencies > 0).astype(int)
    d["expired_flag"] = (d.expired > 0).astype(int)
    d["has_debt"] = (d.debt > 0).astype(int)
    d["title"] = ((d.position == 1) & (d.points > 0)).astype(int)
    return d

def gini(v):
    x = np.sort(np.clip(np.asarray(v, dtype=float), 0, None))
    return 0. if x.sum() == 0 else 2 * np.dot(np.arange(1, len(x) + 1), x) / (len(x) * x.sum()) - (len(x) + 1) / len(x)

# ---------- indicadores por mundo (critérios de SIM-ECO-002-A) ----------
def world_metrics(d):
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
            med = np.median(w)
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
                sponsor_real_mean=g.sponsor_real_m.mean(), public_real_mean=g.public_real_m.mean(),
                investor_real_mean=g.investor_real_m.mean(), investor_fine_real_mean=g.investor_fine_real_m.mean(),
                marketing_real_mean=g.marketing_real_m.mean(),
                gini_wealth=gini(w), top4_share=100 * pos[-4:].sum() / max(pos.sum(), 1e-9),
                richest_real=w[-1], richest_over_median=w[-1] / med if med > 0 else np.nan,
                negative_wealth_pct=100 * (w < 0).mean(),
                hhi_bronze=hhi[1], hhi_silver=hhi[2], hhi_gold=hhi[3], max_title_share_gold=hhi["max3"],
                dominant_titles=dom.titles_cum, dominant_wealth_real=dom.real_wealth_m,
                dominant_over_median=dom.real_wealth_m / med if med > 0 else np.nan,
                dominant_ineficiente=int(dom.policy == 3),
                small_cash_real_p50=small.real_cash_m.median(), small_wealth_real_p50=small.real_wealth_m.median(),
                small_arrears_pct=100 * small.arrears_flag.mean(), small_ever_expired_pct=100 * small.ever_expired.mean(),
                small_ever_insolvent_pct=100 * small.ever_insolvent.mean(),
                small_negative_wealth_pct=100 * (small.real_wealth_m < 0).mean(),
                small_full_schedule_pct=100 * (small.gps == 24).mean(),
                small_gold_pct=100 * (small.tier == 3).mean(),
            ))
    return pd.DataFrame(rows)

def title_windows(d, s):
    rows = []
    t = d[d.title == 1]
    info = d[d.season == 1].set_index(["seed", "team"])[["size", "policy", "starting_tier"]]
    for lo, hi in ((1, 25), (26, 50), (51, 75), (76, 100), (51, 100), (1, 100)):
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

def title_seed(d):
    """Por semente e categoria, janela 51-100 (critério de SIM-ECO-002-B)."""
    w = d[(d.season > 50) & (d.title == 1)]
    rows = []
    for (seed, tier), g in d[d.season == 100].groupby(["seed", "tier"]):
        c = w[(w.seed == seed) & (w.tier == tier)].groupby("team").size().to_numpy()
        rows.append(dict(seed=seed, tier=tier, unique_champions=len(c),
                         top_title_share=c.max() / 50 if len(c) else 0., title_hhi=float(np.square(c / 50).sum())))
    return pd.DataFrame(rows)

def dominant(d, s):
    """Equipes com >=10 títulos nos anos 51-100, na mesma categoria nos anos 50 e 100 (critério de B)."""
    rows = []
    late = d[(d.season > 50) & (d.title == 1)]
    mid = d[d.season == 50].set_index(["seed", "team"])
    end = d[d.season == 100].set_index(["seed", "team"])
    counts = late.groupby(["seed", "team"]).size().reindex(end.index, fill_value=0)
    for name, mask in {"todas": counts >= 0, "campeas_recorrentes": counts >= 10, "sem_titulo": counts == 0}.items():
        for tier in (1, 2, 3):
            keep = mask & (end.tier == tier) & (mid.tier == tier)
            delta = end.real_cash_m[keep] - mid.real_cash_m[keep]
            rows.append(dict(scenario=s, cohort=name, tier=TIERS[tier], teams=int(keep.sum()),
                             cash50_p50=mid.real_cash_m[keep].median(), cash100_p50=end.real_cash_m[keep].median(),
                             delta_cash_p50=delta.median(), wealth100_p50=end.real_wealth_m[keep].median(),
                             ineficiente_pct=100 * (end.policy[keep] == 3).mean() if keep.any() else np.nan))
    return pd.DataFrame(rows)

def survival(d, s):
    rows = []
    for h in HORIZONS:
        g = d[d.season <= h]
        per = g.groupby(["seed", "team"]).agg(size=("size", "first"), start=("starting_tier", "first"),
                                              expired=("expired", "sum"), silver=("reached_silver", "max"),
                                              gold=("reached_gold", "max"), last_tier=("next_tier", "last"),
                                              gps=("gps", "last"), player=("player_proxy", "max"),
                                              game_over=("game_over_proxy", "max"))
        for (size, start), x in per.groupby(["size", "start"]):
            rows.append(dict(scenario=s, season=h, size=SIZES[size], starting_tier=TIERS[start], teams=len(x),
                             never_expired_pct=100 * (x.expired == 0).mean(),
                             full_schedule_pct=100 * (x.gps == 24).mean(),
                             reached_silver_pct=100 * x.silver.mean(), reached_gold_pct=100 * x.gold.mean()))
        p = per[per.player.astype(bool)]
        rows.append(dict(scenario=s, season=h, size="jogador_marcado", starting_tier="Bronze", teams=len(p),
                         never_expired_pct=100 * (p.expired == 0).mean(), full_schedule_pct=100 * (p.gps == 24).mean(),
                         reached_silver_pct=100 * p.silver.mean(), reached_gold_pct=100 * p.gold.mean(),
                         game_over_proxy_pct=100 * p.game_over.mean()))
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
        segs += [("perfil_categoria", f"{POLICIES[a]}-{TIERS[b]}", g) for (a, b), g in y.groupby(["policy", "tier"])]
        for kind, name, g in segs:
            row = dict(scenario=s, season=h, segment=kind, value=name, teams=len(g),
                       insolvency_year_pct=100 * g.insolvency_flag.mean(), expired_year_pct=100 * g.expired_flag.mean(),
                       arrears_pct=100 * g.arrears_flag.mean(), promoted=int(g.promoted.sum()),
                       titles=int(g.title.sum()))
            for m in metrics:
                x = g[m].to_numpy(dtype=float)
                row.update({f"{m}_p05": np.quantile(x, .05), f"{m}_p50": np.median(x),
                            f"{m}_p95": np.quantile(x, .95), f"{m}_mean": x.mean()})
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

# ---------- médias por categoria e semente (critério de SIM-ECO-002-B) ----------
CAT_METRICS = {"gps": "GPs disputados", "full_pct": "calendário completo (%)",
               "expired_flag": "atraso >90 d no ano", "insolvency_flag": "insolvência iniciada no ano",
               "real_cash_m": "caixa real", "real_wealth_m": "patrimônio real", "real_profit_m": "lucro real",
               "engineering_b_real_m": "engenharia (dev+testes+fabr.+mat.)", "recurring_real_m": "mkt+log+comb.",
               "cap_pct": "uso do teto (%)", "sponsor_real_m": "patrocínio", "public_real_m": "TV+prêmios",
               "investor_real_m": "aporte de investidor", "investor_fine_real_m": "multa de investidor",
               "marketing_real_m": "marketing", "real_debt_m": "dívida real"}

def category_means(d, s):
    y = d[d.season.isin(HORIZONS)]
    cols = list(CAT_METRICS)
    by_tier = y.groupby(["seed", "season", "tier"])[cols].mean().reset_index()
    allt = y.groupby(["seed", "season"])[cols].mean().reset_index().assign(tier=0)
    out = pd.concat([by_tier, allt], ignore_index=True)
    for c in ("expired_flag", "insolvency_flag"):
        out[c] *= 100
    out["scenario"] = s
    return out

def paired_table(frame, alt, base, keys, label):
    a = frame[frame.scenario == alt].set_index(keys)
    b = frame[frame.scenario == base].set_index(keys)
    cols = [c for c in a.columns if c not in ("scenario",) and pd.api.types.is_numeric_dtype(a[c])]
    groups = [k for k in keys if k not in ("seed",)]
    rows = []
    diff_all = (a[cols] - b.loc[a.index, cols])
    for grp, g in diff_all.groupby(level=groups[0] if len(groups) == 1 else groups):
        grp = grp if isinstance(grp, tuple) else (grp,)
        h = dict(zip(groups, grp)).get("season", 100)
        for c in cols:
            diff = g[c].dropna().to_numpy(dtype=float)
            if not len(diff):
                continue
            lo, hi = bootstrap_ci(diff, int(h))
            bb = b.loc[g.index, c]
            aa = a.loc[g.index, c]
            rows.append(dict(comparison=label, **dict(zip(groups, grp)), metric=c, worlds=len(diff),
                             base_mean=bb.mean(), alt_mean=aa.mean(), base_p50=bb.median(), alt_p50=aa.median(),
                             diff_mean=diff.mean(), ci95_low=lo, ci95_high=hi, diff_p05=np.quantile(diff, .05),
                             diff_p50=np.median(diff), diff_p95=np.quantile(diff, .95),
                             worlds_up_pct=100 * (diff > 0).mean(), worlds_down_pct=100 * (diff < 0).mean()))
    return pd.DataFrame(rows)

def extremes(w, arms):
    rows = []
    for s in arms:
        g = w[(w.scenario == s) & (w.season == 100)]
        for m in ("small_ever_expired_pct", "small_arrears_pct", "gini_wealth", "richest_over_median",
                  "max_title_share_gold", "ever_expired_pct", "wealth_real_p50"):
            lo, hi = g.loc[g[m].idxmin()], g.loc[g[m].idxmax()]
            rows.append(dict(scenario=s, metric=m, min=lo[m], seed_min=int(lo.seed), max=hi[m], seed_max=int(hi.seed)))
    return pd.DataFrame(rows)

def yearly_series(d, s):
    d = d.sort_values(["seed", "season", "team"])
    cum = d.groupby(["seed", "team"])[["expired_flag"]].cumsum()
    d = d.assign(ever_expired=(cum.expired_flag > 0).astype(int))
    g = d.groupby(["seed", "season"])
    out = pd.DataFrame({"wealth_real_p50": g.real_wealth_m.median(), "arrears_pct": 100 * g.arrears_flag.mean(),
                        "gini_wealth": g.real_wealth_m.apply(gini)})
    sm = d[d["size"] == 0].groupby(["seed", "season"])
    out["small_wealth_real_p50"] = sm.real_wealth_m.median()
    out["small_ever_expired_pct"] = 100 * sm.ever_expired.mean()
    br = d[d.tier == 1].groupby(["seed", "season"])
    out["bronze_gps_mean"] = br.gps.mean()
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

def style():
    plt.rcParams.update({"font.size": 9, "axes.spines.top": False, "axes.spines.right": False,
                         "axes.grid": True, "grid.color": "#e5e5e5", "grid.linewidth": .6})

def chart_longitudinal(y):
    panels = [("wealth_real_p50", "Patrimônio real mediano (US$ mi, ano 1)"),
              ("small_wealth_real_p50", "Patrimônio real mediano — equipes pequenas"),
              ("bronze_gps_mean", "GPs disputados por equipe Bronze (média)"),
              ("small_ever_expired_pct", "Pequenas com atraso >90 dias acumulado (%)"),
              ("gini_wealth", "Gini do patrimônio real (≥0)"),
              ("max_title_share_gold", "Maior fatia de títulos Gold de uma equipe")]
    fig, axes = plt.subplots(3, 2, figsize=(10, 10), constrained_layout=True)
    for ax, (col, title) in zip(axes.ravel(), panels):
        for s in MAIN:
            g = y[y.scenario == s].groupby("season")[col]
            ax.fill_between(g.median().index, g.quantile(.05), g.quantile(.95), color=COLOR[s], alpha=.12, lw=0)
            ax.plot(g.median().index, g.median(), color=COLOR[s], ls=STYLE[s], lw=2, label=LABEL[s])
        ax.set_title(title, loc="left", fontsize=10, color="#191919")
        ax.set_xlabel("Temporada", color="#666666")
    axes[0, 0].legend(frameon=False)
    fig.suptitle("SIM-ECO-002-E — mediana entre 128 mundos e faixa P05–P95", x=.01, ha="left", fontsize=11)
    fig.savefig(CHART / "longitudinal.png", dpi=130)
    plt.close(fig)

def chart_revenue(acc):
    """Receitas por categoria no ano 30 e 100: controle x E (média real por equipe)."""
    groups = {"Investidor": ["investor", "investor_bonus"], "Patrocínio abertura": ["sponsor_sign"],
              "Patrocínio GPs": ["sponsor_gp"], "Patrocínio encerramento": ["sponsor_end"], "TV": ["tv"],
              "Prêmios de corrida": ["race_prize"], "Construtores": ["constructor"]}
    colors = ["#9aa5b1", "#4c6ef5", "#748ffc", "#bac8ff", "#f59f00", "#ffd43b", "#2f9e44"]
    fig, axes = plt.subplots(2, 3, figsize=(11, 6.5), constrained_layout=True, sharey=False)
    for r, h in enumerate((30, 100)):
        for c, tier in enumerate(("Bronze", "Silver", "Gold")):
            ax = axes[r, c]
            a = acc[(acc.season == h) & (acc.tier == tier)]
            bottom = np.zeros(2)
            for (name, accs), col in zip(groups.items(), colors):
                vals = [a[(a.scenario == s) & a.account.isin(accs)].mean_real_m.sum() for s in ("protocolo", "eco_002_e")]
                ax.bar([0, 1], vals, bottom=bottom, color=col, width=.6, label=name if (r, c) == (0, 0) else None)
                bottom += vals
            ax.set_xticks([0, 1], ["Controle", "002-E"])
            ax.set_title(f"{tier} — ano {h}", loc="left", fontsize=10)
            ax.grid(axis="x", visible=False)
    axes[0, 0].set_ylabel("US$ mi reais por equipe")
    axes[1, 0].set_ylabel("US$ mi reais por equipe")
    fig.legend(loc="outside right center", frameon=False)
    fig.suptitle("Composição das receitas — média real por equipe", x=.01, ha="left", fontsize=11)
    fig.savefig(CHART / "receitas_composicao.png", dpi=130)
    plt.close(fig)

def chart_strategies(cmp):
    panels = [("gps", "Δ GPs disputados"), ("expired_flag", "Δ atraso >90 d (p.p.)"),
              ("real_cash_m", "Δ caixa real (US$ mi)"), ("engineering_b_real_m", "Δ engenharia (US$ mi)")]
    fig, axes = plt.subplots(1, 4, figsize=(12, 3.6), constrained_layout=True)
    x = np.arange(3)
    for ax, (m, title) in zip(axes, panels):
        for k, (_, _, lab) in enumerate(STRATEGIES):
            g = cmp[(cmp.comparison == lab) & (cmp.metric == m) & (cmp.season == 30)].set_index("tier")
            vals = [g.loc[t, "diff_mean"] for t in (1, 2, 3)]
            err = np.array([[g.loc[t, "diff_mean"] - g.loc[t, "ci95_low"] for t in (1, 2, 3)],
                            [g.loc[t, "ci95_high"] - g.loc[t, "diff_mean"] for t in (1, 2, 3)]])
            arm = STRATEGIES[k][0]
            ax.bar(x + (k - 1) * .26, vals, width=.24, color=COLOR[arm], yerr=err, ecolor="#444", capsize=2,
                   label=f"{lab}" if ax is axes[0] else None)
        ax.axhline(0, color="#333", lw=.8)
        ax.set_xticks(x, ["Bronze", "Silver", "Gold"])
        ax.set_title(title, loc="left", fontsize=10)
        ax.grid(axis="x", visible=False)
    axes[0].legend(frameon=False, title="Estratégia")
    fig.suptitle("Efeito isolado por categoria no ano 30 (estratégia − seu controle, média pareada e IC95%)",
                 x=.01, ha="left", fontsize=11)
    fig.savefig(CHART / "comparacao_estrategias.png", dpi=130)
    plt.close(fig)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--a-raw", type=Path, help="eco_002_a.csv.gz publicado no PR #88 (remontado)")
    parser.add_argument("--b-raw", type=Path, help="reducao_despesas.csv.gz reexecutado com o PR #89")
    args = parser.parse_args()
    extra = {}
    if args.a_raw:
        extra["eco_002_a"] = args.a_raw
    if args.b_raw:
        extra["reducao_despesas"] = args.b_raw
    TAB.mkdir(parents=True, exist_ok=True)
    CHART.mkdir(parents=True, exist_ok=True)
    style()
    arms = MAIN + ["controle_indexado"] + [a for a in ("eco_002_a", "reducao_despesas") if a in extra]
    worlds, segs, accs, years, titles, cats, tseed, doms, surv = [], [], [], [], [], [], [], [], []
    for s in arms:
        d = load(s, extra)
        print(f"{s}: {len(d):,} registros", flush=True)
        w = world_metrics(d)
        w["scenario"] = s
        worlds.append(w)
        cats.append(category_means(d, s))
        titles.append(title_windows(d, s))
        ts = title_seed(d)
        ts["scenario"] = s
        tseed.append(ts)
        doms.append(dominant(d, s))
        surv.append(survival(d, s))
        if s in MAIN:
            segs.append(segment_table(d, s))
            accs.append(accounts_table(d, s))
            years.append(yearly_series(d, s))
        del d
    w = pd.concat(worlds, ignore_index=True)
    w.to_csv(TAB / "mundos_por_horizonte.csv", index=False, float_format="%.6g")
    summary = w.groupby(["scenario", "season"]).agg(["median", lambda x: x.quantile(.05), lambda x: x.quantile(.95)])
    summary.columns = [f"{a}_{ {'median': 'p50', '<lambda_0>': 'p05', '<lambda_1>': 'p95'}[b] }" for a, b in summary.columns]
    summary.reset_index().to_csv(TAB / "resumo_mundos.csv", index=False, float_format="%.6g")
    acc = pd.concat(accs)
    acc.to_csv(TAB / "receitas_despesas.csv", index=False, float_format="%.6g")
    pd.concat(segs).to_csv(TAB / "segmentos.csv", index=False, float_format="%.6g")
    pd.concat(titles).to_csv(TAB / "titulos_janelas.csv", index=False, float_format="%.6g")
    pd.concat(doms).to_csv(TAB / "dominantes.csv", index=False, float_format="%.6g")
    pd.concat(surv).to_csv(TAB / "sobrevivencia.csv", index=False, float_format="%.6g")
    y = pd.concat(years, ignore_index=True)
    y.to_csv(TAB / "series_anuais.csv", index=False, float_format="%.6g")
    wk = ["seed", "season"]
    pairs = pd.concat([paired_table(w, "eco_002_e", "protocolo", wk, "E - protocolo"),
                       paired_table(w, "eco_002_e", "sim_eco_001", wk, "E - sim_eco_001"),
                       paired_table(w, "protocolo", "sim_eco_001", wk, "protocolo - sim_eco_001")])
    pairs.to_csv(TAB / "pareado.csv", index=False, float_format="%.6g")
    c = pd.concat(cats, ignore_index=True)
    ck = ["seed", "season", "tier"]
    cat_pairs = pd.concat([paired_table(c, "eco_002_e", "protocolo", ck, "E - protocolo"),
                           paired_table(c, "eco_002_e", "sim_eco_001", ck, "E - sim_eco_001")])
    cat_pairs.to_csv(TAB / "pareado_categorias.csv", index=False, float_format="%.6g")
    ts = pd.concat(tseed, ignore_index=True)
    ts["season"] = 100
    tk = ["seed", "season", "tier"]
    tpairs = [paired_table(ts, "eco_002_e", "protocolo", tk, "E - protocolo")]
    cmp = []
    for alt, base, lab in STRATEGIES:
        if alt in arms:
            cmp.append(paired_table(c, alt, base, ck, lab))
            cmp.append(paired_table(w, alt, base, wk, lab).assign(tier=-1))
            tpairs.append(paired_table(ts, alt, base, tk, lab))
    pd.concat(tpairs).to_csv(TAB / "titulos_51_100_pareado.csv", index=False, float_format="%.6g")
    cmp = pd.concat(cmp, ignore_index=True)
    cmp.to_csv(TAB / "comparacao_estrategias.csv", index=False, float_format="%.6g")
    extremes(w, arms).to_csv(TAB / "extremos.csv", index=False, float_format="%.6g")
    chart_longitudinal(y)
    chart_revenue(acc)
    if {"eco_002_a", "reducao_despesas"} <= set(arms):
        chart_strategies(cmp[cmp.tier >= 0])
    print("tabelas e gráficos gravados", flush=True)

if __name__ == "__main__":
    main()
