"""SIM-ECO-007. Reutiliza o motor e a reputação do #105 em processos isolados."""
from pathlib import Path
import tempfile,sys
from collections import Counter
root=Path(__file__).resolve().parent
prior=root.parent/'sim_eco_006'
sys.path.insert(0,str(prior))
import run as sim
import simulate, race
import pandas as pd
from people import stream

def part(t,cars,attended):
    # Preferir o assento que alcançou a última sessão da equipe.
    for car in cars:
        for c in t.versions:
            u=car.units.get(c)
            if u is not None and u.hp>0 and not getattr(u,'broken',False):
                continue
            order=car.orders.get(c)
            reason=car.block.get(c,'')
            if attended and car.mech_failed:
                return 'quebra sem reposição',c,'falha'
            if not t.versions[c]:
                return 'componente sem projeto',c,reason
            if (any(k==c for _,k in t.waiting) or
                (order and order.source=='fabrica') or
                any(x.c==c and x.source=='fabrica' for x in t.pending)):
                return 'fila de fabricação',c,reason
            if reason in ('caixa','teto'):
                return 'custo',c,reason
            return 'estoque',c,reason or 'sem reserva utilizável'
    raise AssertionError('sem componente ausente')

class Audit(sim.Audit):
    def before(self,t,drivers,gp):
        super().before(t,drivers,gp)
        self.seats=[0,0]
        t.block88=False
    def session(self,t,car,gp,seat,j,*args):
        self.seats[seat]=j+1
        super().session(t,car,gp,seat,j,*args)
    def after(self,t,gp):
        n=self.attended
        if n<4:
            code,detail=sim.classify(t,self,n)
            cause=['caixa','insolvência','peça ou carro','piloto','outra','outra'][code]
            sub=component=block=''
            if t.block88:
                cause,detail='limite de 3 GPs','logistica'
            elif getattr(t,'cap88',False):
                cause,detail='outra','teto_logistica'
            elif code==2:
                cars=[c for i,c in enumerate(t.cars[:self.drivers]) if self.seats[i]==n]
                sub,component,block=part(t,cars,n)
            for s in sim.SESSIONS[n:]:
                events.append((t.year,t.id,t.c,gp+1,s,cause,detail,sub,component,block))
        super().after(t,gp)

def interest_tracker():
    team=simulate.Team
    posted=Counter()
    invoice,settle=team.invoice,team.settle
    def post(t,kind,amount,*args,**kwargs):
        invoice(t,kind,amount,*args,**kwargs)
        if kind=='parcela' and amount:
            cumulative=t.audit['D_juros']
            interest=cumulative-posted[t.year,t.id]
            posted[t.year,t.id]=cumulative
            t.due[-1]['interest007']=interest
    def pay(t,day):
        before=[(o,o['valor']) for o in t.due if o.get('interest007')]
        settle(t,day)
        for o,amount in before:
            remaining=o['valor'] if any(x is o for x in t.due) else 0
            paid=min(amount-remaining,o['interest007'])
            o['interest007']-=paid
            interest_paid[t.year,t.id]+=paid
    team.invoice,team.settle=post,pay

def world(i):
    global events,interest_paid
    events=[]
    interest_paid=Counter()
    seed=530000+i
    sim.Audit=Audit
    sim.arm='87'
    sim.stage='dados'
    if arm=='88':
        import finance
        finance.install()
    interest_tracker()
    with tempfile.TemporaryDirectory(dir=root) as tmp:
        sim.ROOT=Path(tmp)
        sim.world(i)
        folder=sim.ROOT/'dados/87'/str(seed)
        if arm=='87':
            original=prior/'dados/87'/str(seed)
            for f in original.iterdir():
                assert f.read_bytes()==(folder/f.name).read_bytes(),f.name
            folder=sim.ROOT/'trace'
            folder.mkdir()
        if arm=='88':
            assert len(finance.ledger)==100800
            pd.DataFrame(finance.ledger,columns='ano equipe divisao gp custo negativo juros faturas distancia bloqueado viajou teto pico_intervalo'.split()).to_csv(folder/'logistica.csv.zst',index=False)
        trace=pd.DataFrame(events,columns='ano equipe divisao gp sessao causa detalhe subcausa componente bloqueio'.split())
        trace.to_csv(folder/'faltas.csv.zst',index=False)
        pd.DataFrame([(y,t,interest_paid[y,t]) for y in range(1,101) for t in range(42)],
                     columns=['ano','equipe','juros_emprestimos']).to_csv(folder/'juros.csv.zst',index=False)
        dest=root/'dados'/arm/str(seed)
        if stage=='replay':
            assert {f.name:f.read_bytes() for f in folder.iterdir()}=={f.name:f.read_bytes() for f in dest.iterdir()}
        else:
            dest.parent.mkdir(parents=True,exist_ok=True)
            folder.rename(dest)
        print('OK',arm,stage,seed,len(events),flush=True)

if __name__=='__main__':
    arm,stage,start=sys.argv[1:]
    assert __debug__ and arm in ('87','88') and start in ('1','3','5','7')
    assert stage=='dados' or (stage=='replay' and arm=='88' and start=='1')
    if arm=='88' and start!='1':
        assert (root/'logs/PORTAO').read_text().startswith('PASSOU')
    with sim.engine.ProcessPoolExecutor(2) as pool:
        list(pool.map(world,[int(start),int(start)+1]))
