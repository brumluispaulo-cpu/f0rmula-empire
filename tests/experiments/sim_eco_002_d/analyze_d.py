"""SIM-ECO-002-D: tables, paired differences by seed and charts.

Arms (same 128 seeds, same simulator, same policies and initial conditions):
  principal          SIM-ECO-001 published reference (TV/prizes nominal), PR #87 raw data
  controle_indexado  common SIM-ECO-002 protocol (TV/prizes indexed at 3%), SIM-ECO-001 tables;
                     same bytes as the 002-B control (SHA-256 checked in verify_d.py)
  progressao_categoria controle_indexado + SIM-ECO-002-D: investor cut, marketing, logistics and
                     fuel tables by category (Bronze 20%/5-30%/3-7%/1-3%, Silver 30%/7.5-30%/4-8%/
                     1.25-4%, Gold 40%/10-30%/4.5-8.5%/1.5-5%); everything else unchanged

Indicators: those of 002-B (paired differences, flows, concentration, dominance, survival) plus
those of 002-A (arrears, wealth Gini, richest team, title windows with the dominant's profile,
investor fines), so the three strategies can be read side by side.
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

from simulate_d import common

INCOME, IN_CAP, OUT_CAP, M = common.INCOME, common.IN_CAP, common.OUT_CAP, common.M
HERE = Path(__file__).resolve().parent
REF_PARTS = sorted((HERE.parent / "sim_eco_001" / "results" / "raw").glob("principal.csv.gz.part-*"))
HORIZONS = [1, 5, 10, 20, 30, 50, 100]
TIERS = {1: "Bronze", 2: "Silver", 3: "Gold"}
SIZES = {0: "pequena", 1: "intermediária", 2: "grande"}
POLICIES = {0: "conservadora", 1: "equilibrada", 2: "agressiva", 3: "ineficiente"}
ARMS = ["principal", "controle_indexado", "progressao_categoria"]
LABEL = {"principal": "SIM-ECO-001 (referência)", "controle_indexado": "Controle indexado",
         "progressao_categoria": "002-D progressão por categoria"}
COMPARISONS = [("progressao_categoria", "controle_indexado", "efeito_isolado_D"),
               ("progressao_categoria", "principal", "D_vs_SIM_ECO_001"),
               ("controle_indexado", "principal", "efeito_indexacao")]
BOOT_SEED = 530900
ENGINEERING = ["development", "testing", "fabrication", "materials"]
ENGINEERING_WAGES = ["engineering_wages", "fabrication_wages"]
RECURRING = ["marketing", "logistics", "fuel"]
# Metrics compared seed by seed. Mean over the teams of the segment inside each world.
METRICS = {
    "real_cash": "Caixa real (US$ mi)", "cash_nominal": "Caixa nominal (US$ mi)",
    "real_profit": "Lucro real (US$ mi)", "real_wealth": "Patrimônio real (US$ mi)",
    "income_real": "Receita real (US$ mi)", "expense_real": "Despesa real (US$ mi)",
    "recurring_real": "Marketing+logística+combustível real (US$ mi)",
    "engineering_real": "Investimento em engenharia real (US$ mi)",
    "engineering_cap_pct": "Engenharia (% do teto)", "tech": "Capital técnico",
    "gps_started": "GPs disputados (de 24)", "full_schedule_pct": "Calendário completo (%)",
    "insolvent_pct": "Início de insolvência no ano (%)", "expired_pct": "Atraso >90 dias no ano (%)",
    "cap_pct": "Uso do teto (%)", "debt_real": "Dívida real (US$ mi)",
    "borrowing_pct": "Tomou crédito no ano (%)", "promotion_pct": "Promovidas no ano (%)",
    "facilities": "Níveis de instalações",
    "profit_nominal": "Lucro nominal (US$ mi)", "wealth_nominal": "Patrimônio nominal (US$ mi)",
    "income_nominal": "Receita nominal (US$ mi)", "expense_nominal": "Despesa nominal (US$ mi)",
    "engineering_nominal": "Engenharia nominal (US$ mi)", "debt_nominal": "Dívida nominal (US$ mi)",
    "sponsor_real": "Patrocínio total real (US$ mi)", "public_real": "TV + prêmios real (US$ mi)",
}
KEY_METRICS = ["real_cash", "real_profit", "real_wealth", "engineering_real", "tech", "gps_started",
               "full_schedule_pct", "insolvent_pct", "expired_pct", "cap_pct", "debt_real"]


def read_arm(arm, raw):
    if arm == "principal":
        stream = gzip.open(io.BytesIO(b"".join(p.read_bytes() for p in REF_PARTS)))
    else:
        stream = raw / f"{arm}.csv.gz"
    data = pd.read_csv(stream, low_memory=False)
    real = lambda cols: data[cols].sum(axis=1) / data.cpi / M
    out = pd.DataFrame({
        "seed": data.seed, "team": data.team, "season": data.season, "tier": data.tier,
        "next_tier": data.next_tier, "starting_tier": data.starting_tier, "size": data["size"],
        "policy": data.policy, "position": data.position, "wins": data.wins, "points": data.points,
        "real_cash": data.real_cash / M, "cash_nominal": data.cash / M, "real_profit": data.real_profit / M,
        "real_wealth": data.real_wealth / M, "income_real": data.income / data.cpi / M,
        "expense_real": (data.expense_in + data.expense_out) / data.cpi / M,
        "recurring_real": real(RECURRING), "engineering_real": real(ENGINEERING),
        "engineering_wages_real": real(ENGINEERING_WAGES),
        "engineering_cap_pct": 100 * data[ENGINEERING].sum(axis=1) / data.cap, "tech": data.tech,
        "gps_started": 24 - data.blocked_gps, "full_schedule_pct": 100 * (data.blocked_gps == 0),
        "insolvent_pct": 100 * (data.insolvencies > 0), "expired_pct": 100 * (data.expired > 0),
        "expired": data.expired, "cap_pct": data.cap_pct, "debt_real": data.debt / data.cpi / M,
        "borrowing_pct": 100 * (data.loan_in > 0), "promotion_pct": 100 * data.promoted,
        "promoted": data.promoted, "demoted": data.demoted, "facilities": data.facilities,
        "reached_silver": data.reached_silver, "reached_gold": data.reached_gold,
        "player_proxy": data.player_proxy, "game_over_proxy": data.game_over_proxy,
        "investor_reducer_pct": data.investor_reducer_pct,
    })
    for col in INCOME + IN_CAP + OUT_CAP + ("loan_in", "principal_paid"):
        out["flow_" + col] = data[col] / data.cpi / M
    out["champion"] = (data.position == 1) & (data.points > 0)
    out["profit_nominal"] = data.profit / M
    out["wealth_nominal"] = data.wealth / M
    out["income_nominal"] = data.income / M
    out["expense_nominal"] = (data.expense_in + data.expense_out) / M
    out["engineering_nominal"] = data[ENGINEERING].sum(axis=1) / M
    out["debt_nominal"] = data.debt / M
    out["sponsor_real"] = real(["sponsor_sign", "sponsor_gp", "sponsor_end"])
    out["public_real"] = real(["tv", "race_prize", "constructor"])
    for col in INCOME + IN_CAP + OUT_CAP + ("loan_in", "principal_paid"):
        out["nflow_" + col] = data[col] / M
    out["arrears_real"] = data.arrears / data.cpi / M
    out["arrears_pct"] = 100 * (data.arrears > 0)
    out["investor_real"] = data.investor / data.cpi / M
    out["investor_fine_real"] = data.investor_fine / data.cpi / M
    return out


def indicators_a(frame, arm):
    """002-A indicators: one row per seed and horizon (arrears, wealth concentration, small teams)."""
    rows = []
    f = frame.sort_values(["seed", "team", "season"])
    ever = f.groupby(["seed", "team"]).expired.cummax() > 0
    f = f.assign(ever_expired=ever)
    for season in HORIZONS:
        year = f[f.season == season]
        for seed, g in year.groupby("seed"):
            w = np.sort(g.real_wealth.to_numpy())
            pos = np.clip(w, 0, None)
            small = g[g["size"] == 0]
            gold = g[g.tier == 3]
            rows.append(dict(arm=arm, season=season, seed=seed,
                             arrears_pct=g.arrears_pct.mean(), small_arrears_pct=small.arrears_pct.mean(),
                             small_ever_expired_pct=100 * small.ever_expired.mean(),
                             small_full_schedule_pct=small.full_schedule_pct.mean(),
                             full_schedule_pct=g.full_schedule_pct.mean(),
                             gini_wealth=gini(w), top4_wealth_share=100 * pos[-4:].sum() / max(pos.sum(), 1e-9),
                             richest_real_wealth=w[-1], median_real_wealth=np.median(w),
                             investor_real=g.investor_real.mean(), investor_fine_real=g.investor_fine_real.mean(),
                             gold_investor_real=gold.investor_real.mean(),
                             gold_investor_fine_real=gold.investor_fine_real.mean()))
    return rows


def title_windows(frame, arm):
    """002-A title windows: concentration per tier and profile of the team with most titles."""
    rows = []
    info = frame[frame.season == 1].set_index(["seed", "team"])[["size", "policy"]]
    end = frame[frame.season == 100].set_index(["seed", "team"])
    champs = frame[frame.champion]
    for lo, hi in ((1, 25), (26, 50), (51, 75), (76, 100), (51, 100), (1, 100)):
        w = champs[(champs.season >= lo) & (champs.season <= hi)]
        for tier in (1, 2, 3):
            c = w[w.tier == tier].groupby(["seed", "team"]).size()
            share = c / c.groupby("seed").transform("sum")
            top = share.groupby("seed").idxmax()
            dom = info.loc[top.to_list()]
            dom_end = end.loc[top.to_list()]
            n = hi - lo + 1
            rows.append(dict(arm=arm, window=f"{lo}-{hi}", tier=TIERS[tier], seeds=len(top),
                             distinct_champions_p50=c.groupby("seed").size().median(),
                             max_share_p50=(c.groupby("seed").max() / n).median(),
                             max_share_p95=(c.groupby("seed").max() / n).quantile(.95),
                             hhi_p50=(share ** 2).groupby("seed").sum().median(),
                             dominant_small_pct=100 * (dom["size"] == 0).mean(),
                             dominant_large_pct=100 * (dom["size"] == 2).mean(),
                             **{f"dominant_{POLICIES[p]}_pct": 100 * (dom.policy == p).mean() for p in POLICIES},
                             dominant_real_wealth_100_p50=dom_end.real_wealth.median()))
    for policy, g in end.groupby("policy"):
        for tier in (1, 2, 3):
            t = g[g.tier == tier]
            rows.append(dict(arm=arm, window="patrimonio_ano100", tier=TIERS[tier], policy=POLICIES[policy],
                             teams=len(t), real_wealth_p50=t.real_wealth.median()))
    return rows


def gini(values):
    x = np.sort(np.clip(np.asarray(values, dtype=float), 0, None))
    return 0. if x.sum() == 0 else 2 * np.dot(np.arange(1, len(x) + 1), x) / (len(x) * x.sum()) - (len(x) + 1) / len(x)


def bootstrap(values, seed):
    values = np.asarray(values, dtype=float)
    rng = np.random.default_rng(seed)
    idx = rng.integers(0, len(values), (2000, len(values)))
    return np.quantile(values[idx].mean(axis=1), [.025, .975])


def segments(frame):
    yield "geral", "todas", frame
    for key, names in (("tier", TIERS), ("size", SIZES), ("policy", POLICIES)):
        for value, g in frame.groupby(key):
            yield key, names[value], g
    for (tier, size), g in frame.groupby(["tier", "size"]):
        yield "categoria_porte", f"{TIERS[tier]}/{SIZES[size]}", g
    for (tier, pol), g in frame.groupby(["tier", "policy"]):
        yield "categoria_perfil", f"{TIERS[tier]}/{POLICIES[pol]}", g


def concentration(frame, arm):
    rows = []
    for season in HORIZONS:
        year = frame[frame.season == season]
        for (seed, tier), g in year.groupby(["seed", "tier"]):
            cash = g.real_cash.to_numpy()
            top = np.sort(cash)[::-1]
            rows.append(dict(arm=arm, season=season, seed=seed, tier=tier, gini_cash=gini(cash),
                             top20_share=top[:int(np.ceil(len(top) * .2))].sum() / max(1e-12, np.clip(cash, 0, None).sum()),
                             top1_over_median=(top[0] / np.median(cash)) if np.median(cash) > 0 else np.nan))
        for seed, g in year.groupby("seed"):
            rows.append(dict(arm=arm, season=season, seed=seed, tier=0, gini_cash=gini(g.real_cash),
                             top20_share=np.sort(g.real_cash.to_numpy())[::-1][:9].sum() / max(1e-12, g.real_cash.clip(0).sum()),
                             top1_over_median=np.nan))
    return rows


def titles(frame, arm):
    rows = []
    for (first, last) in ((1, 100), (1, 50), (51, 100), (1, 25), (26, 50), (51, 75), (76, 100)):
        window = frame[(frame.season >= first) & (frame.season <= last)]
        for (seed, tier), g in window.groupby(["seed", "tier"]):
            counts = g[g.champion].groupby("team").size().to_numpy()
            n = last - first + 1
            rows.append(dict(arm=arm, window=f"{first}-{last}", seed=seed, tier=tier, seasons=n,
                             unique_champions=len(counts), top_title_share=counts.max() / n if len(counts) else 0,
                             title_hhi=np.square(counts / n).sum(), seasons_without_scoring_champion=n - counts.sum()))
    return rows


def dominant(frame, arm):
    """Teams with >=10 titles in seasons 51-100 that were in the same tier at 50 and 100."""
    rows = []
    late = frame[frame.season > 50]
    counts = late[late.champion].groupby(["seed", "team"]).size()
    mid = frame[frame.season == 50].set_index(["seed", "team"])
    end = frame[frame.season == 100].set_index(["seed", "team"])
    counts = counts.reindex(end.index, fill_value=0)
    for name, mask in {"todas": counts >= 0, "campeas_recorrentes": counts >= 10, "sem_titulo": counts == 0}.items():
        for tier in (1, 2, 3):
            keep = mask & (end.tier == tier) & (mid.tier == tier)
            d = end.real_cash[keep] - mid.real_cash[keep]
            rows.append(dict(arm=arm, cohort=name, tier=tier, teams=int(keep.sum()),
                             cash50_p50=mid.real_cash[keep].median(), cash100_p50=end.real_cash[keep].median(),
                             delta_cash_p05=d.quantile(.05), delta_cash_p50=d.median(), delta_cash_p95=d.quantile(.95),
                             wealth100_p50=end.real_wealth[keep].median(), cash_rises_pct=100 * (d > 0).mean()))
    return rows


def survival(frame, arm):
    """Small teams (and all sizes) by starting tier: cumulative outcomes up to each horizon."""
    rows = []
    for season in HORIZONS:
        g = frame[frame.season <= season]
        per = g.groupby(["seed", "team"]).agg(size=("size", "first"), start=("starting_tier", "first"),
                                              policy=("policy", "first"), expired=("expired", "sum"),
                                              silver=("reached_silver", "max"), gold=("reached_gold", "max"),
                                              last_tier=("next_tier", "last"), full=("full_schedule_pct", "last"),
                                              gps=("gps_started", "last"), cash=("real_cash", "last"),
                                              game_over=("game_over_proxy", "max"), player=("player_proxy", "max"))
        for (size, start), s in per.groupby(["size", "start"]):
            rows.append(dict(arm=arm, season=season, size=SIZES[size], starting_tier=TIERS[start], teams=len(s),
                             never_expired_pct=100 * (s.expired == 0).mean(),
                             full_schedule_at_horizon_pct=s.full.mean(), gps_at_horizon_p50=s.gps.median(),
                             reached_silver_pct=100 * s.silver.mean(), reached_gold_pct=100 * s.gold.mean(),
                             same_or_higher_tier_pct=100 * (s.last_tier >= start).mean(),
                             cash_at_horizon_p50=s.cash.median()))
        players = per[per.player]
        rows.append(dict(arm=arm, season=season, size="jogador_marcado", starting_tier="Bronze", teams=len(players),
                         never_expired_pct=100 * (players.expired == 0).mean(),
                         full_schedule_at_horizon_pct=players.full.mean(), gps_at_horizon_p50=players.gps.median(),
                         reached_silver_pct=100 * players.silver.mean(), reached_gold_pct=100 * players.gold.mean(),
                         same_or_higher_tier_pct=100 * (players.last_tier >= players.start).mean(),
                         cash_at_horizon_p50=players.cash.median(), game_over_proxy_pct=100 * players.game_over.mean()))
    return rows


def run(raw, out):
    tables = out / "tables"
    charts = out / "charts"
    tables.mkdir(parents=True, exist_ok=True)
    charts.mkdir(parents=True, exist_ok=True)
    horizon, world, flows, conc, titl, dom, surv, series, extremes, sample, promo, cumeng = ([] for _ in range(12))
    ind_a, windows = [], []
    for arm in ARMS:
        data = read_arm(arm, raw)
        sample.append(dict(arm=arm, seeds=data.seed.nunique(), first_seed=data.seed.min(), last_seed=data.seed.max(),
                           seasons=data.season.max(), team_seasons=len(data)))
        hz = data[data.season.isin(HORIZONS)]
        for season, year in hz.groupby("season"):
            for seg, value, g in segments(year):
                row = dict(arm=arm, season=season, segment=seg, value=value, team_seasons=len(g))
                for m in METRICS:
                    q = g[m].quantile([0, .05, .5, .95, 1]).to_numpy()
                    row.update({f"{m}_min": q[0], f"{m}_p05": q[1], f"{m}_p50": q[2], f"{m}_p95": q[3],
                                f"{m}_max": q[4], f"{m}_mean": g[m].mean()})
                horizon.append(row)
                means = g.groupby("seed")[list(METRICS)].mean()
                means["arm"], means["season"], means["segment"], means["value"] = arm, season, seg, value
                world.append(means.reset_index())
            for tier, g in year.groupby("tier"):
                for col in [c for c in g.columns if c.startswith("flow_")]:
                    flows.append(dict(arm=arm, season=season, tier=TIERS[tier], item=col[5:],
                                      mean_nominal=g["n" + col].mean(), p50_nominal=g["n" + col].median(),
                                      kind=("receita" if col[5:] in INCOME else "dentro_teto" if col[5:] in IN_CAP
                                            else "fora_teto" if col[5:] in OUT_CAP else "financiamento"),
                                      mean_real=g[col].mean(), p50_real=g[col].median(), p95_real=g[col].quantile(.95)))
                promo.append(dict(arm=arm, season=season, tier=TIERS[tier], promoted=int(g.promoted.sum()),
                                  demoted=int(g.demoted.sum()), seeds=g.seed.nunique()))
            for name in ("real_cash", "real_wealth", "real_profit", "debt_real", "gps_started", "engineering_real"):
                for side, ix in (("min", year[name].idxmin()), ("max", year[name].idxmax())):
                    item = year.loc[ix]
                    extremes.append(dict(arm=arm, season=season, metric=name, side=side, value=item[name],
                                         seed=item.seed, team=item.team, tier=item.tier, size=SIZES[item["size"]],
                                         policy=POLICIES[item.policy], position=item.position, real_cash=item.real_cash,
                                         gps_started=item.gps_started))
        for (season, tier), g in data.groupby(["season", "tier"]):
            series.append(dict(arm=arm, season=season, tier=tier, real_cash_p50=g.real_cash.median(),
                               real_cash_p95=g.real_cash.quantile(.95), gps_p50=g.gps_started.median(),
                               gps_mean=g.gps_started.mean(), engineering_p50=g.engineering_real.median(),
                               engineering_mean=g.engineering_real.mean(), recurring_mean=g.recurring_real.mean(),
                               insolvent_pct=g.insolvent_pct.mean(), expired_pct=g.expired_pct.mean(),
                               cap_pct_p50=g.cap_pct.median(), tech_p50=g.tech.median(),
                               real_wealth_p50=g.real_wealth.median(), full_schedule_pct=g.full_schedule_pct.mean()))
        cum = data.groupby(["seed", "team"]).agg(size=("size", "first"), start=("starting_tier", "first"),
                                                 eng=("engineering_real", "sum"), rec=("recurring_real", "sum"),
                                                 gps=("gps_started", "sum"))
        for (start, size), g in cum.groupby(["start", "size"]):
            cumeng.append(dict(arm=arm, starting_tier=TIERS[start], size=SIZES[size], teams=len(g),
                               engineering_100y_p05=g.eng.quantile(.05), engineering_100y_p50=g.eng.median(),
                               engineering_100y_p95=g.eng.quantile(.95), recurring_100y_p50=g.rec.median(),
                               gps_100y_p50=g.gps.median()))
        conc += concentration(data, arm)
        titl += titles(data, arm)
        dom += dominant(data, arm)
        surv += survival(data, arm)
        ind_a += indicators_a(data, arm)
        windows += title_windows(data, arm)
        print(f"analisado {arm}: {len(data):,} equipes-temporada", flush=True)
        del data
    world = pd.concat(world, ignore_index=True)
    paired = []
    for a, b, name in COMPARISONS:
        left = world[world.arm == a].set_index(["season", "segment", "value", "seed"])[list(METRICS)]
        right = world[world.arm == b].set_index(["season", "segment", "value", "seed"])[list(METRICS)]
        left, right = left.align(right, join="inner")
        left, right = left.sort_index(), right.sort_index()
        diff = left - right
        for (season, seg, value), d in diff.groupby(level=[0, 1, 2]):
            lv, rv = left.loc[d.index], right.loc[d.index]
            for m in METRICS:
                v = d[m].to_numpy()
                lo, hi = bootstrap(v, BOOT_SEED + season)
                paired.append(dict(comparison=name, season=season, segment=seg, value=value, metric=m,
                                   seeds=len(v), mean_diff=v.mean(), lo95=lo, hi95=hi, p05=np.quantile(v, .05),
                                   p50=np.median(v), p95=np.quantile(v, .95), min=v.min(), max=v.max(),
                                   seed_min=int(d[m].idxmin()[3]), seed_max=int(d[m].idxmax()[3]),
                                   positive_seeds_pct=100 * (v > 0).mean(),
                                   control_mean=rv[m].mean(), treated_mean=lv[m].mean()))
    ind_df = pd.DataFrame(ind_a)
    cols_a = [c for c in ind_df.columns if c not in ("arm", "season", "seed")]
    paired_a = []
    for a, b, name in COMPARISONS:
        left = ind_df[ind_df.arm == a].set_index(["season", "seed"])[cols_a]
        right = ind_df[ind_df.arm == b].set_index(["season", "seed"])[cols_a]
        left, right = left.align(right, join="inner")
        for season, d in (left - right).groupby(level=0):
            for c in cols_a:
                v = d[c].dropna().to_numpy()
                if not len(v):
                    continue
                lo, hi = bootstrap(v, BOOT_SEED + season)
                paired_a.append(dict(comparison=name, season=season, metric=c, seeds=len(v), mean_diff=v.mean(),
                                     lo95=lo, hi95=hi, p05=np.quantile(v, .05), p50=np.median(v),
                                     p95=np.quantile(v, .95), control_p50=right[c].xs(season).median(),
                                     treated_p50=left[c].xs(season).median()))
    conc_df = pd.DataFrame(conc)
    titl_df = pd.DataFrame(titl)
    paired_struct = []
    for a, b, name in COMPARISONS:
        for frame, keys, cols in ((conc_df, ["season", "tier", "seed"], ["gini_cash", "top20_share", "top1_over_median"]),
                                  (titl_df, ["window", "tier", "seed"], ["unique_champions", "top_title_share", "title_hhi"])):
            left = frame[frame.arm == a].set_index(keys)[cols]
            right = frame[frame.arm == b].set_index(keys)[cols]
            left, right = left.align(right, join="inner")
            diff = left - right
            for group, d in diff.groupby(level=[0, 1]):
                for c in cols:
                    v = d[c].dropna().to_numpy()
                    if not len(v):
                        continue
                    lo, hi = bootstrap(v, BOOT_SEED)
                    paired_struct.append(dict(comparison=name, horizon=group[0], tier=group[1], metric=c, seeds=len(v),
                                              mean_diff=v.mean(), lo95=lo, hi95=hi, p05=np.quantile(v, .05),
                                              p50=np.median(v), p95=np.quantile(v, .95),
                                              control_p50=right[c].xs(group, level=[0, 1]).median(),
                                              treated_p50=left[c].xs(group, level=[0, 1]).median()))
    out_tables = {
        "amostra": sample, "horizontes": horizon, "diferencas_pareadas": paired,
        "concentracao_pareada": paired_struct, "fluxos": flows, "concentracao_riqueza": conc,
        "concentracao_titulos": titl, "dominantes": dom, "sobrevivencia": surv, "series": series,
        "extremos": extremes, "promocoes": promo, "engenharia_acumulada": cumeng,
        "indicadores_a": ind_a, "indicadores_a_pareados": paired_a, "titulos_janelas": windows,
    }
    for name, rows in out_tables.items():
        pd.DataFrame(rows).to_csv(tables / f"{name}.csv", index=False, float_format="%.6f")
    world.to_csv(tables / "mundos_por_semente.csv.gz", index=False, float_format="%.6f")
    plot(tables, charts)


def plot(tables, charts):
    plt.rcParams.update({"font.family": "DejaVu Sans", "axes.spines.top": False, "axes.spines.right": False,
                         "axes.grid": True, "grid.alpha": .18, "figure.dpi": 130})
    colors = {"principal": "#8a8a8a", "controle_indexado": "#2a6f97", "progressao_categoria": "#c8553d"}
    series = pd.read_csv(tables / "series.csv")
    keys = [("real_cash_p50", "Caixa real mediano (US$ mi)"), ("gps_mean", "GPs disputados, média (de 24)"),
            ("engineering_mean", "Engenharia real, média (US$ mi/ano)"), ("expired_pct", "Atraso >90 dias no ano (%)")]
    fig, axes = plt.subplots(len(keys), 3, figsize=(13, 12), layout="constrained", sharex=True)
    for col, tier in enumerate((1, 2, 3)):
        for row, (key, title) in enumerate(keys):
            ax = axes[row, col]
            for arm in ARMS:
                g = series[(series.arm == arm) & (series.tier == tier)]
                ax.plot(g.season, g[key], color=colors[arm], lw=1.4, label=LABEL[arm])
            ax.set_title(f"{TIERS[tier]} · {title}", fontsize=9)
    axes[0, 0].legend(fontsize=7)
    for ax in axes[-1]:
        ax.set_xlabel("Temporada")
    fig.savefig(charts / "series_por_categoria.png", dpi=150)
    plt.close(fig)

    paired = pd.read_csv(tables / "diferencas_pareadas.csv")
    sel = paired[(paired.comparison == "efeito_isolado_D") & (paired.segment == "tier")]
    metrics = ["real_cash", "engineering_real", "gps_started", "insolvent_pct", "expired_pct", "real_wealth"]
    fig, axes = plt.subplots(2, 3, figsize=(13, 7), layout="constrained")
    for ax, m in zip(axes.flat, metrics):
        for i, tier in enumerate(TIERS.values()):
            g = sel[(sel.metric == m) & (sel.value == tier)].sort_values("season")
            x = np.arange(len(g)) + (i - 1) * .22
            ax.errorbar(x, g.mean_diff, yerr=[g.mean_diff - g.lo95, g.hi95 - g.mean_diff], fmt="o", ms=3.5,
                        capsize=2, label=tier, color=["#925c2b", "#577286", "#9b710c"][i])
            ax.set_xticks(np.arange(len(g)), g.season)
        ax.axhline(0, color="#333", lw=.8)
        ax.set_title(METRICS[m], fontsize=9)
        ax.set_xlabel("Temporada")
    axes[0, 0].legend(fontsize=8, title="E − controle, IC95%")
    fig.savefig(charts / "efeito_pareado.png", dpi=150)
    plt.close(fig)

    flows = pd.read_csv(tables / "fluxos.csv")
    year = flows[(flows.season == 30) & flows.kind.isin(["dentro_teto", "fora_teto"])]
    items = ["marketing", "logistics", "fuel", "tyres", "development", "fabrication", "materials", "testing",
             "engineering_wages", "fabrication_wages", "race_staff_wages", "driver_wages", "maintenance", "construction"]
    fig, axes = plt.subplots(1, 3, figsize=(14, 5), layout="constrained", sharey=True)
    for ax, tier in zip(axes, TIERS.values()):
        y = np.arange(len(items))
        for k, arm in enumerate(["controle_indexado", "progressao_categoria"]):
            g = year[(year.arm == arm) & (year.tier == tier)].set_index("item").reindex(items)
            ax.barh(y + (k - .5) * .38, g.mean_real, height=.38, color=colors[arm], label=LABEL[arm])
        ax.set_yticks(y, items)
        ax.invert_yaxis()
        ax.set_title(f"{tier} · ano 30, média real (US$ mi)", fontsize=9)
    axes[0].legend(fontsize=8)
    fig.savefig(charts / "despesas_ano30.png", dpi=150)
    plt.close(fig)

    conc = pd.read_csv(tables / "concentracao_riqueza.csv")
    fig, axes = plt.subplots(1, 3, figsize=(13, 4), layout="constrained", sharey=True)
    for ax, tier in zip(axes, (1, 2, 3)):
        for arm in ARMS:
            g = conc[(conc.arm == arm) & (conc.tier == tier)].groupby("season").gini_cash.median()
            ax.plot(g.index, g, marker="o", color=colors[arm], label=LABEL[arm])
        ax.set(title=f"{TIERS[tier]} · Gini do caixa real por grid (mediana)", xlabel="Temporada", ylim=(0, 1))
    axes[0].legend(fontsize=8)
    fig.savefig(charts / "concentracao.png", dpi=150)
    plt.close(fig)

    win = pd.read_csv(tables / "titulos_janelas.csv")
    win = win[win.window.isin(["1-25", "26-50", "51-75", "76-100"])]
    fig, axes = plt.subplots(1, 3, figsize=(13, 4), layout="constrained", sharey=True)
    for ax, tier in zip(axes, TIERS.values()):
        for arm in ARMS:
            g = win[(win.arm == arm) & (win.tier == tier)]
            ax.plot(g.window, g.max_share_p50, marker="o", color=colors[arm], label=LABEL[arm])
        ax.set(title=f"{tier} · fatia da maior campeã por janela (mediana)", xlabel="Temporadas", ylim=(0, 1))
    axes[0].legend(fontsize=8)
    fig.savefig(charts / "titulos_janelas.png", dpi=150)
    plt.close(fig)

    ind = pd.read_csv(tables / "indicadores_a.csv")
    keys = [("investor_real", "Aporte de investidor real, média por equipe (US$ mi)"),
            ("investor_fine_real", "Multa de investidor real, média por equipe (US$ mi)"),
            ("small_arrears_pct", "Pequenas com obrigações vencidas (%)")]
    fig, axes = plt.subplots(1, 3, figsize=(13, 4), layout="constrained")
    for ax, (key, title) in zip(axes, keys):
        for arm in ARMS:
            g = ind[ind.arm == arm].groupby("season")[key].median()
            ax.plot(g.index, g, marker="o", color=colors[arm], label=LABEL[arm])
        ax.set(title=title, xlabel="Temporada")
        ax.title.set_fontsize(9)
    axes[0].legend(fontsize=8)
    fig.savefig(charts / "investidores_obrigacoes.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--raw", type=Path, default=HERE / "results" / "raw")
    parser.add_argument("--out", type=Path, default=HERE / "results")
    args = parser.parse_args()
    run(args.raw, args.out)
