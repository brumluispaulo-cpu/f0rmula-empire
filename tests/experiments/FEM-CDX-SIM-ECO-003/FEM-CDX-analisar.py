"""Análise por mundo. Espelha métricas do PR 95, adicionando perfis e contratos."""
from pathlib import Path
import numpy as np
import pandas as pd
import sys
from fem_cdx import INCOME,IN_CAP,OUT_CAP

years=[1,2,3,4,5,10,20,30,50,100]
windows=[(1,25),(26,50),(51,75),(76,100),(51,100),(1,100)]
tiers=['Bronze','Silver','Gold']
policies=['Conservadora','Equilibrada','Agressiva','Ineficiente']
out=Path('tabelas')
out.mkdir(exist_ok=True)
N=5376
M=1e8

def gini(x):
    a=np.sort(x.to_numpy().clip(0))
    return (2*np.arange(1,len(a)+1)-len(a)-1)@a/(len(a)*a.sum()) if a.sum() else 0.

def summarize(d,arm,y,ever,late,invested):
    small=d['size']==0
    bronze=d.starting_tier==1
    masks={'Todas':d.seed>0,'Pequenas':small,'Bronze inicial':bronze,'Bronze inicial pequenas':bronze&small}
    for j,k in enumerate(tiers,1):
        masks[k]=d.tier==j
        masks[k+' pequenas']=small&(d.tier==j)
    for j,k in enumerate(policies):
        masks[k]=d.policy==j
    d['engineering']=d[['development','testing','fabrication','materials']].sum(axis=1)
    d['expense']=d.expense_in+d.expense_out
    d['payroll']=d.engineering_wages+d.race_staff_wages+d.fabrication_wages+d.driver_wages+d.other_staff_wages
    d['opening']=d.get('opening_equity',d.get('opening_endowment',0))
    metrics={}
    for k in ('cash','wealth','profit','income','expense','debt','arrears','expense_in','expense_out',
              'payroll','engineering','opening','open_cash',*INCOME,*IN_CAP,*OUT_CAP):
        metrics[k+'_nominal']=d[k]/M
        metrics[k+'_real']=d[k]/M/d.cpi
    for k in ('tech','tech_gain','driver_speed','driver_age','staff_age','engineer','staff_contract','driver_contract',
              'cap_pct','points','position','wins','staff_hired','running_cars','blocked_facility','blocked_reserve'):
        if k in d:
            metrics[k]=d[k]
    if 'driver_salary' in d:
        metrics['driver_salary_real']=d.driver_salary/d.cpi/M
    metrics.update(gps_started=24-d.blocked_gps, full_schedule_pct=100*(d.blocked_gps==0),
        insolvent_pct=100*(d.insolvencies>0),insolvent_acc_pct=100*(ever>0),insolvencies_acc=ever,
        expired_pct=100*(d.expired>0),expired_acc_pct=100*(late>0),never_expired_pct=100*(late==0),
        arrears_pct=100*(d.arrears>0),career_end_acc_pct=100*d.game_over_proxy.where(d.player_proxy).astype(float),
        promoted_pct=100*d.promoted,demoted_pct=100*d.demoted,reached_gold_pct=100*d.reached_gold,
        reached_silver_pct=100*d.reached_silver,engineering_acc_real=invested,engineering_cap_pct=100*d.engineering/d.cap,
        investor_share_pct=100*d.investor/d.income.replace(0,np.nan),
        investor_approval_pct=d.investor_reducer_pct.where(d.investor_reducer_pct>0))
    if y==1:
        metrics['discount_real']=d.investor*(100/d.investor_reducer_pct-1)/M
    values=pd.DataFrame(metrics)
    for k,mask in masks.items():
        group=values[mask].groupby(d.seed[mask])
        v=group.mean()
        for name in ['cash','wealth']:
            v['gini_'+name]=group[name+'_real'].agg(gini)
        yield v.assign(arm=arm,group=k,season=y).reset_index()

def collect(arm,path):
    wins=np.zeros(N,int)
    ever=wins.copy()
    late=wins.copy()
    invested=np.zeros(N)
    champions=[]
    horizons=[]
    for y,d in enumerate(pd.read_csv(path,chunksize=N),1):
        d=d.reset_index(drop=True)
        assert (d.season==y).all() and (d.team==np.tile(np.arange(42),128)).all()
        assert (d.seed==np.repeat(np.arange(530001,530129),42)).all()
        winners=d.loc[d.championships>wins,['seed','tier','team','season','policy']]
        assert len(winners)==384 and not winners.duplicated(['seed','tier']).any()
        champions.append(winners)
        wins=d.championships.to_numpy()
        ever=ever+d.insolvencies.to_numpy()
        late=late+d.expired.to_numpy()
        invested=invested+d[['development','testing','fabrication','materials']].sum(axis=1).to_numpy()/d.cpi.to_numpy()/M
        if y in years:
            horizons.extend(summarize(d,arm,y,ever,late,invested))
    assert y==100
    titles=pd.concat(champions)
    rows=[]
    for a,b in windows:
        block=titles[titles.season.between(a,b)]
        counts=block.groupby(['seed','tier','team','policy']).size().rename('wins').reset_index()
        counts['share']=counts.wins/(b-a+1)
        counts['square']=counts.share**2
        group=counts.groupby(['seed','tier'])
        counts['dominant']=counts.wins==group.wins.transform('max')
        v=group.agg(hhi=('square','sum'),distinct_champions=('team','size'),top_share_pct=('share','max'))
        v.top_share_pct*=100
        for j,k in enumerate(policies):
            v[k]=100*counts[counts.policy==j].groupby(['seed','tier']).share.sum().reindex(v.index,fill_value=0)
        v['inefficient_dominant_pct']=100*counts[counts.dominant].groupby(['seed','tier']).policy.agg(lambda x:(x==3).mean())
        v['inefficient_title_pct']=v.Ineficiente
        rows.append(v.reset_index().assign(arm=arm,start=a,end=b,group=lambda x:x.tier.map(dict(enumerate(tiers,1)))).drop(columns='tier'))
    for label,frames in [('anos',horizons),('titulos',rows)]:
        pd.concat(frames).to_csv(out/f'FEM-CDX-{arm}-{label}.csv.gz',index=False)
    print('OK',arm,flush=True)

def compare(kind,keys):
    frames={}
    for p in sorted(out.glob(f'FEM-CDX-*-{kind}.csv.gz')):
        d=pd.read_csv(p)
        frames[d.arm.iloc[0]]=d.drop(columns='arm').set_index(keys+['seed']).sort_index()
    pairs=[('S1','C0'),('S2','S1'),('S3','S2'),('S4','S3'),('S4','C0')]
    pairs.extend((a,b) for a in ('S3','S4') for b in ['F','G1','G2','G3','D'] if b in frames)
    for a,b in pairs:
        frames[a+'-'+b]=frames[a]-frames[b]
    rows=[]
    for k,frame in frames.items():
        g=frame.groupby(level=keys)
        mean=g.mean()
        n=g.count()
        ci=1.96*g.std()/np.sqrt(n)
        stats=dict(n=n,mean=mean,median=g.median(),p05=g.quantile(.05),p95=g.quantile(.95),
                   min=g.min(),max=g.max(),ic95_inf=mean-ci,ic95_sup=mean+ci)
        t=pd.DataFrame({name:x.rename_axis(columns='metric').stack(future_stack=True)
                        for name,x in stats.items()})
        rows.append(t[t.n>0].reset_index().assign(arm=k))
    pd.concat(rows).to_csv(out/f'FEM-CDX-{kind}.csv',index=False,float_format='%.9g')

if __name__=='__main__':
    if len(sys.argv)>1:
        collect(*sys.argv[1:])
    else:
        compare('anos',['season','group'])
        compare('titulos',['start','end','group'])
