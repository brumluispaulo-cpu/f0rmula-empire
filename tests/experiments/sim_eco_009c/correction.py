"""FIX: plano anual de desgaste e prioridade física sob os limites do controle."""
from bisect import bisect_left
from collections import defaultdict


def configure(T,work,streams):
    import policy,race,planning
    annual=T.forecast
    # Instala o mesmo corte, crédito, A1, A3, A4 e A7 de C.
    policy.financial(work,streams)
    liquidity=T.forecast

    def separate(t,day,month,lower=False):
        if lower:
            return annual(t,day,month,True)
        # A curva atualiza só a faixa e a reação à dívida. O valor curto
        # não entra no compromisso anual nem é somado a ele.
        liquidity(t,day,month)
        original=annual(t,day,month)
        n=24-bisect_left(race.DAYS,day)
        full=policy.protection(t,n)
        d43=(n+int(n>0))*t.tyre_price
        result=original-d43+full
        assert 0<=t.wear009c<=result
        t.audit['revisoes009c']+=1
        return result
    T.forecast=separate

    standard=planning.plan
    def plan(t,day,after,free,stock):
        if (after or day in race.FIRST) and free>0 and not t.due and not t.recovery and t.delay<30:
            free=essential(t,day,free,stock)
        standard(t,day,after,free,stock)
    planning.plan=plan


def priority(t,dates,excluded):
    """Déficit por vaga e prazo. Cada sobressalente só cobre um carro."""
    needs=[]
    for seat,car in enumerate(t.cars):
        for c,installed in car.units.items():
            if c in car.orders: continue
            for i,date in enumerate(dates,1):
                if installed.hp<=i*495*installed.rate or getattr(installed,'broken',False):
                    needs.append((date-.5,c not in excluded,c,seat))
                    break
    pool=defaultdict(list)
    for u in t.spares+t.pending:
        if u.hp>495*u.rate and not getattr(u,'broken',False):
            pool[u.c].append(u.ready)
    for values in pool.values(): values.sort(reverse=True)
    for deadline,_,c,seat in sorted(needs):
        if pool[c] and pool[c][-1]<=deadline:
            pool[c].pop()
        else:
            yield deadline,c,seat


def essential(t,day,free,stock):
    import model,race,sourcing
    from engineering import Unit,DATA
    from prevention import costs
    gp=bisect_left(race.DAYS,day+1)
    if gp==24: return free
    dates=race.DAYS[gp:gp+2]
    floor=t.minimum(day,gp)
    # Somente a parcela de desgaste já contida no compromisso fica
    # disponível para a reposição. Não toca no mínimo, salários ou teto.
    for deadline,c,seat in priority(t,dates,model.EXCLUDED):
        if not free or sourcing.occupied(t)>=sourcing.capacity(t): break
        if not t.versions[c]: continue
        fab,units,days=costs(t,c)
        duration=days*(1,1.1,1.2)[t.i]*(1-.004*(t.skill[2]['velocidade']-50))
        if day+duration+DATA[c][7]/24>deadline: continue
        materials=min(units,t.materials)
        price=t.cost(fab+15000*(units-materials))
        if price>min(t.wear009c,t.available(),t.cash-max(floor,t.reserve-t.wear009c)-1):
            continue
        assert t.spend(price,item='fabricacao')
        t.wear009c-=price
        t.reserve-=price
        t.commitment-=price
        t.materials-=materials
        ready=day+duration
        t.factory.append(ready)
        t.built+=1
        free-=1
        unit=Unit(t,c,t.versions[c],ready,'fabrica',seat)
        unit.preventive=True
        t.observer.emit(t.year,t.id,t.c,gp+1,day,seat+1,c,'plano','fabrica',price,'essencial009c',int(unit.adapted))
        sourcing.record(t,unit,'fabrica',price,duration)
        t.pending.append(unit)
        t.audit['essenciais009c']+=1
        t.audit['protegidas009c']+=int(getattr(t,'freeze009',False))
        assert free>=0 and t.materials>=0 and sourcing.occupied(t)<=sourcing.capacity(t)
    return free
