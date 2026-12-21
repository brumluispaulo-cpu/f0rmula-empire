"""IA-001. Valores monetários em centavos, datas em dias do exercício."""
from math import ceil

# Ordem PROFILES do motor: inovadora, conservadora, agressiva, formadora,
# comercial, equilibrada. O perfil ineficiente usa os valores neutros.
PROFILES = [(1.08,1.3,2.4,1.45,-.03),(1.2,1.65,1.75,.7,.05),
            (1.06,1.2,2.6,.9,-.05),(1.1,1.5,2.2,1.3,-.02),
            (1.15,1.3,2,.8,.03),(1.13,1.4,2.15,1,0)]
NEUTRAL = (1.13,1.4,2,1,0)
CRITICAL = {'motor','chassi','ers'}

def lineup(team):
    own = [p for p in team.staff[7] if p.age >= 18 and not getattr(p,'unavailable',False)]
    if not own:
        own = [p for p in team.school if p.age >= 18 and p.school is team
               and not getattr(p,'unavailable',False)]
    pair = sorted(own,key=lambda p:(p.reserve,-p.points,p.uid))[:2]
    assert len({p.uid for p in pair}) == len(pair)
    return pair

def travel(debt,locked,freight,margin,cash,price,eligible):
    if debt > 3*freight or locked and debt >= 3*freight:
        return [],'limite'
    if not eligible:
        return [],'sem_vaga'
    if margin < freight:
        return [],'teto_frete'
    n = min(len(eligible),(margin-freight)//price)
    if not n:
        return [],'teto_pneus'
    final = min(n,max(cash,0)//price)
    return sorted(eligible,key=eligible.get,reverse=True)[:int(final)], (
        'caixa' if final<n else 'teto_pneus' if n<len(eligible) else '')

def risk(balance,flows,shift=0):
    low = float('inf')
    total = 0
    for day,amount in sorted(flows.items()):
        total += sum(amount.values())
        balance -= sum(amount.values())
        low = min(low,balance)
    if low == float('inf'):
        low = balance
    ratio = low/total if total else float('inf')
    return low,total,3 if low<0 else 2 if ratio<.1+shift else 1 if ratio<.2+shift else 0

def coverage(days, units, critical, target):
    # ready, quantidade de GPs utilizáveis, origem (0 instalado, 1 ordem, 2 livre), ID
    available = sorted(units,key=lambda x:(x[2],x[3]))
    used = set()
    missing = 0
    deadline = None
    virtual = 0
    for day in days:
        candidates = [i for i,(ready,life,_,_) in enumerate(available)
                      if ready<=day and life>0]
        take = candidates[:max(0,2-virtual)]
        for i in take:
            ready,life,kind,uid = available[i]
            used.add(i)
            available[i]=(ready,life-1,kind,uid)
        deficit = max(0,2-len(take)-virtual)
        if deficit:
            if deadline is None: deadline=day
            missing += deficit
            virtual += deficit
    free = [kind for i,(_,life,kind,_) in enumerate(available)
            if i not in used and kind and life>0]
    joint = missing + max(0,int(critical)-len(free))
    return max(joint,target-len(units)),deadline,not missing and (not critical or 2 in free)

def params(t):
    return PROFILES[t.profile] if ARM=='E' and t.profile<6 else NEUTRAL

def dispatch(t,gp,drivers):
    from race import complete
    eligible={i:(p.points,getattr(p,'previous009',0),-i)
              for i,p in enumerate(drivers) if complete(t,t.cars[i])}
    import finance,race
    debt=t.negative+t.fees
    finance.threshold(t,t.logistics)
    if t.locked88:
        t.block88=True
        t.audit['bloqueios88']+=1
    limit=t.cap-t.spent-t.protected
    potential,_=travel(debt,t.locked88,t.logistics,limit,2*t.tyre_price,t.tyre_price,eligible)
    need=len(potential)*t.tyre_price
    if need>t.cash:
        saved=t.commitment
        t.pretrip=t.approved009=True
        t.commitment=need+debt+sum(o['valor'] for o in t.due)
        t.prevent()
        if t.cash and t.due: t.settle(race.DAYS[gp])
        t.commitment=saved
        t.pretrip=t.approved009=False
    t.selected009,t.reason009=travel(debt,t.locked88,t.logistics,
        t.cap-t.spent-t.protected,t.cash,t.tyre_price,eligible)
    t.eligible009=eligible
    t.cap88=t.reason009.startswith('teto') and not t.selected009
    if not t.selected009: t.audit['corte_'+t.reason009]+=1
    if t.selected009:
        assert not t.locked88
        assert t.cash>=len(t.selected009)*t.tyre_price
    t.audit['valor009']+=sum(t.slots[2*gp+i]-t.tyre_price-t.fuel//2
                              for i in eligible)-(t.logistics if eligible else 0)
    return bool(t.selected009)

def allocation(t,day,gp):
    from race import DAYS
    from engineering import DATA
    from collections import defaultdict
    days=[d-.5 for d in DAYS[gp:gp+2+t.i]]
    stock=defaultdict(list)
    for k,items in enumerate(([u for car in t.cars for u in car.units.values()],
                              t.pending+[u for car in t.cars for u in car.orders.values()],
                              t.spares)):
        for u in items:
            if u.hp<=0 or getattr(u,'broken',False): continue
            life=max(0,ceil(u.hp/(495*u.rate))-1)
            if life: stock[u.c].append((u.ready if k==1 else -1,life,k,u.identity))
    queue=[]
    t.deadlines009={}
    t.covered009=True
    for c in t.versions:
        _,_,_,_,fab,_,km,hours=DATA[c]
        lead=fab*(1,1.1,1.2)[t.i] if t.versions[c] else 7
        critical=c in CRITICAL
        rate=next((u.rate for car in t.cars if (u:=car.units.get(c))),100/km)
        target=int(critical)+ceil(sum(d<=day+30 for d in DAYS[gp:])*990*rate/100*lead/30*params(t)[1])
        n,deadline,covered=coverage(days,stock[c],critical,target)
        if critical and not covered: t.covered009=False
        due=deadline if deadline is not None else days[-1]
        # Uma lacuna irrecuperável no GP imediato não elimina a demanda seguinte.
        feasible=next((d for d in days if d>=day+min(lead,7)+hours/24),days[-1])
        due=max(due,feasible)
        t.deadlines009[c]=due-hours/24
        wait=max(0,min(t.factory)-day) if t.factory and min(t.factory)>day else 0
        start=t.deadlines009[c]-lead-wait-2
        queue.extend([(not critical,start,c)]*max(0,n-sum(k==c for _,k in t.waiting)))
    return [c for _,_,c in sorted(queue)]

def develop(t):
    if not getattr(t,'covered009',False): return False
    history=getattr(t,'history009',[])
    if getattr(t,'count009',0)==24:
        t.count009=0
        t.react009=False
    risk=sum(sum(pair) for pair in history)/(2*max(1,len(history)))
    now=2*(1-risk)+t.points/max(1,getattr(t,'count009',0))*(1.25 if getattr(t,'react009',False) else 1)
    # [E] ganho anual de referência de 1 ponto por projeto.
    future=(1+(5-t.year%5)%5)*params(t)[3]
    return now<future

def prepare(arm,work,src,change):
    global ARM
    ARM=arm
    race=work/'race.py'
    change(race,'drivers = [p for p in t.staff[7] if not p.reserve] + [\n            p for p in t.staff[7] if p.reserve\n        ]',
           'import policy\n        drivers = policy.lineup(t)')
    if arm in ('D','E'):
        planning=(src/'planning.py').read_text()
        i=planning.index('    need=Counter()')
        j=planning.index('    if not queue:',i)
        (work/'planning.py').write_text(planning[:i]+
            '    import policy\n    queue=policy.allocation(t,day,gp)\n'+planning[j:])
        change(work/'planning.py','deadline=min(365,day+90)','deadline=min(365,t.deadlines009[c])')
        if arm=='E':
            change(work/'engineering.py','def develop(t, day):','def develop(t, day):\n    import policy\n    if not policy.develop(t): return')
    if arm in ('C','E'):
        change(race,'if t.spend(t.logistics, item="logistica"):',
            'import policy\n        if policy.dispatch(t,gp,policy.lineup(t)) and t.spend(t.logistics, item="logistica"):')
        change(race,'for seat, p in enumerate(drivers[:2]):',
            'for seat, p in enumerate(drivers[:2]):\n                if seat not in t.selected009: continue')
        change(race,'    results = []','    results = []\n    for team in group:\n        team.eligible009={}\n        team.selected009=[]\n        team.reason009="sem_vaga"')
        change(work/'simulate.py','                        DAYS[gp + 1] if gp < 23 else 365,\n                    )',
          '''                        DAYS[gp + 1] if gp < 23 else 365,
                    )
                    for pos,team in enumerate(sorted(group,key=lambda x:(-x.points,x.id)),1):
                        team.react009=pos>=team.target+2
                        team.count009=gp+1
                        if gp==23:
                            for driver in team.staff[7]: driver.previous009=driver.points''')

def protection(t,n):
    # Um saldo de composto só pode abater a demanda da própria vaga.
    prices=[t.cost(v*t.mult) for v in (2950,2800,2385,2800,2950)]
    packs=(2,2,3,4,4)
    return sum(max(0,n*b-s)*p for car in t.cars
               for b,s,p in zip(packs,car.tyres,prices))

def curve(t,day,month):
    import race,model
    from collections import defaultdict
    from bisect import bisect_left
    origin=(t.year-1)*365
    end=min(day+90,364)
    flows=defaultdict(dict)
    def add(date,key,amount):
        if date<=end and amount:
            dest=flows[max(day,date)]
            assert key not in dest
            dest[key]=amount
    for i,o in enumerate(t.due):
        add(o['vencimento']-origin,'pendente'+str(i),o['valor'])
    for date,value in t.bills:
        add(date-origin,'frete'+str(date-30),value)
    gp=bisect_left(race.DAYS,day)
    costs=t.locks()
    for i,date in enumerate(race.DAYS[gp:],1):
        if date>end: break
        add(date+30,'frete'+str(date+origin),costs['e1'])
        add(date,'combustivel',t.fuel)
        add(date,'pneus',protection(t,i)-protection(t,i-1))
        if date>t.marketing_paid_until: add(date,'marketing',costs['marketing'][0])
    loan=[l[0] for l in t.loans]
    for j in range(month,12):
        date=race.FIRST[j]
        if date>end: break
        add(date,'salario',t.wage)
        add(date,'manutencao',t.maintenance+len(t.school)*t.cost(15000))
        fine=j-max(1,month)
        if 0<=fine<len(t.fines): add(date,'multa',t.fines[fine])
        for k,(_,months,payment) in enumerate(t.loans):
            if j-month>=months: continue
            loan[k]+=model.pct(loan[k],1)
            amt=loan[k] if j-month==months-1 else min(payment,loan[k])
            loan[k]-=amt
            add(date,'parcela'+str(k),amt)
    for date in range(day+1,end+1) if t.negative else ():
        add(date,'juros',(t.negative+500)//1000)
    return flows,protection(t,24-gp)

def financial(work,streams):
    import simulate,model,race,zstandard
    from bisect import bisect_left
    T=simulate.Team
    legacy=T.forecast
    prevent=T.prevent
    def credit(t):
        # O transportador só é conhecido no corte, depois do teste de teto.
        if getattr(t,'pretrip',False) and not getattr(t,'approved009',False):
            return
        prevent(t)
    T.prevent=credit
    log=zstandard.ZstdCompressor(level=1).stream_writer((work/'curva.tsv.zst').open('wb'))
    streams.append(log)
    def forecast(t,day,month,lower=False):
        if lower: return legacy(t,day,month,True)
        flows,tyres=curve(t,day,month)
        net=t.cash-t.negative-t.fees
        security,_,priority,_,shift=params(t)
        low,total,band=risk(net,flows,shift)
        ratio=(t.negative+t.fees)/t.logistics
        actions=(ratio>=1,ratio>=priority,ratio>=2.5,ratio>=2.8)
        t.band009=band
        t.freeze009=actions[2] or band>=2
        t.audit['plano009']+=actions[0]
        t.audit['prioridade009']+=actions[1]
        t.audit['credito009']+=actions[3]
        log.write(f'{t.year}\t{t.id}\t{day}\t{month}\t{net}\t{tyres}\t{low}\t{band}\t{dict(flows)!s}\n'.encode())
        debt=t.negative+t.fees
        regular=debt+total+tyres-sum(v.get('pneus',0) for v in flows.values())
        # O débito já faz parte do saldo líquido. Escalonar a avaliação
        # extraordinária, sem reter o dobro na próxima revisão.
        if actions[0]:
            t.plan009=(day,t.negative+t.fees,priority)
        if actions[3] and t.negative and getattr(t,'review009',None)!=(t.year,day):
            t.review009=(t.year,day)
            previous=t.commitment
            t.commitment=t.negative+t.fees+sum(o['valor'] for o in t.due)
            t.prevent()
            t.commitment=previous
            if t.negative+t.fees!=debt:
                return forecast(t,day,month)
        return regular
    T.forecast=forecast
    old_min=T.minimum
    def minimum(t,day,gp,circuit=False):
        count=max(0,24-gp-int(circuit))
        return old_min(t,day,gp,circuit)+protection(t,count)-(count+int(count>0))*t.tyre_price
    T.minimum=minimum
    decide=T.decide
    def budget(t,noise):
        b=decide(t,noise)
        factor=0 if getattr(t,'freeze009',False) else .6 if getattr(t,'band009',0)==1 else 1
        if ARM=='E' and getattr(t,'react009',False) and factor==.6:
            factor=1
        return [int(x*factor) for x in b]
    T.decide=budget
    optional=T.optional
    def permit(t,price):
        return (not getattr(t,'freeze009',False) and optional(t,price)
                and t.cash-price>=t.reserve*params(t)[0]
                and t.cap-t.spent-t.protected-price>=
                (24-bisect_left(race.DAYS,t.clock))*(t.logistics+2*t.tyre_price))
    T.optional=permit
