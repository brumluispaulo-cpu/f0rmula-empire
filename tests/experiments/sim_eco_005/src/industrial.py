"""Fila compartilhada, sem débito até o despacho. Massas na ordem do catálogo."""
import model as m

WEIGHT = dict(zip(m.CAT['componentes'], [
    (9,11,10),(7,9,8),(20,28,25),(10,13,12),(5,6,6),
    (120,140,130),(0,20,35),(0,12,15),(40,45,40),(5,6,5),
    (50,50,45),(22,28,25),(22,28,25),(15,20,20),(10,15,15)
]))

def mean_delta(t,car):
    # Diferença relativa ao nominal do catálogo legado, em kg da rodada 68.
    # Piloto e estrutura fixos cancelam na subtração da referência.
    fuel = .5 * 305 * (.24,.30,.35)[t.i] * .75
    excess = sum(WEIGHT[c][t.i]*(u.d['peso']/m.CAT['componentes'][c]['peso']['faixas'][t.c]['ref']-1)
                 for c,u in car.units.items())
    return .030*(excess+fuel)/90

def enqueue(t,c,day):
    if len(t.waiting)<m.slots(t.f['fabrica']):
        t.waiting.append((day,c))
        t.audit['fila_entradas']+=1
        t.audit['fila_max']=max(t.audit['fila_max'],len(t.waiting))

def dispatch(t,day,free,gp):
    import sourcing as src
    from prevention import costs
    from engineering import Unit
    for request in t.waiting[:]:
        if not free:
            break
        if src.occupied(t)>=src.capacity(t):
            break
        since,c=request
        fab,units,days=costs(t,c)
        lead=days*(1,1.1,1.2)[t.i]*(1-.004*(t.skill[2]['velocidade']-50))
        credit=min(units,t.materials)
        price=t.cost(fab+15000*(units-credit))
        if (not t.versions[c] or day+lead>365
            or price>min(t.available(),t.cash-max(t.reserve,t.minimum(day,gp))-1)
            or not t.optional(price)):
            continue
        assert t.spend(price,item='fabricacao')
        t.materials-=credit
        t.waiting.remove(request)
        t.audit['fila_inicios']+=1
        t.audit['espera_inicios']+=day-since
        t.factory.append(day+lead)
        t.built+=1
        u=Unit(t,c,t.versions[c],day+lead,'fabrica')
        t.observer.emit(t.year,t.id,t.c,gp+1,day,0,c,'plano','fabrica',price,'fila',int(u.adapted))
        src.record(t,u,'fabrica',price,lead)
        t.pending.append(u)
        free-=1
    return free
