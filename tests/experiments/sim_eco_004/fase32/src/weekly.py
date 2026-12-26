import industrial as ind
"""D92–D102. Os índices anuais são reservados antes de consultar a lista."""
import numpy as np
from people import stream
import model as m
from projects import limits
from bisect import bisect_right
from collections import Counter
from functools import lru_cache

BASE=('confiabilidade','durabilidade','complexidade')
def draw(rng,shape):
    r=rng.random(shape)*27
    return np.where(r<17,30+r*(10/17),40+(r-17))

def physical(f,n):
    return f['min']+(f['max']-f['min'])*(n if f['sentido']=='+' else 100-n)/100

def attributes(cat,cycle,c,x,used=None):
    a=dict(zip(BASE,map(float,x[:3])))
    a['condicao']=100.
    if used is not None:
        a['confiabilidade']-=float(used[0])
        a['durabilidade']-=float(used[1])
        a['condicao']=float(used[2])
    for j,(k,f) in enumerate(limits(cat,cycle,c).items(),3):
        a[k]=physical(f,float(x[j])*(.95 if used is not None else 1.))
    return a

def estimate(cat,cycle,c,a,err):
    out={'condicao':100.}
    for k,e in zip(BASE,err):
        out[k]=m.clip(a[k]*(1+float(e)))
    for j,(k,f) in enumerate(limits(cat,cycle,c).items(),3):
        out[k]=m.clip(a[k]*(1+float(err[j])),f['min'],f['max'])
    return out

def used_offer(state,month,rng):
    names=[c for c in state['prices'] if c not in m.EXCLUDED]
    rows=[]
    for i in range(8):
        c=names[int(rng.integers(len(names)))]
        x=draw(rng,3+len(m.CAT['componentes'][c]))
        reductions=(rng.uniform(5,15),rng.uniform(5,15),rng.uniform(50,75))
        d=attributes(state['category'],(state['year']-1)//5,c,x,reductions)
        hp=d['condicao']
        rows.append(dict(component=c,month=month,number=i,kind='usada',days=2,condition=hp,
          reliability=d['confiabilidade'],durability=d['durabilidade'],attrs=d,
          price=m.used_price(state['prices'][c],hp),freight=m.used_freight(state['year'])))
    return rows

def init(t):
    if ind.A:
        t.types,t.real_grid,t.error_grid=[],[],[]
        t.listed={}
        t.offer_done=-1
        t.transacted=set()
        return
    names=[c for c in t.versions if c not in m.EXCLUDED]
    cols=max(len(m.CAT['componentes'][c]) for c in names)+3
    def rng(code):return stream(t.seed,t.year,code,t.id)
    t.eligible=names
    t.types=rng(990).integers(len(names),size=(53,10)).tolist()
    t.real_grid=draw(rng(991),(53,10,cols))
    t.error_grid=rng(992).uniform(-.20,.20,(53,10,cols))
    t.rescue_rng=rng(993)
    t.week=-1
    t.listed={}
    t.offer_done=-1
    t.offer_pos=-1
    t.visible={}
    t.transacted=set()
    t.revealed={}

def refresh(t,day):
    if ind.A:return
    week=day//7
    if week==t.week:return
    assert week==t.week+1
    t.audit['novas_expiradas']+=sum(map(len,t.listed.values()))
    t.week=week
    t.listed={}
    t.visible={}
    for i,idx in enumerate(t.types[week]):
        t.listed.setdefault(t.eligible[idx],[]).append(i)
    t.audit['novas_ofertadas']+=10

def actual(t,i):
    c=t.eligible[t.types[t.week][i]]
    return attributes(t.c,(t.year-1)//5,c,t.real_grid[t.week,i])

def display(t,i,day):
    if (t.week,i) in t.revealed and t.revealed[t.week,i]<=day:
        return actual(t,i)
    if i not in t.visible:
        c=t.eligible[t.types[t.week][i]]
        t.visible[i]=estimate(t.c,(t.year-1)//5,c,actual(t,i),t.error_grid[t.week,i])
    return t.visible[i]

def take(t,c,choice):
    i=choice['pos']
    assert choice['week']==t.week and i in t.listed[c] and (t.week,i) not in t.transacted
    t.listed[c].remove(i)
    t.transacted.add((t.week,i))
    t.audit['novas_compradas']+=1
    t.audit['compradas_reveladas']+=int(choice['tested'])
    return actual(t,i)

def emergency(t,c):
    assert c not in m.EXCLUDED
    return attributes(t.c,(t.year-1)//5,c,draw(t.rescue_rng,3+len(m.CAT['componentes'][c])))

def options(t,c,day,new,regular,limit,skip):
    if ind.A:return
    refresh(t,day)
    for i in t.listed.get(c,()):
        # A IA aguarda o laudo das unidades em teste.
        if i in skip or t.revealed.get((t.week,i),-1)>day:continue
        d=display(t,i,day)
        base=dict(component=c,condition=100,reliability=d['confiabilidade'],durability=d['durabilidade'],
                  pos=i,week=t.week,tested=t.revealed.get((t.week,i),999)<=day)
        yield dict(base,kind='normal',price=new,days=7,limit=regular)
        yield dict(base,kind='expresso',price=new+m.express_order(t.c,1,t.year),days=4,limit=limit)

def start_test(t,c,i,day):
    # Dias d,d+1,d+2. Resultado disponível no fechamento do terceiro.
    assert i in t.listed[c] and (t.week,i) not in t.revealed
    if day+2>=min(365,(t.week+1)*7) or day<t.test_until['sc']:return False
    if t.tests['sc']>=(50,60,70)[t.i]:return False
    owner='proprio' if t.tests['sc']<7*t.f['supercomputador'] else 'externo'
    price=m.test_cost('sc','projeto',owner,t.c,t.year)
    if not t.optional(price) or not t.spend(price,item='testes'):return False
    t.tests['sc']+=1
    t.test_until['sc']=day+3
    t.offer_done=day+3
    t.offer_pos=i
    t.revealed[t.week,i]=day+3
    t.audit['oferta_sc_'+owner]+=1
    t.audit['custo_oferta_'+owner]+=price
    t.observer.test(t,day,c,'sc','oferta',owner,price)
    return True

def test_needed(t,day):
    if ind.A:return
    from race import DAYS
    from commerce import usable,projected
    if day<t.test_until['sc'] or day+3>=min(365,(t.week+1)*7) or t.tests['sc']>=(50,60,70)[t.i] or t.due or t.recovery:return
    if t.cash<=t.reserve or t.available()<=0:return
    left=24-bisect_right(DAYS,day)
    if not left:return
    stock=Counter(u.c for u in t.spares+t.pending if usable(u))
    missing={c for car in t.cars for c in t.versions if c not in car.orders and (c not in car.units or not usable(car.units[c]))}
    closing=t.year%5==0 and left<=6
    need=projected(t,left) if closing else {}
    for c in sorted(t.listed,key=lambda c:c not in missing):
        if c not in missing and stock[c]>=(need.get(c,0) if closing else 2):continue
        for i in t.listed[c]:
            if (t.week,i) not in t.revealed:
                start_test(t,c,i,day)
                return

def close(t):
    t.audit['novas_expiradas']+=sum(map(len,t.listed.values()))
    assert t.audit['novas_ofertadas']==(0 if ind.A else 530)==t.audit['novas_expiradas']+t.audit['novas_compradas']
    assert t.audit['novas_compradas']==len(t.transacted)
    assert t.tests['sc']<=(50,60,70)[t.i]
