import industrial
"""D62–D64. Relógio diário, encomendas separadas do estoque utilizável."""
from collections import Counter
from bisect import bisect_right
import model as m
import sourcing as src
import metrics


def begin(t):
    t.clock=0
    # Pedidos sem débito seguem para o ano seguinte se o projeto ainda vale.
    previous=getattr(t,'waiting',[])
    t.waiting=[] if t.switched or t.year%5==1 else [(start-365,c) for start,c in previous]
    t.audit['fila_cancelada']=len(previous)-len(t.waiting)
    for k in 'espera_posto fila_max fila_entradas fila_inicios fila_dias sem_posto excedente_dias espera_inicios'.split():
        t.audit[k]=0
    t.audit["fila_max"]=len(t.waiting)
    assert not getattr(t,"pending",[])
    t.pending=[]
    t.units_seen=[]
    t.serial=getattr(t,'serial',0)
    t.version=getattr(t,'version',Counter())
    if t.year>1 and t.year%5==1:
        t.audit["obsoletas"]=len(t.spares)
        t.audit["valor_obsoleto"]=sum(u.price for u in t.spares)
    if not t.switched and t.year%5!=1:
        for u in t.spares+[u for car in t.cars for u in list(car.units.values())+list(car.orders.values())]:
            u.team=t
            t.units_seen.append(u)



def deliver(t,day):
    if t.pending:
        for u in t.pending[:]:
            if u.ready<=day:
                t.pending.remove(u)
                t.spares.append(u)


def plan(t,day,after,free,stock):
    from race import DAYS
    from engineering import Unit,PARTS
    from prevention import costs,external
    gp=bisect_right(DAYS,day)
    if gp==24 or t.due or t.recovery or t.delay>=30:
        return
    if t.waiting and free:
        free=industrial.dispatch(t,day,free,gp)
    strategic=m.ARM in ("F2","F123")
    checkpoint=after or day==0
    if not checkpoint and (not free and len(t.waiting)>=m.slots(t.f["fabrica"]) or not t.materials):
        return
    limit=min(t.available(),t.cash-t.reserve-1)
    if limit<=0 or src.occupied(t)>=src.capacity(t):
        return
    need=Counter()
    soon=Counter()
    for car in t.cars:
        for c,u in car.units.items():
            if c in car.orders: continue
            life=u.hp/(495*u.rate)
            need[c]+=life<=min(6,24-gp)
            soon[c]+=life<=min(3,24-gp)
    deficit=Counter(stock)
    deficit.update(u.c for u in t.pending)
    deficit.update(c for _,c in t.waiting)
    queue=[]
    for c in sorted(t.versions,key=lambda c:(-need[c],PARTS.index(c))):
        if strategic:
            queue.extend([c]*max(0,2-deficit[c]))
    if m.ARM in ("F3","F123"):
        for c in PARTS:
            queue.extend([c]*max(0,soon[c]-max(deficit[c],2 if strategic else 0)))
    if not queue: return
    limit=min(limit,t.cash-t.minimum(day,gp)-1)
    for c in queue:
        if limit<=0 or src.occupied(t)>=src.capacity(t): break
        fab,units,days=costs(t,c)
        duration=days*(1,1.1,1.2)[t.i]*(1-.004*(t.skill[2]["velocidade"]-50))
        if not free and t.versions[c] and day+duration<=365 and len(t.waiting)<m.slots(t.f["fabrica"]):
            industrial.enqueue(t,c,day)
            continue
        own=bool(t.versions[c]) and free>0 and day+duration<=365
        if m.ARM in ("F3","F123") and units>t.materials:
            own=False
        buy=strategic and checkpoint
        if not own and not buy: continue
        credit=min(units,t.materials) if own else 0
        deadline=min(365,day+90)
        opt=src.choose(t,c,day,deadline,own,duration,credit,limit)
        if not opt: continue
        kind=opt["kind"]
        if kind!="fabrica" and not buy: continue
        price=opt["price"]+opt.get("freight",0)-opt.get("stock_credit",0)
        if kind=="fabrica" and m.ARM in ("F3","F123"):
            alt=src.choose(t,c,day,deadline,False,duration,0,10**20)
            def eff(o):
                return (o["price"]+o.get("freight",0))/m.unit_utility(o["condition"],o["reliability"],o["durability"])
            if alt and eff(opt)>eff(alt): continue
        if not t.optional(price): continue
        assert price<=limit and t.spend(price,item="fabricacao" if kind=="fabrica" else "externa")
        limit-=price
        lead=opt["days"]
        ready=day+lead
        if kind=="fabrica":
            t.materials-=credit
            t.factory.append(ready)
            free-=1
            t.built+=1
            u=Unit(t,c,t.versions[c],ready,"fabrica")
        elif kind=="usada":
            u=src.take(t,opt,ready,0)
        else:
            u=external(t,c,ready,0)
        reason="reserva" if strategic else "desgaste_3gp"
        t.observer.emit(t.year,t.id,t.c,gp+1,day,0,c,"plano",kind,price,reason,int(u.adapted))
        src.record(t,u,kind,price,lead)
        t.pending.append(u)
        assert free>=0 and t.materials>=0 and src.occupied(t)<=src.capacity(t)


def step(t,day,after=False):
    assert t.clock==day
    deliver(t,day)
    level=t.f["fabrica"]
    cap=m.slots(level)
    busy=sum(x>day for x in t.factory)
    assert busy<=cap
    t.audit['sem_posto']+=busy==cap
    if busy==cap: t.audit["espera_posto"]+=len(t.waiting)
    t.audit['excedente_dias']+=src.occupied(t)>src.capacity(t)
    t.audit['fila_dias']+=len(t.waiting)
    if len(t.waiting)>cap:
        t.audit["fila_cancelada"]+=len(t.waiting)-cap
        del t.waiting[cap:]
    stock=Counter(u.c for u in t.spares if u.hp>0 and not getattr(u,"broken",False))
    if m.ARM in ("F3","F123") or (m.ARM=="F2" and (after or day==0)):
        plan(t,day,after,cap-busy,stock)
        busy=sum(x>day for x in t.factory)
    metrics.daily(t,level,busy,cap,stock)
    t.clock+=1
    if day==364:
        deliver(t,365)
        t.audit['fila_final']=len(t.waiting)


def until(t,stop):
    while t.clock<stop:
        step(t,t.clock)
