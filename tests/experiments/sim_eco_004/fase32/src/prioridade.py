from registro32 import emitir
"""D124 e D125. Planejamento sem mudar a admissibilidade física ou financeira."""
from collections import Counter, defaultdict
import csv
import materiais30 as mat
import industria30 as rev
import model as m
import commerce

rows=defaultdict(Counter)
kits=[]
def record(t,c):
    return rows[t.year,t.c,c]

def start(t):
    assert len(t.versions)==(13 if t.c=='B' else 15)
    t.first_design={}
    t.first_start={}
    t.last_block={}
    t.evaluated=set()
    for c,v in t.versions.items():
        record(t,c)['equipes']+=1
        if v:t.first_design[c]=0

def priority(v,source,risk,estimate,means,performance):
    if not v:return 1
    if source=='adaptado':return 2
    if risk:return 3
    if estimate['confiabilidade']<means[0]:return 4
    if estimate['durabilidade']<means[1]:return 5
    if performance<100-1e-10:return 6
    return 7

def queue(t,day):
    from bisect import bisect_right
    from race import DAYS
    import projects
    need=commerce.projected(t,min(3,24-bisect_right(DAYS,day)))
    need.subtract(u.c for u in t.spares+t.pending if commerce.usable(u))
    known=[t.estimates[c] for c,v in t.versions.items() if v]
    means=[sum(v[k] for v in known)/max(1,len(known)) for k in ('confiabilidade','durabilidade')]
    result={}
    for c,v in t.versions.items():
        a=t.estimates[c]
        p=100*m.performance(a,projects.limits(t.c,(t.year-1)//5,c))
        t.evaluated.add(c)
        result[c]=priority(v,t.design.get(c),need[c]>0,a,means,p)
        record(t,c)['fila']+=1
    return result

def choose(t,choices,levels,j,budget,day):
    from engineering import DATA
    # A mesma modalidade para toda a avaliação. Custo já inclui a categoria.
    def fee(c):return t.cost(rev.cost_development(DATA[c][1],t.i,j,rev.rules))
    ranked=sorted(choices,key=lambda x:(levels[x[1]],-x[0],x[1]))
    for _,c,prior in ranked:
        if levels[c]>levels[ranked[0][1]]:break
        protected=sum(fee(k) for k in levels if levels[k]<levels[c] and k not in t.jobs)
        price=fee(c)+protected
        why=('teto' if price>t.available() else 'orcamento' if price>budget else
             'reserva' if not t.optional(price) else None)
        if why:
            mat.project(t,c,'bloqueio_'+why)
            if getattr(getattr(t,"observer",None),"diario",None):emitir(t,"recusa_projeto",c,why,price,t.cash,budget)
            t.last_block[c]=why
            # Uma despesa menor não pode consumir verba de uma prioridade maior.
            if any(levels[k]<levels[c] for _,k,_ in ranked):break
            continue
        t.last_block.pop(c,None)
        record(t,c)['p'+str(levels[c])]+=1
        t.first_start.setdefault(c,day)
        return c,prior,protected
    mat.reason(t,t.last_block[ranked[0][1]])
    return None

def unmet(t):
    held=Counter(u.c for u in t.spares+t.pending if commerce.usable(u))
    need=Counter()
    for car in t.cars:
        for c in t.versions:
            if c in car.orders:continue
            if c in car.units and commerce.usable(car.units[c]):continue
            if c in car.units and held[c]:held[c]-=1
            else:need[c]+=1
    return need

def optional_queue(soon,stock,strategic,kinds):
    # Uma mesma unidade cobre a projeção e a meta, sem soma de pedidos.
    queue=[]
    for c in kinds:queue.extend([c]*max(0,soon[c]-stock[c]))
    if strategic:
        for c in kinds:queue.extend([c]*max(0,2-max(soon[c],stock[c])))
    return queue

def check(t,day):
    if len(t.first_design)==len(t.versions):return
    for c,v in t.versions.items():
        if v:
            t.first_design.setdefault(c,day)
        else:
            r=record(t,c)
            r['dias_sem']+=1
            why=('andamento' if c in t.jobs else t.last_block.get(c,'aguarda'))
            r['dias_'+why]+=1

def gp1(t):
    from race import complete,DAYS
    ready=sum(complete(t,car) for car in t.cars)
    n=sum(map(bool,t.versions.values()))
    for c,v in t.versions.items():
        count=sum(c in car.units and commerce.usable(car.units[c]) for car in t.cars)
        r=record(t,c)
        r['gp1_validos']+=int(bool(v))
        r['gp1_unidades']+=count
        if count<2:r['gp1_faltas']+=2-count
        if t.year==1:
            kits.append((t.id,t.c,c,t.first_start.get(c,''),t.first_design.get(c,''),n,ready,count,
                         '' if v else 'andamento' if c in t.jobs else t.last_block.get(c,'aguarda'),
                         '|'.join(car.block.get(c,'aguarda') for car in t.cars if c not in car.units or not commerce.usable(car.units[c]))))
        assert c in t.evaluated

def save(tmp,years):
    import pandas as pd
    a=pd.DataFrame([dict(ano=y,categoria=k,tipo=c,**r) for (y,k,c),r in sorted(rows.items())]).fillna(0)
    assert len(a)==43*years and len(kits)==598
    assert (a.fila>=a.equipes).all()
    a.to_csv(tmp/'prioridades.csv.zst',index=False)
    with open(tmp/'gp1.csv','w') as f:
        w=csv.writer(f)
        w.writerow('id categoria tipo inicio primeira_versao validos carros instaladas bloqueio_projeto bloqueio_fabrica'.split())
        w.writerows(kits)
