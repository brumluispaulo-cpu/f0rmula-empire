"""Misturas por classe. Valores econômicos em dólares do ano 1 antes de t.cost."""
import industria30 as rev
from collections import Counter,defaultdict
from functools import lru_cache
from bisect import bisect_left
import math
import numpy as np
from statistics import fmean

summary=defaultdict(Counter)
blocks=defaultdict(Counter)
designs=defaultdict(Counter)
def log(t):return blocks[t.year,t.c]
def reason(t,why):
    log(t)[why]+=1
def days(t):
    import model as m,engineering as e
    x=log(t)
    x['quadro_dias']+=len(t.staff[0])
    x['capacidade_eng_dias']+=sum(rev.ENG[t.f[k]] for k in m.FAC[7:])
    busy=[uid for job in t.jobs.values() if job[0]>t.clock for uid in job[-1]]
    assert len(busy)==len(set(busy))
    x['engenheiros_dias']+=len(busy)
    x['validos_dias']+=sum(map(bool,t.versions.values()))
    x['dias']+=1
def project(t,c,kind):
    designs[t.year,t.c,c][kind]+=1
def compositions(n,k=5):
    if k==1:
        yield (n,)
    else:
        for x in range(n+1):
            for other in compositions(n-x,k-1):yield (x,)+other

@lru_cache(None)
def menu(units,stock):
    mixes=[(a,b+stock,c,d,e) for a,b,c,d,e in compositions(units-stock)]
    mixes.sort(key=lambda mix:sum(v*w for v,w in zip(mix,rev.PRICES)))
    arr=np.asarray(mixes)
    bounds=np.einsum('ij,jkl->kil',arr,np.asarray(rev.INTERVALS))/units
    prices=arr@np.asarray(rev.PRICES)
    return mixes,prices,bounds[:,:,0],bounds[:,:,1]-bounds[:,:,0]

def raw(t,c,v):
    import projects
    lim=projects.limits(t.c,(t.year-1)//5,c)
    return tuple(100*((v[k]-z['min']) if z['sentido']=='+' else (z['max']-v[k]))/(z['max']-z['min']) for k,z in lim.items())

@lru_cache(40000)
def ranking(c,cat,units,stock,fab,precision,horizon,conf,dur,perf,apply):
    from engineering import DATA
    import model as m
    mixes,prices,lo,width=menu(units,stock)
    adjustments=lo+rev.target(precision)*width
    floor=40 if apply else 0
    r=np.clip(conf+adjustments[0],floor,100)
    d=np.clip(dur+adjustments[1],floor,100)
    p=adjustments[2]
    perf=np.array(perf)
    score=np.clip(p[:,None]+perf,floor,100).mean(axis=1)
    life=np.minimum(horizon,m.theoretical_life(DATA[c][6],d,cat))
    useful=life*np.exp(-life*m.failure_hazard(r,100,98,3))
    ratios=(fab+prices)/(useful*np.maximum(score,1e-12))
    return tuple(np.argsort(ratios,kind='stable').tolist())
def choose(t,c,day,units,stock,fab,limit,essential,duration):
    from race import DAYS
    if not rev.rules.d123:return (0,units,0,0,0),t.cost(fab+15000*(units-stock)),None
    reserve=t.policy[0]*(t.wage+t.maintenance) if essential else t.reserve
    budget=min(limit,t.cash-reserve-(0 if essential else 1))
    mixes,prices,_,_=menu(units,stock)
    def charge(i):return t.cost(fab+int(prices[i])-15000*stock)
    if charge(0)>budget:return None
    if len(mixes)==1:return mixes[0],charge(0),None
    v=t.versions[c]
    remaining=(4-(t.year-1)%5)*24+24-bisect_left(DAYS,day+duration)
    if remaining<=0:return mixes[0],charge(0),None
    args=c,t.c,units,stock,fab,t.skill[2]['precisao'],remaining*495,v['confiabilidade'],v['durabilidade'],raw(t,c,v)
    protected=t.design.get(c) not in ('adaptado','abertura')
    rank=ranking(*args,protected)
    for i in rank:
        if charge(i)<=budget:
            j=next(k for k in ranking(*args,False) if charge(k)<=budget) if protected else i
            return mixes[i],charge(i),mixes[j]
    raise AssertionError
def draws(rng,precision,bounds,n):
    m=rev.target(precision) if rev.rules.d121 else .5
    a=rng.beta(2*m,2*(1-m),n+3)
    a[2]=1-a[2]
    return [bounds[k][0]+v*(bounds[k][1]-bounds[k][0]) for k,v in zip([0,1,3]+[2]*n,a)]
def change(t,c,v,mix,rng):
    import projects
    original=v.copy()
    limits=projects.limits(t.c,(t.year-1)//5,c)
    if not rev.rules.d120:mix=(0,sum(mix),0,0,0)
    offsets=draws(rng,t.skill[2]['precisao'],rev.intervals(mix),len(limits))
    for k,x in zip(('confiabilidade','durabilidade','complexidade'),offsets):
        original[k]=min(100,max(0,v[k]+x))
    for (k,z),x in zip(limits.items(),offsets[3:]):
        original[k]=rev.performance(v[k],x,z,False)
    return original
def record(t,u,mix,unfloored,price,alternative):
    from engineering import DATA
    import model
    c=u.c
    group=next((name for name,n in zip(('baixa','media','alta','muito_alta','rara'),mix) if n==sum(mix)),'mista')
    key=t.year,t.c,c,group,u.flags['excecao'] or 'nenhuma'
    r=summary[key]
    r['pecas']+=1
    r['opcoes']+=int(alternative is not None)
    r['mudou_pelo_piso']+=int(alternative is not None and alternative!=mix)
    r['baixa_sem_piso']+=(alternative if alternative is not None else mix)[0]
    r['baixa_mais']+=int(alternative is not None and mix[0]>alternative[0])
    r['baixa_menos']+=int(alternative is not None and mix[0]<alternative[0])
    r['unidades']+=sum(mix)
    for name,n in zip(('baixa','media','alta','muito_alta','rara'),mix):r[name]+=n
    r['valor_materiais']+=sum(n*p for n,p in zip(mix,rev.PRICES))
    r['desembolso']+=price
    r['custo_total']+=DATA[c][2]*1000*t.mult+sum(n*p for n,p in zip(mix,rev.PRICES))
    r['piso']+=bool(u.flags['piso_aplicado'])
    r['vida']+=100/u.rate
    r['desempenho']+=100*fmean(u.perf.values())
    r['desempenho_antes']+=fmean(raw(t,c,unfloored))
    for k in ('confiabilidade','durabilidade','complexidade'):
        r[k]+=u.d[k]
        r[k+'_antes']+=unfloored[k]
    r['vida_antes']+=model.theoretical_life(DATA[c][6],unfloored['durabilidade'],t.c)
    assert u.hp==100 and u.commercial==100 and 0<=u.d['complexidade']<=100
    if key[-1]=='nenhuma':assert min(u.d['confiabilidade'],u.d['durabilidade'],100*min(u.perf.values()))>=40-1e-5
def save(p):
    import pandas as pd
    for k,d,keys in [('materiais',summary,'ano categoria tipo classe excecao'),('desenvolvimento',blocks,'ano categoria'),('projetos_tipo',designs,'ano categoria tipo')]:
        pd.DataFrame([dict(zip(keys.split(),key))|dict(values) for key,values in sorted(d.items())]).fillna(0).to_csv(p/(k+'.csv.zst'),index=False)

# Uma transferência não libera uma alocação que já está em andamento.
owners={}
def assigned(t,uid):
    return (t.year,uid) in owners
def assign(t,c,staff):
    for p in staff:
        assert not assigned(t,p.uid)
        owners[t.year,p.uid]=(t.id,c)
def release(t,c,ids):
    for uid in ids:
        assert owners.pop((t.year,uid))==(t.id,c)
