import weekly
"""Rev. 2.4 com A1–A7. Valores nominais em centavos, sem RNG na venda."""
from collections import Counter, defaultdict
from bisect import bisect_right
from functools import lru_cache
import model as m

ALLOWED = frozenset(('novo','usado','danificado','zero','obsoleto','retornado','retirado'))

def sale_allowed(state):
    return state in ALLOWED

def commercial_condition_after(previous,physical):
    assert 0 <= physical <= 100 and 0 <= previous <= 100
    return min(previous,physical)

def sale_value(F_cents,commercial_condition):
    assert 0 <= commercial_condition <= 100
    return round(F_cents*(20+commercial_condition)/200)

def sale_destination(physical,compatible,component=None):
    if not physical: return 'sucata'
    if not compatible or physical<50: return 'reciclagem'
    return 'terceiros'

def used_market_offer(state,month,rng):
    return weekly.used_offer(state,month,rng)

@lru_cache(None)
def reference(category,c,year):
    from engineering import DATA
    from simulate import cost
    i=m.index(category)
    units=DATA[c][5]+i*(2 if c in ('chassi','motor') else 1)
    return cost(DATA[c][2]*1000*(1,3,8)[i]+15000*units,year)

def price(t,u):
    return sale_value(reference(u.category,u.c,t.year),u.commercial)

def inventory(t):
    return t.spares+t.pending+[u for car in t.cars for u in (*car.units.values(),*car.orders.values())]

def account(t):
    ids=[u.identity for u in inventory(t)]
    assert len(ids)==len(set(ids)) and set(ids)==t.live, (t.year,t.id,len(ids),len(t.live))
    assert all(0<=u.commercial<=u.hp<=100 for u in inventory(t))

def usable(u):
    return u.hp>0 and not getattr(u,'broken',False)

def utility(u):
    return m.unit_utility(u.hp,u.d['confiabilidade'],u.d['durabilidade']) if usable(u) else 0

def register(t,c,day,n,value,dest):
    a=t.audit
    spent=t.spent
    t.receive(value,'R_vendas')
    assert t.spent==spent
    a['vendidas_'+dest]+=n
    a['receita_'+dest]+=value
    now=(t.year-1)*365+day
    t.sales.append((now,n,value))
    if c: t.last_sale[c]=now

def sell(t,u,day,state='retirado'):
    assert sale_allowed(state) and u in t.spares and u not in t.cargo and u.ready<=day
    compatible=u.regulation==(t.year-1)//5 and u.category==t.c
    dest=sale_destination(u.hp,compatible,u.c)
    v=price(t,u)
    register(t,u.c,day,1,v,dest)
    if u.category!=t.c: t.audit['transicao_centavos']+=v
    if u.kind=='fabrica' and not u.installs: t.audit['sem_instalar']+=1
    u.transfers+=1
    t.live.remove(u.identity)
    t.spares.remove(u)
    return v

def study_xp(age):
    return 8*(1,.7,.6,.5)[min(3,age)]

def study(t,u,day):
    from engineering import DATA
    assert u in t.spares and u not in t.cargo and u.ready<=day and u.hp>0
    t.spares.remove(u)
    t.live.remove(u.identity)
    t.audit['estudos']+=1
    t.studies.append(((t.year-1)*365+day+DATA[u.c][3]/2,u.c,study_xp(t.year-u.created)))

def begin(t):
    if t.year==1:
        t.sales=[]
        t.last_sale={}
        t.live=set()
        t.studies=[]
    t.cargo=[]
    t.sales=[s for s in t.sales if s[0]>=(t.year-1)*365-60]
    account(t)
    t.audit['fisicas_inicio']=len(t.live)
    for u in inventory(t): u.ready=0
    if t.switched or t.year%5==1:
        for car in t.cars:
            t.spares.extend(car.units.values())
            t.spares.extend(car.orders.values())
            t.audit['retiradas']+=len(car.units)
            car.units.clear()
            car.orders.clear()
        for u in t.spares[:]: sell(t,u,0,'obsoleto')
    account(t)

def projected(t,count):
    """Cobertura por assento a 495 km/GP. Considera pedidos já colocados."""
    import math
    from engineering import DATA
    need=Counter()
    for car in t.cars:
        for c,v in t.versions.items():
            u=car.orders.get(c) or car.units.get(c)
            life=u.hp/(495*u.rate) if u and usable(u) else 0
            if life<=count and count:
                dur=(v or t.estimates[c])['durabilidade']
                interval=m.theoretical_life(DATA[c][6],dur,t.c)/495
                need[c]+=1+int(max(0,count-life)//interval)
    return need

def sell_candidates(t,day):
    from race import DAYS
    left=24-bisect_right(DAYS,day)
    closing=t.year%5==0 and left<=6
    groups=defaultdict(list)
    items=[]
    for u in t.spares:
        if u.ready>day or u in t.cargo: continue
        if not u.hp: rank=1
        elif u.regulation!=(t.year-1)//5: rank=2
        elif u.category!=t.c: rank=3
        elif not usable(u): rank=4
        else:
            groups[u.c].append(u)
            continue
        items.append((rank,utility(u),u.identity,u))
    if groups:
        need=projected(t,left if closing else min(3,left))
        for c,parts in groups.items():
            parts.sort(key=lambda u:(utility(u),u.identity))
            for i,u in enumerate(parts):
                remaining=len(parts)-i-1
                if remaining<need[c]: break
                rank=4 if closing or remaining>=2 else 6
                items.append((rank,utility(u),u.identity,u))
    return sorted(items)

def material_surplus(t,day):
    from engineering import DATA
    from race import DAYS
    left=24-bisect_right(DAYS,day)
    closing=t.year%5==0 and left<=6
    demand=projected(t,min(left,6 if closing else 3))
    stock=Counter(u.c for u in t.spares+t.pending if usable(u))
    protected=0
    for c,v in t.versions.items():
        if not v: continue
        n=max(0,max(0 if closing else 2,demand[c])-stock[c])
        protected+=n*(DATA[c][5]+t.i*(2 if c in ('chassi','motor') else 1))
    return max(0,t.materials-protected)

def target(t,day):
    from race import FIRST
    # Travas esportivas e vencimentos em 30 dias, sem contar duas vezes o mês pago.
    monthly=t.wage+t.maintenance+len(t.school)*t.cost(15000)
    due=sum(o['valor'] for o in t.due)
    for j in range(t.paid_month+1,12):
        if FIRST[j]>=day+30: break
        k=j-t.paid_month-1
        due+=monthly+sum(l[2] for l in t.loans if l[1]>k)
        if k<len(t.fines): due+=t.fines[k]
    return due+m.gp_locks(t.locks(),day)

def recovery_sales(t,day,goal=None):
    if not t.spares and not t.materials: return []
    goal=max(goal or 0,target(t,day))
    if goal<=t.cash: return []
    sold=[]
    items=sell_candidates(t,day)
    if t.materials: items.append((5,0,(),None))
    for rank,_,_,u in sorted(items):
        if t.cash>=goal: break
        if rank==5:
            unit=t.cost(10500)
            n=min(material_surplus(t,day),(goal-t.cash+unit-1)//unit)
            if not n: continue
            t.materials-=n
            register(t,None,day,n,n*unit,'materiais')
            sold.extend([unit]*n)
        else: sold.append(sell(t,u,day))
    t.audit['recuperacao_vendas']+=len(sold)
    return sold

def before_credit(t,day,goal):
    sold=recovery_sales(t,day,goal)
    if t.cash<goal:
        t.audit['antes_credito']+=len(sold)
        t.audit['valor_antes_credito']+=sum(sold)

def make_room(t,day):
    import sourcing as src
    while src.occupied(t)>=src.capacity(t):
        choices=sell_candidates(t,day)
        if not choices: return False
        sell(t,min(choices,key=lambda x:x[1:3])[3],day)
        t.audit['liberar_vaga']+=1
    return True

def daily(t,day,gp):
    if t.studies:
        from engineering import xp
        for job in t.studies[:]:
            due,c,amount=job
            if due<=(t.year-1)*365+day and c in t.versions:
                xp(t,c,t.catalog['componentes'][c],amount)
                t.studies.remove(job)
    if not t.spares and not t.materials: return
    recovery_sales(t,day)
    for u in t.spares[:]:
        if not usable(u) and u.ready<=day and u not in t.cargo:
            sell(t,u,day,'zero' if not u.hp else 'danificado')
    if t.year%5==0 and gp>=21 and t.spares:
        for rank,_,_,u in sell_candidates(t,day):
            if rank<=4: sell(t,u,day)

def end(t):
    account(t)
    a=t.audit
    a['fisicas_fim']=len(t.live)
    assert a['fisicas_inicio']+a['nascidas']==len(t.live)+a['estudos']+sum(a['vendidas_'+k] for k in ('sucata','reciclagem','sem_oferta','terceiros'))
    for u in t.spares:
        kind='sucata' if not u.hp else 'danificada' if not usable(u) or u.hp<30 else 'nova' if not u.installs and u.kind!='usada' else 'usada'
        a['estoque_'+kind]+=1
        a['revenda_estoque']+=price(t,u)
