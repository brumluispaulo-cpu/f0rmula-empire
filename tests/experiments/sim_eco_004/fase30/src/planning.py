import prioridade as hier
import materiais30 as mat30, industria30 as rev
import industrial as ind
import weekly
import commerce as trade
"""D62–D64. Relógio diário, encomendas separadas do estoque utilizável."""
from collections import Counter
from bisect import bisect_right
import model as m
import sourcing as src
import metrics


def begin(t):
    t.clock=0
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
    closing=t.year%5==0 and gp>=18
    strategic=m.ARM in ("F2","F123") and not closing
    checkpoint=after or day==0 or day%7==0 or day==t.offer_done
    if not checkpoint and (not free or not t.materials):
        return
    limit=min(t.available(),t.cash-t.reserve-1)
    if limit<=0 or (src.occupied(t)>=src.capacity(t) and not trade.make_room(t,day)):
        return
    need=Counter()
    soon=Counter()
    for car in t.cars:
        for c,u in car.units.items():
            if c in car.orders: continue
            life=u.hp/(495*u.rate)
            need[c]+=life<=min(6,24-gp)
            soon[c]+=life<=min(3,24-gp)
    if closing: soon=trade.projected(t,24-gp)
    deficit=Counter(stock)
    deficit.update(u.c for u in t.pending)
    queue=[]
    for c in sorted(t.versions,key=lambda c:(-need[c],PARTS.index(c))):
        if strategic:
            queue.extend([c]*max(0,2-deficit[c]))
    if m.ARM in ("F3","F123"):
        for c in PARTS:
            queue.extend([c]*max(0,soon[c]-max(deficit[c],2 if strategic else 0)))
    if rev.rules.hierarquia:
        if hier.unmet(t):return
        queue=hier.optional_queue(soon,deficit,strategic,sorted(t.versions,key=lambda c:(-need[c],PARTS.index(c))))
    if not queue: return
    limit=min(limit,t.cash-t.minimum(day,gp)-1)
    for c in queue:
        if limit<=0 or (src.occupied(t)>=src.capacity(t) and not trade.make_room(t,day)): break
        fab,units,days=costs(t,c)
        duration=days*(1,1.1,1.2)[t.i]*(1-.004*(t.skill[2]["velocidade"]-50))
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
            ind.material(t,units,credit)
            t.materials-=credit
            t.factory.append(ready)
            free-=1
            t.built+=1
            u=Unit(t,c,t.versions[c],ready,"fabrica",mix=opt.get("mix"),charge=price,alternative=opt.get("alternative"))
        elif kind=="usada":
            u=src.take(t,opt,ready,0)
        else:
            u=external(t,c,ready,0,opt)
        reason="reserva" if strategic else "desgaste_3gp"
        t.observer.emit(t.year,t.id,t.c,gp+1,day,0,c,"plano",kind,price,reason,int(u.adapted))
        src.record(t,u,kind,price,lead)
        t.pending.append(u)
        assert free>=0 and t.materials>=0 and src.occupied(t)<=src.capacity(t)


def step(t,day,after=False):
    assert t.clock==day
    weekly.refresh(t,day)
    deliver(t,day)
    from race import DAYS
    trade.daily(t,day,bisect_right(DAYS,day))
    gp=bisect_right(DAYS,day)
    if gp<24:
        weekly.test_needed(t,day)
        if rev.rules.hierarquia:
            from engineering import service,develop
            done=any(job[0]<=day for job in t.jobs.values())
            available=any(day-1<x<=day for x in t.factory)
            if done or (available and hier.unmet(t)):
                service(t,day,DAYS[gp])
            if done or (day%7==0 and day>0 and not all(t.versions.values())):
                develop(t,day)
        if (day%7==0 or day==t.offer_done) and day>0 and not after and any(len(car.units)+len(car.orders)<len(t.versions) or any(u.hp<=0 and k not in car.orders for k,u in car.units.items()) for car in t.cars):
            from engineering import service
            service(t,day,DAYS[gp])
    level=t.f["fabrica"]
    cap=m.slots(level)
    busy=sum(x>day for x in t.factory)
    assert busy<=cap
    stock=Counter(u.c for u in t.spares if u.hp>0 and not getattr(u,"broken",False))
    if m.ARM in ("F3","F123") or (m.ARM=="F2" and (after or day==0)):
        plan(t,day,after,cap-busy,stock)
        busy=sum(x>day for x in t.factory)
    if rev.rules.hierarquia:hier.check(t,day)
    if rev.rules.d115:mat30.days(t)
    ind.day(t,stock,day)
    metrics.daily(t,level,busy,cap,stock)
    t.clock+=1
    if day==364: deliver(t,365)


def until(t,stop):
    while t.clock<stop:
        step(t,t.clock)
