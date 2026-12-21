"""Executa o launcher imutável de 009, alterando somente a composição dos braços e a observação."""
from pathlib import Path
import sys
import csv
from collections import Counter

HERE=Path(__file__).resolve().parent
BASE=HERE.parent/'sim_eco_009'
sys.path.insert(0,str(BASE))
import policy
arm=sys.argv[2]
assert arm in ('A','C','P50','P100','S6','F','T7')
cut=arm in ('C','S6')
events=Counter()

def install(pair,work,streams):
    import race,simulate,model,prevention
    from bisect import bisect_left
    T=simulate.Team
    legacy,minimum,credit,optional=T.forecast,T.minimum,T.prevent,T.optional

    if arm in ('P50','P100'):
        def delta(t,n):
            cost=policy.protection(t,n)
            return (cost if arm=='P100' else (cost+1)//2)-(n+int(n>0))*t.tyre_price
        def forecast(t,day,month,lower=False):
            value=legacy(t,day,month,lower)
            return value if lower else value+delta(t,24-bisect_left(race.DAYS,day))
        def floor(t,day,gp,circuit=False):
            return minimum(t,day,gp,circuit)+delta(t,max(0,24-gp-int(circuit)))
        T.forecast,T.minimum=forecast,floor
    if arm=='T7':
        def permit(t,price):
            return optional(t,price) and t.cap-t.spent-t.protected-price >= (
                24-bisect_left(race.DAYS,t.clock))*(t.logistics+2*t.tyre_price)
        T.optional=permit
    if arm in ('C','F'):
        if arm=='F':
            # D43: um pacote por GP + complemento imediato do #111.
            original_curve=policy.curve
            def legacy_tyres(t,day,month):
                flows,_=original_curve(t,day,month)
                upcoming=[d for d in race.DAYS if d>=day]
                for i,date in enumerate(upcoming):
                    if date<=day+90:
                        flows[date]['pneus']=t.tyre_price*(1+int(i==0))
                return flows,(len(upcoming)+bool(upcoming))*t.tyre_price
            policy.curve=legacy_tyres
        policy.financial(work,streams)
        if arm=='F':
            T.prevent,T.minimum=credit,minimum
            def permit(t,price):
                return (not getattr(t,'freeze009',False) and optional(t,price)
                        and t.cash-price>=t.reserve*policy.params(t)[0])
            T.optional=permit
    if arm=='S6':
        def deferred(t):
            if not getattr(t,'pretrip',False) or getattr(t,'approved009',False):
                credit(t)
        T.prevent=deferred

    if cut:
        dispatch=policy.dispatch
        def watch(t,gp,drivers):
            previous=t.borrowed
            room=model.pct(t.guarantee,30)-sum(l[0] for l in t.loans)
            result=dispatch(t,gp,drivers)
            t.reason_b=('credito_insuficiente' if t.borrowed>previous else
                        'limite_principal' if room<=0 else 'sem_parcela_viavel')
            t.cash_b='zero' if not t.cash else 'positivo'
            t.partial_b='parcial' if t.selected009 else 'nenhuma'
            return result
        policy.dispatch=watch
    spend=T.spend
    def purchase(t,amount,inside=True,item=None):
        if item=='pneus':
            why=('ambos' if amount>t.cash and amount>t.cap-t.spent-t.protected
                 else 'caixa' if amount>t.cash else 'teto' if amount>t.cap-t.spent-t.protected else 'pago')
            events['compra',why,'','']+=1
        return spend(t,amount,inside,item)
    T.spend=purchase
    rescue=prevention.rescue
    def attempt(t,car,session,seat,day):
        before=len(t.actions)
        rescue(t,car,session,seat,day)
        if race.complete(t,car): return
        missing=sorted(c for c,u in car.units.items() if u.hp<=0 or getattr(u,'broken',False))
        logs=t.actions[before:]
        causes=sorted(set(r[-1] for r in logs if r[-1]!='ok'))
        car.reason_b=('+'.join(missing),'+'.join(causes) or 'multipla')
    prevention.rescue=attempt
    session=pair.Audit.session
    def trace(self,t,car,gp,seat,j,*args):
        car.trigger_b='quebra' if args[-2] is not None else 'desgaste'
        car.reason_b=None
        session(self,t,car,gp,seat,j,*args)
    pair.Audit.session=trace

def observe(t,seat,n,why):
    if n and n<4:
        car=t.cars[seat]
        assert car.reason_b
        events['sessao',car.trigger_b,*car.reason_b]+=4-n
    if why=='caixa':
        events['corte',t.reason_b,t.cash_b,t.partial_b]+=4

def change(text,a,b):
    assert text.count(a)==1,a
    return text.replace(a,b)

code=(BASE/'launch.py').read_text()
code=change(code,"arm in ('A0','A','C','D','E')","arm in ('A','C','P50','P100','S6','F','T7')")
code=change(code,'policy.prepare(arm,',"policy.prepare('C' if cut else 'A',")
code=change(code,'if arm in ("C","E"): policy.financial(work,streams)','install(pair,work,streams)')
code=change(code,"elif arm in ('C','E') and seat","elif cut and seat")
code=change(code,'                rows.writerow([t.year','                observe(t,seat,n,why)\n                rows.writerow([t.year')
code=change(code,'        folder.rename(out)','''        if arm in ('A','C'):
            original=BASE/'dados'/arm/out.name
            for p in folder.iterdir():
                assert filecmp.cmp(p,original/p.name,shallow=False),p.name
        with (folder/'diagnostico.csv').open('w') as dst:
            writer=csv.writer(dst)
            writer.writerow(['tipo','causa','detalhe','estado','n'])
            for key,n in sorted(events.items()): writer.writerow([*key,n])
        folder.rename(out)''')
exec(compile(code,str(BASE/'launch.py'),'exec'))
