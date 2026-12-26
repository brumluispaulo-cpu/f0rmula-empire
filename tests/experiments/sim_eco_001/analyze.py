"""Summarize team-year ledgers and pair scenarios by world, with a cluster bootstrap."""
from pathlib import Path
import argparse

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

from simulate import INCOME, IN_CAP, OUT_CAP, M, SCENARIOS

HORIZONS=[1,5,10,20,30,50,100]
TIERS={1:"Bronze",2:"Silver",3:"Gold"}
CASH=["cash","real_cash","wealth","real_wealth","profit","real_profit","debt","arrears"]
SOURCE_SEED=530001
BOOT_SEED=530900
METRICS=["real_cash","real_profit","real_wealth","cap_pct","insolvent_pct","expired_pct",
         "blocked_gps","promotion_pct","tyre_pct","investor_real","sponsor_real","debt_real",
         "full_schedule_pct","broke_today_pct","facilities","part_repair_cost","emergency_cost"]

def percentile(series):
    return series.quantile([0,.05,.25,.5,.75,.95,1]).to_numpy()

def gini(values):
    # Negative net wealth shocks are reported separately. Use nonnegative cash for Gini.
    x=np.sort(np.asarray(values))
    return 0. if x.sum()==0 else 2*np.dot(np.arange(1,len(x)+1),x)/(len(x)*x.sum())-(len(x)+1)/len(x)

def augment(data):
    data["insolvent_pct"]=100*(data.insolvencies>0)
    data["expired_pct"]=100*(data.expired>0)
    data["promotion_pct"]=100*data.promoted
    data["tyre_pct"]=100*data.tyres/data.cap
    data["tyre_all_pct"]=100*(data.tyres+data.track_test_tyres)/data.cap
    data["investor_real"]=data.investor/data.cpi/M
    data["sponsor_real"]=(data.sponsor_sign+data.sponsor_gp+data.sponsor_end)/data.cpi/M
    data["debt_real"]=data.debt/data.cpi/M
    data["full_schedule_pct"]=100*(data.blocked_gps==0)
    data["broke_today_pct"]=100*(data.arrears>0)
    data["part_repair_cost"]=data.repair/data.cpi/M
    data["emergency_cost"]=data.emergency/data.cpi/M
    for column in CASH:
        data[column]/=M
    return data

def summarize(group,scenario,year,label,key):
    n=len(group)
    row=dict(scenario=scenario,season=year,segment=label,value=key,teams=n)
    for k in CASH+["cap_pct","facilities","wins","points","blocked_gps","tyre_pct","tyre_all_pct"]:
        for stat,v in zip(["min","p05","p25","p50","p75","p95","max"],percentile(group[k])):
            row[k+"_"+stat]=v
    for k in ["profit","real_profit","expense_in","expense_out","income","cash"]:
        row[k+"_mean"]=group[k].mean()/(M if k in ("expense_in","expense_out","income") else 1)
    for k in ("insolvent_pct","expired_pct","broke_today_pct","full_schedule_pct"):
        row[k]=group[k].mean()
    for k in ("recovered","recovery_days","promoted","demoted","eligible","blocked_facility","blocked_reserve",
              "tyres_bought","tyres_used","tyres_reused","blocked_gps","repairs","emergencies","accidents","failures",
              "used_bought","staff_hired","heated_market"):
        row[k]=group[k].sum()
    row["recovery_mean_days"]=group.recovery_days.sum()/max(1,group.recovered.sum())
    row["wealth_negative_pct"]=100*(group.wealth<0).mean()
    row["reached_silver_pct"]=100*group.reached_silver.mean()
    row["reached_gold_pct"]=100*group.reached_gold.mean()
    row["proxy_game_over_pct"]=100*group.game_over_proxy.mean()
    row["winning_teams_pct"]=100*(group.wins>0).mean()
    row["zero_points_pct"]=100*(group.points==0).mean()
    return row

def bootstrap(a,seed):
    values=np.asarray(a,dtype=float)
    if not len(values):
        return [np.nan,np.nan,np.nan]
    rng=np.random.default_rng(seed)
    resample=rng.integers(0,len(values),(2000,len(values)))
    return [values.mean(),*np.quantile(values[resample].mean(axis=1),[.025,.975])]

def report_tables(result,partial=False):
    output=result/"tables"
    output.mkdir(exist_ok=True)
    summary,flows,paired,concentration,lifecycle,cohorts,extremes,counts,annual_world,promotion,features,annual_cases,recovery,both,prolonged,investors,rank_limits = ([] for _ in range(17))
    base=None
    raw=result/"raw"
    for path in sorted(raw.glob("*.csv.gz"),key=lambda p:(p.name!="principal.csv.gz",p.name)):
        scenario=path.name.split(".")[0]
        if partial and scenario not in {"principal","anterior","sem_corte","sem_redutor","crise"}:
            continue
        data=augment(pd.read_csv(path,low_memory=False))
        years=int(data.season.max())
        runs=int(data.seed.nunique())
        counts.append(dict(scenario=scenario,seeds=runs,years=years,team_seasons=len(data),
                           race_events=runs*years*72,
                           first_seed=int(data.seed.min()),last_seed=int(data.seed.max())))
        world_metrics=data.groupby(["season","seed"])[METRICS].mean()
        for (yr,tier), annual in data.groupby(["season","tier"]):
            annual_cases.append(dict(scenario=scenario,season=yr,tier=tier,team_years=len(annual),
                cash_real_median=annual.real_cash.median(),cash_real_p95=annual.real_cash.quantile(.95),
                real_profit_median=annual.real_profit.median(),insolvent_pct=annual.insolvent_pct.mean(),
                expired_pct=annual.expired_pct.mean(),blocked_gps_median=annual.blocked_gps.median(),
                loans_real_mean=(annual.loan_in/annual.cpi/M).mean(),
                recovery_days_mean=annual.recovery_days.sum()/max(1,annual.recovered.sum()),
                promoted=annual.promoted.sum(),full_schedule_pct=annual.full_schedule_pct.mean(),
                tyre_pct_median=annual.tyre_pct.median(),facilities_p50=annual.facilities.median()))
        for (yr,tier),grid in data.groupby(["season","tier"]):
            leaders=grid[grid.position==1]
            rank_limits.append(dict(scenario=scenario,season=yr,tier=tier,grids=len(leaders),
                leaders_zero_points=(leaders.points==0).sum(),promotion_zero_points=grid.loc[grid.points==0,"promoted"].sum(),
                teams_zero_points=(grid.points==0).sum()))
        for (tier,discount),g in data.groupby(["tier","investor_reducer_pct"]):
            investors.append(dict(scenario=scenario,tier=tier,retained_pct=discount,observations=len(g),
                investor_real_median=g.investor_real.median(),investor_real_sum=g.investor_real.sum()))
        for tier,g in data.groupby("tier"):
            retr=g.loc[g.recovered>0,"recovery_max"]
            recovery.append(dict(scenario=scenario,tier=tier,episodes_started=g.insolvencies.sum(),
                episodes_expired=g.expired.sum(),episodes_recovered=g.recovered.sum(),
                events_per_100_team_years=100*g.insolvencies.sum()/len(g),
                duration_mean=g.recovery_days.sum()/max(1,g.recovered.sum()),
                team_year_max_p05=retr.quantile(.05),team_year_max_p50=retr.quantile(.5),
                team_year_max_p95=retr.quantile(.95),duration_max=g.recovery_max.max(),
                debt_draws=(g.loan_in>0).sum(),debt_exit_years=(g.debt==0).sum(),
                average_debt_real=g.debt_real.mean(),bad_end_pct=g.broke_today_pct.mean()))
        if scenario in ("principal","anterior"):
            for yr in HORIZONS:
                g=data.loc[(data.season==yr)&(data.starting_tier==1)]
                if g.empty:
                    continue
                for size,rows in g.groupby("size"):
                    both.append(dict(scenario=scenario,season=yr,size=size,teams=len(rows),
                        ever_silver=int(rows.reached_silver.sum()),ever_gold=int((rows.reached_silver&rows.reached_gold).sum()),
                        bronze_at_end=int((rows.next_tier==1).sum()),game_over_proxy=int(rows.game_over_proxy.sum()),
                        max_cash=rows.real_cash.max(),median_cash=rows.real_cash.median()))
            for start,rows in data.groupby("starting_tier"):
                tenure=rows.groupby(["seed","team"]).tenure.max()
                prolonged.append(dict(scenario=scenario,starting_tier=start,team_trajectories=len(tenure),
                    longest_run_p50=tenure.median(),longest_run_p95=tenure.quantile(.95),
                    longest_run_max=tenure.max(),stayed_30_plus=(tenure>=30).sum(),stayed_50_plus=(tenure>=50).sum(),
                    stayed_100=(tenure>=100).sum()))
        if scenario=="principal":
            base=world_metrics.copy()
        if scenario!="principal" and base is not None:
            for year in HORIZONS:
                if year not in world_metrics.index.get_level_values(0):
                    continue
                d=(world_metrics.loc[year]-base.loc[year]).dropna()
                for metric in METRICS:
                    estimate,low,high=bootstrap(d[metric],BOOT_SEED+year)
                    paired.append(dict(scenario=scenario,season=year,metric=metric,matched_seeds=len(d),
                                       difference=estimate,lo95=low,hi95=high))
        if scenario=="principal":
            all_years=data
            counts_with_title=all_years[(all_years.position==1)&(all_years.points>0)].groupby(["seed","tier","team"]).size()
            for (seed,tier),group in counts_with_title.groupby(level=[0,1]):
                gs=group.to_numpy()
                concentration.append(dict(scenario=scenario,seed=seed,tier=tier,season=years,
                                          unique_champions=len(gs),top_title_share=gs.max()/years,
                                          title_hhi=np.square(gs/years).sum()))
            for (tier,siz,pol), group in all_years.groupby(["tier","size","policy"],sort=True):
                lifecycle.append(dict(segment="categoria_porte_politica",tier=tier,size=siz,policy=pol,n=len(group),
                    win_pct=100*(group.wins>0).mean(),title_pct=100*(group.position==1).mean(),
                    insolvency_pct=group.insolvent_pct.mean(),expired_pct=group.expired_pct.mean(),
                    full_schedule_pct=group.full_schedule_pct.mean(),cash_p50=group.real_cash.median(),
                    profit_p50=group.real_profit.median(),capital_p50=group.real_wealth.median(),
                    promotions=group.promoted.sum(),cap_p50=group.cap_pct.median(),blocked_gps=group.blocked_gps.median()))
            for ye,group in data.groupby("season"):
                for tier, g in group.groupby("tier"):
                    def wealth_shares(frame):
                        v=frame.real_cash
                        return pd.Series({"gini_cash":gini(v),
                            "top20_cash_share":v.nlargest(int(np.ceil(len(v)*.2))).sum()/max(1e-12,v.sum())})
                    if ye in HORIZONS:
                        for seed, h in g.groupby("seed"):
                            shares=wealth_shares(h)
                            concentration.append(dict(scenario=scenario,seed=seed,tier=tier,season=ye,**shares))
                    if ye in HORIZONS:
                        promotion.append(dict(season=ye,tier=tier,seeds=runs,promotions=g.promoted.sum(),eligible=g.eligible.sum(),
                            blocked_reserve=g.blocked_reserve.sum(),blocked_facility=g.blocked_facility.sum()))
                    annual_world.append(dict(season=ye,tier=tier,cash=g.real_cash.median(),profit=g.real_profit.median(),
                        cap=g.cap_pct.median(),insolvency=g.insolvent_pct.mean(),full=g.full_schedule_pct.mean(),
                        wealth=g.real_wealth.median(),promotions=g.promoted.sum(),cash_p95=g.real_cash.quantile(.95),
                        tyre_pct=g.tyre_pct.median(),tyre_all_pct=g.tyre_all_pct.median(),blocked_gps=g.blocked_gps.median()))
            final=data[data.season==years].set_index(["seed","team"])
            mid=data[data.season==50].set_index(["seed","team"])
            if years>=100:
                late=data[data.season>50]
                champions=late[(late.position==1)&(late.points>0)].groupby(["seed","team"]).size().reindex(final.index,fill_value=0)
                for name,mask in {"all":champions>=0,"repeat_champion":champions>=10,"no_title":champions==0}.items():
                    for cat in range(1,4):
                        keep=mask&(final.tier==cat)&(mid.tier==cat)
                        n=int(keep.sum())
                        f,m=final[keep],mid[keep]
                        delta=f.real_cash-m.real_cash
                        cohorts.append(dict(cohort=name,tier=cat,teams=n,cash50=m.real_cash.median(),cash100=f.real_cash.median(),
                            wealth50=m.real_wealth.median(),wealth100=f.real_wealth.median(),delta_cash_median=delta.median(),
                            delta_cash_p95=delta.quantile(.95),cash_rises_pct=100*(delta>0).mean(),profit100=f.real_profit.median()))
            for yr in HORIZONS:
                g=data[data.season<=yr]
                if not len(g):
                    continue
                for (start,siz,pol),chunk in g.groupby(["starting_tier","size","policy"]):
                    per=chunk.groupby(["seed","team"]).agg(expired=("expired","sum"),insolvent=("insolvencies","sum"),
                        reached_silver=("reached_silver","max"),reached_gold=("reached_gold","max"),
                        last_cash=("real_cash","last"),last_level=("facilities","last"),blocked=("blocked_gps","sum"),
                        last_tier=("next_tier","last"),game_over=("game_over_proxy","max"),longest_tenure=("tenure","max"))
                    features.append(dict(season=yr,starting_tier=start,size=siz,policy=pol,teams=len(per),
                        ever_expired_pct=100*(per.expired>0).mean(),ever_insolvent_pct=100*(per.insolvent>0).mean(),
                        ever_silver_pct=100*per.reached_silver.mean(),ever_gold_pct=100*per.reached_gold.mean(),
                        last_cash_median=per.last_cash.median(),last_level_median=per.last_level.median(),
                        mean_missed_per_team_year=per.blocked.mean()/yr,longest_tenure_median=per.longest_tenure.median(),
                        active_in_initial_pct=100*(per.last_tier==start).mean(),game_over_pct=100*per.game_over.mean()))
        relevant=data[data.season.isin(HORIZONS)]
        for year,group in relevant.groupby("season",sort=True):
            summary.append(summarize(group,scenario,year,"geral","42"))
            for tier,g in group.groupby("tier"):
                summary.append(summarize(g,scenario,year,"categoria",TIERS[tier]))
                for direction,cols in [("receita",INCOME),("dentro_teto",IN_CAP),("fora_teto",OUT_CAP),
                                       ("financiamento",("loan_in","principal_paid"))]:
                    real=g[list(cols)].div(g.cpi,axis=0)/M
                    nominal=g[list(cols)]/M
                    for item in cols:
                        flows.append(dict(scenario=scenario,season=year,tier=tier,direction=direction,item=item,
                            mean_real=real[item].mean(),median_real=real[item].median(),p95_real=real[item].quantile(.95),
                            mean_nominal=nominal[item].mean(),total_nominal=nominal[item].sum()))
            if scenario=="principal":
                for k in ("size","policy","player_proxy","position"):
                    strata=group
                    if k=="position":
                        strata=group.assign(position=np.select([group.position==1,group.position<=3,
                                      group.position>=group.tier.map({1:13,2:11,3:9})],
                                      ["campeã","pódio","último quartil"],default="meio"))
                    for key,g in strata.groupby(k):
                        summary.append(summarize(g,scenario,year,k,key))
                for name in ["real_cash","real_profit","real_wealth","debt","arrears","blocked_gps"]:
                    for side, ix in [("min",group[name].idxmin()),("max",group[name].idxmax())]:
                        item=group.loc[ix]
                        extremes.append(dict(season=year,metric=name,side=side,value=item[name],
                            seed=item.seed,team=item.team,tier=item.tier,size=item["size"],policy=item.policy,
                            position=item.position,cash=item.real_cash,blocked_gps=item.blocked_gps))
        del data
        print(f"Analisado {scenario}: {runs} sementes × {years} épocas",flush=True)
    tables={"horizontes":summary,"fluxos":flows,"sensibilidade_pareada":paired,"concentracao":concentration,
            "porte_perfil":lifecycle,"campeas_pareadas":cohorts,"extremos":extremes,"amostra":counts,
            "series_principal":annual_world,"promocoes":promotion,"trajetorias_por_perfil":features,
            "series_cenarios":annual_cases,"recuperacao":recovery,"bronze_ate_gold":both,"permanencia":prolonged,"faixas_investidores":investors,"atividade_classificacao":rank_limits}
    for name,records in tables.items():
        pd.DataFrame.from_records(records).to_csv(output/(name+".csv"),index=False,float_format="%.6f")
    plot(result)

def plot(result):
    output=result/"charts"
    output.mkdir(exist_ok=True)
    data=pd.read_csv(result/"tables/series_principal.csv")
    if data.empty:
        return
    colors={1:"#925c2b",2:"#577286",3:"#9b710c"}
    style={"font.family":"DejaVu Sans","axes.spines.top":False,"axes.spines.right":False,
           "axes.grid":True,"grid.alpha":.18,"figure.dpi":130}
    plt.rcParams.update(style)
    fig,axes=plt.subplots(2,2,figsize=(11,7),layout="constrained")
    for tier,g in data.groupby("tier"):
        color=colors[tier]
        label=TIERS[tier]
        for ax,key,title,unit in zip(axes.flat,["cash","cap","insolvency","full"],
            ["Caixa mediano em dólares da estreia","Uso mediano do teto","Início de insolvência durante o ano",
             "Equipes que largaram em todos os GPs"],["US$ milhões","% do teto","% de equipes","% de equipes"]):
            ax.plot(g.season,g[key],color=color,label=label,lw=1.75)
            ax.set(title=title,ylabel=unit,xlabel="Temporada")
            if key=="cash":
                ax.plot(g.season,g.cash_p95,color=color,alpha=.45,lw=1,ls="--")
    axes[0,0].legend(ncol=3,fontsize=8,title="Tracejado = P95")
    fig.savefig(output/"longitudinal.png",dpi=150)
    plt.close(fig)
    fig,axes=plt.subplots(1,2,figsize=(11,4),layout="constrained")
    for tier,g in data.groupby("tier"):
        axes[0].plot(g.season,g.tyre_pct,color=colors[tier],label=TIERS[tier])
        axes[1].plot(g.season,g.promotions,color=colors[tier],label=TIERS[tier],alpha=.9)
    axes[0].axhline(8,color="#222",ls="--",lw=1,label="Referência histórica de 8%")
    axes[0].set(title="Compras de pneus de GP",ylabel="% do teto, mediana",xlabel="Temporada",ylim=(0,9))
    axes[1].set(title="Promoções por categoria de origem",ylabel="Equipes promovidas",xlabel="Temporada")
    for ax in axes:
        ax.legend(fontsize=8)
    fig.savefig(output/"pneus_promocao.png",dpi=150)
    plt.close(fig)
    concentration=pd.read_csv(result/"tables/concentracao.csv")
    fig,axes=plt.subplots(1,2,figsize=(11,4),layout="constrained")
    for tier,g in data.groupby("tier"):
        axes[0].plot(g.season,g.wealth,label=TIERS[tier],color=colors[tier])
        by_year=concentration[concentration.tier.eq(tier)].groupby("season").gini_cash.median()
        axes[1].plot(by_year.index,by_year,marker="o",label=TIERS[tier],color=colors[tier])
    axes[0].set(title="Patrimônio real mediano",xlabel="Temporada",ylabel="US$ milhões da estreia")
    axes[1].set(title="Gini do caixa por grid",xlabel="Temporada",ylabel="Gini mediano",ylim=(0,1))
    for ax in axes:
        ax.legend(fontsize=8)
    fig.savefig(output/"patrimonio_concentracao.png",dpi=150)
    plt.close(fig)
    sensitivity_path=result/"tables/sensibilidade_pareada.csv"
    if sensitivity_path.stat().st_size<5:
        return
    sens=pd.read_csv(sensitivity_path)
    requested=["anterior","sem_corte","sem_redutor","patrocinio_anterior","crise","marketing_max","desgaste",
               "receita_indexada","renovacao_menor","sem_credito","pneus_sem_reuso"]
    selected=sens[(sens.season==30)&sens.scenario.isin(requested)]
    if selected.empty:
        return
    fig,axes=plt.subplots(1,2,figsize=(12,5),layout="constrained")
    for ax,metric,title in zip(axes,("real_cash","insolvent_pct"),("Caixa real, US$ milhões","Insolvência, pontos percentuais")):
        subset=selected[selected.metric==metric].set_index("scenario").reindex(requested).dropna(subset=["difference"])
        y=np.arange(len(subset))
        ax.errorbar(subset.difference,y,xerr=[subset.difference-subset.lo95,subset.hi95-subset.difference],
                    fmt="o",color="#174e66",capsize=3)
        ax.axvline(0,lw=1,color="#333")
        ax.set_yticks(y,subset.index.str.replace("_"," "))
        ax.invert_yaxis()
        ax.set_title(title)
    fig.savefig(output/"sensibilidade.png",dpi=150)
    plt.close(fig)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--results",type=Path,default=Path("results"))
    parser.add_argument("--partial",action="store_true")
    args=parser.parse_args()
    report_tables(args.results,args.partial)
