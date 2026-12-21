"""Um subprocesso por mundo. Deriva módulos experimentais em pasta temporária."""
from pathlib import Path
import sys, tempfile, hashlib, csv, io
from collections import deque
import zstandard as z
root=Path(__file__).resolve().parent
old=root.parent/'sim_eco_007'
src=root.parent/'sim_eco_005/src'

def derive(work,level):
    def change(path,*replacements):
        text=path.read_text()
        for a,b in replacements:
            assert text.count(a)==1,a
            text=text.replace(a,b)
        (work/path.name).write_text(text)
    change(root.parent/'sim_eco_006/run.py',('OLD=ROOT.parent/\'sim_eco_005\'',f'OLD=Path({str(src.parent)!r})'),
           ("os.chdir(ROOT.parent/'sim_eco_004')",f'os.chdir({str(src.parent.parent/"sim_eco_004")!r})'),
           ('[str(OLD/', '[str(ROOT),str(OLD/'))
    change(root.parent/'sim_eco_004/people.py',
           ('t.spend(fee + severance, False, "contratacoes")',
            't.spend(fee + severance, False, "contratacoes")\n            t.audit["rescisao89"]+=severance\n            t.audit["rival89" if old else "academia89"]+=fee'))
    change(src/'run17.py' ,('str(Path.cwd())',f'{str(src)!r},str(Path.cwd())'))
    change(src/'engineering.py',
           ('ready <= next_gp','ready <= next_gp-.5'),
           ('duration + assembly <= next_gp - day','duration + assembly <= next_gp-.5 - day'),
           ('next_gp - day < 7','next_gp-.5 - day < 7'),
           ('next_gp - assembly','next_gp-.5 - assembly'),
           ('if ready > 365:', 'if ready > next_gp-.5:'),
           ('metrics.birth(t,self)','self.destination=seat\n        metrics.birth(t,self)'),
           ('old = self.units.get(c)','u.destination=self.uid%2\n                old = self.units.get(c)'))
    change(src/'race.py',('src.installed(t.audit, u, True)','u.destination=car.uid%2\n        src.installed(t.audit, u, True)'))
    change(src/'prevention.py',('day + left, "prevencao"','day + left + .5, "prevencao"'),('src.installed(t.audit, car.units[c], True)','car.units[c].destination=car.uid%2\n    src.installed(t.audit, car.units[c], True)'))
    change(src/'model.py',('if wear_forecast(state, u, 1) > 0','if u.ready<=state["days"][0]-.5 and wear_forecast(state, u, 1) > 0'),
           ('left = state["days"][n] - day','left = state["days"][n] - .5 - day'))
    change(src/'simulate.py',
           ('payment = l[2] if l[1] > 1 else l[0] + interest',
            '''payment = l[2] if l[1] > 1 else l[0] + interest
            if payment>l[0]+interest:
                print("RESIDUO",self.seed,self.year,self.id,day,l,interest,flush=True)
                self.audit["residuo89"]+=payment-l[0]-interest
                payment=l[0]+interest'''),
           ('installment = payment if months > n + 1 else balances[k]',
            'installment = min(payment,balances[k]) if months > n + 1 else balances[k]'),
           ('self.receive(self.cost((3500000, 8100000, 16000000)[i]), "R_tv")',f'self.receive(self.cost(({3500000*(100+level)//100}, 8100000, 16000000)[i]), "R_tv")'),
           ('self.cost((3500000, 8100000, 16000000)[self.i])',f'self.cost(({3500000*(100+level)//100}, 8100000, 16000000)[self.i])'),
           ('                    value,\n                    m.clip(self.rank',f'                    m.pct(value,{100+level}) if i==0 else value,\n                    m.clip(self.rank'))
    change(old/'pair.py',("root=Path(__file__).resolve().parent",f"root=Path({str(work)!r})"),
           ('sys.path.insert(0,str(prior))','sys.path.insert(0,str(root.parent))'))

def instrument(pair,finance,folder):
    import metrics, model as m, race
    T=pair.simulate.Team
    contracts,borrow,close=T.contracts,T.borrow,T.close
    forecast,minimum=T.forecast,T.minimum
    transport,install,pay=race.transport,metrics.install,finance.pay
    streams=[]
    def table(name,header):
        f=io.TextIOWrapper(z.open(folder/(name+'.csv.zst'),'wb'),encoding='utf8',newline='')
        streams.append(f)
        line=csv.writer(f,lineterminator='\n').writerow
        line(header.split())
        return line
    unit=table('destinos','ano equipe serial carro tipo origem instalacao dia')
    debt=table('dividas','ano equipe dia evento origem ano_gp gp principal juros')
    def installed(u):
        install(u)
        t=u.team
        unit([t.year,t.id,u.identity[1],1+u.destination,u.c,u.source,u.installs,t.last88])
    metrics.install=installed
    def contract(t):
        if t.year==1:t.origins=deque()
        new=int(not t.term)
        free=t.cash-sum(o['valor'] for o in t.due)-t.wage-2*t.gp_cost
        t.audit.update(dict(novo89=new,livre89=free,capital89=t.capital,primeiro89=int(t.first),
                            rep89=t.rep,normal89=t.normal,neg89=t.negative+t.fees))
        contracts(t)
        t.audit.update(dict(meta89=t.target,prazo89=t.term))
    def loan(t,amount,n):
        if amount>0:
            frame=sys._getframe(1)
            origin='preventivo' if frame.f_code.co_name=='prevent' else 'liquidacao' if n==36 else 'vencidos'
            if getattr(t,'pretrip',False):origin='pre_viagem'
            outstanding=sum(l[0] for l in t.loans)
            t.audit[origin+'_89']+=amount
            t.audit['sobreposto89']+=amount if outstanding else 0
            debt([t.year,t.id,t.last88,'credito',origin,0,0,amount,0])
        borrow(t,amount,n)
    def payment(t):
        principal,fees=t.negative,t.fees
        pay(t)
        paid=principal-t.negative
        if fees>t.fees:debt([t.year,t.id,t.last88,'baixa','juros',0,0,0,fees-t.fees])
        while paid:
            f=t.origins[0]
            assert f[0]<=t.last88
            value=min(f[3],paid)
            debt([t.year,t.id,t.last88,'baixa','frete',f[1],f[2],value,0])
            f[3]-=value
            paid-=value
            if not f[3]:t.origins.popleft()
    finance.pay=payment
    def extra(t,day,idx):
        # D43 continua com 50% no horizonte. Completar apenas o GP imediato.
        if idx>=24:return 0
        horizon=(t.year-1)*365+race.DAYS[idx]
        interest=max(0,horizon-t.last88)*((t.negative+500)//1000)
        return t.tyre_price+interest
    from bisect import bisect_left
    def projection(t,day,first_month,lower=False):
        base=forecast(t,day,first_month,lower)
        return base if lower else base+extra(t,day,bisect_left(race.DAYS,day))
    def floor(t,day,gp,circuit=False):
        idx=gp+int(circuit)
        cutoff=race.DAYS[idx] if idx<24 else 365
        due=sum(v for d,v in t.bills if d==(t.year-1)*365+cutoff and cutoff<365)
        return minimum(t,day,gp,circuit)+due+extra(t,day,idx)
    def travel(t,gp,day,eligible):
        need=sum(race.complete(t,c) for c in t.cars[:t.observer.drivers])*t.tyre_price
        if eligible and t.cash<need:
            t.audit['deficit89']+=need-t.cash
            saved=t.commitment
            t.commitment=need+t.negative+t.fees+sum(o['valor'] for o in t.due)
            t.pretrip=True
            t.prevent()
            if t.cash and t.due:t.settle(day)
            t.pretrip=False
            t.commitment=saved
            t.audit['residual89']+=max(0,need-t.cash)
        ok=transport(t,gp,day,eligible)
        if ok:
            t.origins.append([t.bills[-1][0],t.year,gp+1,t.logistics])
            debt([t.year,t.id,t.bills[-1][0]-30,'emissao','frete',t.year,gp+1,t.logistics,0])
        return ok
    def end(t,pos):
        close(t,pos)
        assert sum(f[3] for f in t.origins)==t.negative+sum(v for _,v in t.bills)
        t.audit['multas_futuras89']=sum(t.fines)
    T.contracts,T.borrow,T.close=contract,loan,end
    T.forecast,T.minimum,race.transport=projection,floor,travel
    return streams

def run(level,i,replay):
    assert __debug__ and level in (0,25,50) and 1<=i<=8
    with tempfile.TemporaryDirectory(dir=root) as tmp:
        work=Path(tmp)
        derive(work,level)
        sys.path[:0]=[str(work),str(old),str(old.parent/'sim_eco_006')]
        import pair,finance
        pair.arm,pair.stage='88','dados'
        original=finance.install
        streams=[]
        def setup():
            original()
            streams.extend(instrument(pair,finance,work))
        finance.install=setup
        pair.world(i)
        for f in streams:f.close()
        path=work/'dados/88'/str(530000+i)
        for p in work.glob('*.zst'):p.rename(path/p.name)
        target=root/'dados'/str(level)/path.name
        # Manter o hash da telemetria MED-02 volumosa, inclusive na reprodução.
        (path/'unidades.csv.zst').unlink()
        if replay:
            assert {p.name:p.read_bytes() for p in path.iterdir()}=={p.name:p.read_bytes() for p in target.iterdir()}
            print('BYTE OK',level,i,flush=True)
        else:
            target.parent.mkdir(parents=True,exist_ok=True)
            path.rename(target)

if __name__=='__main__': run(int(sys.argv[1]),int(sys.argv[2]),len(sys.argv)>3)
