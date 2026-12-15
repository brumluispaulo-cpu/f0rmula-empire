from registro32 import emitir
"""Chaves independentes. Contadores não entram no estado econômico da T3."""
from collections import Counter,defaultdict
import csv
from functools import lru_cache

A=B=False
data=defaultdict(Counter)
def config(arm):
    global A,B
    assert arm in ('T3','EXP-A','EXP-B','EXP-AB')
    A=arm in ('EXP-A','EXP-AB')
    B=arm in ('EXP-B','EXP-AB')
    data.clear()
def row(t):
    return data[t.year,t.c]
def material(t,n,stock=0,dev=False):
    r=row(t)
    r['consumo_dev' if dev else 'consumo_fabrica']+=n
    r['compras_avulsas']+=n-stock
@lru_cache(None)
def caps(levels):
    import engineering as e
    return tuple(map(e.capacity,levels))
def day(t,stock,day):
    import model as m, engineering as e
    r=row(t)
    q=sum(stock.values())
    r['estoque']+=q
    r['max_estoque']=max(q,r['max_estoque'])
    r['materiais']+=t.materials
    r['max_materiais']=max(t.materials,r['max_materiais'])
    levels=tuple(t.f[k] for k in m.FAC[7:14])
    for j,v in enumerate(caps(levels)):
        r['cap_'+str(j)]+=v
    for k,job in t.jobs.items():
        if job[0]>day:r['uso_'+str(e.DATA[k][0])]+=1
def gp(t):
    import commerce
    r=row(t)
    total=0
    for car in t.cars:
        missing=[c for c in t.versions if c not in car.units or not commerce.usable(car.units[c])]
        total+=bool(missing)
        for c in missing:r['falta_'+c]+=1
    r['incompletos']+=total
    r['sem_dupla']+=total>0
    r['sem_carro']+=total==2
def load(t,company,cargo):
    import model as m
    cap=m.logistics_capacity(company,t.c)['extras']
    assert len(cargo)<=cap and len(set(map(id,cargo)))==len(cargo)
    assert not set(map(id,cargo)).intersection(id(x) for car in t.cars for x in car.units.values())
    emitir(t,"carga",company,cap,[u.identity for u in cargo])
    r=row(t)
    r['viagens_'+company]+=1
    for seat in (0,1):
        n=len(cargo[seat::2])
        if B:assert n<=14+5*m.COMPANIES.index(company)
        key=company+'_'+str(seat+1)
        r['carga_'+key]+=n
        r['pico_'+key]=max(r['pico_'+key],n)
def save(path):
    keys=sorted(set().union(*data.values()))
    with path.open('w') as f:
        w=csv.writer(f)
        w.writerow(['year','category',*keys])
        for key,r in sorted(data.items()):w.writerow([*key,*map(r.__getitem__,keys)])
