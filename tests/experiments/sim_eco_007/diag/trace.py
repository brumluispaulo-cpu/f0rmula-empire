"""Somente 530002, anos 1–8. Observação sem escrita no estado econômico."""
from pathlib import Path
import sys,tempfile,math,inspect
from collections import Counter
import pandas as pd
import numpy as np
out=Path(__file__).resolve().parent
base=out.parent
sys.path.insert(0,str(base))
import pair,finance
from pair import sim,race,simulate
import prevention as pv, model as m, sourcing
seed=530002
n=8
src=base/'dados/88'/str(seed)
finance.install()
pair.interest_tracker()
r=sim.engine
r.model.ARM='F123'
r.model.COMPLETE=r.model.OPENING86=True
r.model.EXCLUDED=sim.market.EXCLUDED
sim.market.reset(seed)
sim.market.record,sim.market.close=sim.record,sim.close
sim.presence=bytearray([255])*100800
sim.inputs,sim.missing,pair.events=[],[],[]
sim.qualities,sim.failures,pair.interest_paid=Counter(),Counter(),Counter()
T=simulate.Team
begin,spend,plan=T.begin,T.spend,T.plan
opens,visits,physical,decisions,plans=[],[],[],[],[]
signals,loads,failed,preps={},{},{},{}
def key(t):return (t.year,t.id)
def cash(t):
    return dict(caixa=t.cash,teto=t.cap-t.spent-t.protected,livre=t.cash-t.reserve,
        reserva=t.reserve,compromisso=t.commitment,protegido=t.protected,recebido=t.inflow,
        saidas=t.outflow,credito=t.borrowed,vencido=sum(o['valor'] for o in t.due),
        faturas=sum(v for _,v in t.bills),negativo=t.negative,juros=t.fees,
        idade=t.last88-t.since if t.since is not None else -1)
def opening(t,y):
    begin(t,y)
    state=t.locks()
    opens.append(dict(ano=y,equipe=t.id,divisao=t.c,inicial=t.before,herdado=t.audit['passivo_inicial88'],
        e1=state['e1']*24,pneus=t.tyre_price*24,marketing=state['marketing'][0]*24,
        combustivel=t.fuel*24,salarios=12*t.wage,manutencao=12*t.maintenance,
        parcelas=sum(min(12,v[1])*v[2] for v in t.loans),**cash(t)))
def monthly(t,mo,paid=False):
    plan(t,mo,paid)
    if paid:
        plans.append(dict(ano=t.year,equipe=t.id,mes=mo+1,dia=race.FIRST[mo],**cash(t)))
def debit(t,amount,inside=True,item=None):
    frame=sys._getframe(1)
    before=t.cash
    ok=spend(t,amount,inside,item)
    if ok and amount:
        decisions.append((t.year,t.id,t.last88-365*(t.year-1),len(visits),item or 'vencidos',
            frame.f_code.co_name,frame.f_lineno,amount,before,t.cash,t.reserve,t.commitment,t.cap-t.spent-t.protected))
    return ok
T.begin,T.plan,T.spend=opening,monthly,debit
prepare=pv.prepare
def watch(t,gp,days,day):
    day0=days[0]-.5
    free=m.slots(t.f['fabrica'])-sum(x>day for x in t.factory)
    floor=t.minimum(day,gp)
    store=t.spares+t.pending
    state=dict(stock=store,cars=t.cars,days=days,km_gp=495,duration={})
    tech=t.skill[2]
    for c in t.versions:
        if t.versions[c]:
            state['duration'][c]=pv.costs(t,c)[2]*(1,1.1,1.2)[t.i]*(1-.004*(tech['velocidade']-50))
    candidates={(i,c) for i,c,_ in m.prevention_orders(state,day)}
    for i,car in enumerate(t.cars):
        for c in t.versions:
            u=car.units.get(c)
            hp=u.hp if u else 0
            life=hp/(495*u.rate) if u else 0
            fab,units,_=pv.costs(t,c)
            price=t.cost(fab+15000*max(0,units-t.materials))
            dur=state['duration'].get(c,999)
            k=(t.year,t.id,i,c)
            if life<=1 and k not in signals: signals[k]=gp+1
            if life>1:signals.pop(k,None)
            preps[k]=dict(dia_pre=day,janela=day0-day,vida_gp=life,alerta_desde=signals.get(k,0),
                previsivel=int(life<=1),candidato=int((i,c) in candidates),livres=free,
                vagas=sourcing.capacity(t)-sourcing.occupied(t),custo_fab=price,prazo_fab=dur,
                verba_bruta=t.available(),verba_preventiva=pv.funds(t,floor),compra_liberada=int(c not in m.EXCLUDED),
                preco_novo=t.new[c]['price']+t.new[c]['freight'] if c in t.new else -1,
                pedido_pre=int(c in car.orders),estoque_pre=sum(v.c==c and v.hp>0 and v.ready<=day0 for v in store),
                futuro_pre=sum(v.c==c and v.hp>0 and v.ready>day0 for v in store))
    prepare(t,gp,days,day)
    for i,car in enumerate(t.cars):
        for c in t.versions:
            preps[t.year,t.id,i,c]['preventiva_emitida']=sum(u.c==c and u not in store for u in t.spares)
pv.prepare=watch
manifest=race.manifest
def load(t,cap):
    units=manifest(t,cap)
    loads[key(t)]=Counter(u.c for u in units)
    return units
race.manifest=load
class Trace(pair.Audit):
    def before(self,t,drivers,gp):
        super().before(t,drivers,gp)
        loads[key(t)]=Counter()
        failed[key(t)]={}
        self.row=dict(ano=t.year,equipe=t.id,divisao=t.c,gp=gp+1,dia=race.DAYS[gp],preco_pneu=t.tyre_price,
            gasto_pneus=t.audit.get('D_pneus',0),gasto_log=t.audit.get('D_logistica',0),
            gasto_juros=t.audit.get('D_juros88',0),marketing=t.audit.get('D_marketing',0),
            obrigacoes=sum(t.audit.get(x,0) for x in ['D_manutencao','D_principal','D_juros']+['D_'+x for x in m.ROLES]),
            discricionario=sum(t.audit.get('D_'+x,0) for x in ['obras','testes','projetos','contratacoes','marketing']),
            industrial=sum(t.audit.get('D_'+x,0) for x in ['fabricacao','externa','materiais','reparos']),
            **cash(t))
    def session(self,t,car,gp,seat,j,*args):
        super().session(t,car,gp,seat,j,*args)
        if args[-2]:failed[key(t)][seat]=args[-2]
    def after(self,t,gp):
        super().after(t,gp)
        n=self.attended
        row=self.row
        row.update(sessões=n,causa=pair.events[-1][5] if n<4 else 'presente',viagem=int(t.audit['viagens']>self.travel),
                   pilotos=self.drivers,ativos=sum(c.paid for c in t.cars),frete=t.logistics)
        visits.append(row)
        if row['causa']!='peça ou carro':return
        _,_,_,_,_,_,detail,sub,c,reason=pair.events[-1]
        i=next(i for i in range(min(2,self.drivers)) if self.seats[i]==n)
        car=t.cars[i]
        u=car.units.get(c)
        assert not u or u.hp<=0 or getattr(u,'broken',False)
        o=car.orders.get(c)
        available=[v for v in t.spares if v.c==c and v.hp>0 and v.ready<=t.cutoff]
        late=[v for v in t.spares+t.pending if v.c==c and v.hp>0 and v.ready>t.cutoff]
        hit=failed[key(t)].get(i,'')
        physical.append(dict(ano=t.year,equipe=t.id,divisao=t.c,gp=gp+1,carro=i+1,componente=c,
            subcausa=sub,bloqueio=reason,sessoes=n,quebra=hit,origem_ordem=o.source if o else '',
            atraso_ordem=o.ready-t.cutoff if o else 0,prontas=len(available),tardias=len(late),
            transportadas=loads[key(t)][c],na_pista=sum(v.c==c for v in t.cargo),
            trocas=sum(v[2]==c for v in car.swaps),fila=sum(k==c for _,k in t.waiting),
            **preps[t.year,t.id,i,c]))
with tempfile.TemporaryDirectory() as path:
    path=Path(path)
    r.metrics.start(path)
    with r.z.open(path/'ev.zst','wb') as stream:
        obs=Trace(stream)
        rows=list(r.world(seed,0,n,obs,'V2','C3'))
    r.metrics.finish()
    print('Linhas anuais',len(rows))
    actual=pd.DataFrame(obs.rows).fillna(0)
    ref=pd.read_csv(src/'anual.csv.zst',low_memory=False).query('year<=@n').fillna(0).reset_index(drop=True)
    assert not set(actual)-set(ref)
    for col in ref.select_dtypes("object"):
        actual[col]=actual[col].astype(str)
        ref[col]=ref[col].astype(str)
    pd.testing.assert_frame_equal(actual.reindex(columns=ref.columns,fill_value=0),ref,check_dtype=False,rtol=1e-14,atol=1e-12)
    assert bytes(sim.presence[:n*1008])==(src/'presenca.bin').read_bytes()[:n*1008]
    print('Anual completo compatível, presença idêntica')
    for name,data in [('faltas',pair.events),('logistica',finance.ledger)]:
        ref=pd.read_csv(src/(name+'.csv.zst'),keep_default_na=False).query('ano<=@n').reset_index(drop=True)
        pd.testing.assert_frame_equal(pd.DataFrame(data,columns=ref.columns),ref,check_dtype=False,check_exact=True)
        print(name,len(ref),'iguais')
    with r.z.open(path/'ev.zst','rb') as f, r.z.open(src/'eventos.csv.zst','rb') as g:
        b=f.read()
        assert b==g.read(len(b))
        print('Eventos iguais, bytes',len(b))
for name,data in [('abertura',opens),('despacho',visits),('pecas',physical),('mensal',plans)]:
    pd.DataFrame(data).to_csv(out/(name+'.csv.zst'),index=False)
pd.DataFrame(decisions,columns='ano equipe dia indice item funcao linha valor antes depois reserva compromisso margem'.split()).to_csv(out/'desembolsos.csv.zst',index=False)
