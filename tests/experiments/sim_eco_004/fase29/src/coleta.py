"""Observador sem escrita nas equipes, sem RNG e sem transações."""
from collections import Counter,defaultdict
from pathlib import Path
import pandas as pd
rows=defaultdict(Counter)
causes=defaultdict(Counter)
active={}
samples={}
missed=defaultdict(set)
made=defaultdict(set)
def key(t):return t.seed,t.year,t.c,t.id
def valid(t):return sum(map(bool,t.versions.values()))
def opening(t):
    r=rows[key(t)]
    r['abertura_validos']=valid(t)
    r['materiais_abertura']=t.materials
def start(t,c,day,duration):
    r=rows[key(t)]
    r['inicios']+=1
    r['dias_previstos']+=duration
    active[t.id,t.year,c]=day
    if c=='assoalho':r['inicios_assoalho']+=1
def finish(t,c,day):
    r=rows[key(t)]
    r['conclusoes']+=1
    r['dias_dev']+=day-active.pop((t.id,t.year,c))
def make(t,c,duration):
    r=rows[key(t)]
    r['fabricadas']+=1
    r['dias_fab']+=duration
    made[key(t)].add(c)
def first(t,gp):
    if gp:return
    import race
    r=rows[key(t)]
    r['carros_GP1']=sum(race.complete(t,car) for car in t.cars)
    r['dupla_GP1']=int(r['carros_GP1']==2)
    r['validos_GP1']=valid(t)
    r['total_tipos']=len(t.versions)
    r['projeto_assoalho_GP1']=int(bool(t.versions['assoalho']))
    r['materiais_GP1']=t.materials
    r['caixa_GP1']=t.cash
    r['livre_GP1']=max(0,t.cash-t.reserve-1)
    r['fab_GP1']=max(0,t.available())
    r['dev_GP1']=0 if t.due or t.recovery or not t.staff[0] else max(0,min(t.budget[0],t.available(),r['livre_GP1']))
def daily(t,stock,busy,cap,levels,day):
    import engineering
    r=rows[key(t)]
    r['ocup_fab']+=busy
    r['cap_fab']+=cap
    r['cap_dev']+=sum(levels)
    r['ocup_dev']+=sum(task[0]>day for task in t.jobs.values())
    r['mat_dia']+=t.materials
    if day==364:
        r['validos_fim']=valid(t)
        r['projeto_assoalho_fim']=int(bool(t.versions['assoalho']))
def decision(t,car,c,day,gp,slots,cap,units,fab,duration,assembly,result):
    import sourcing as src
    r=rows[key(t)]
    v=bool(t.versions[c])
    slots_ok=slots<cap
    time_ok=duration+assembly<=gp-day
    price=t.cost(fab+15000*max(0,units-t.materials))
    material=t.materials>=units
    cash=t.cash>=price
    budget=t.available()>=price
    ready=v and slots_ok and cash and material
    r['decisoes']+=1
    if result=='inicio':
        r['atendidas']+=1
        return
    reason=('sem_projeto' if not v else 'sem_posto' if not slots_ok else
            'prazo' if not time_ok else 'almoxarifado' if result=='almoxarifado' else
            'caixa' if not cash else 'teto' if not budget else 'sem_bloqueio')
    r[reason]+=1
    h=causes[t.c,c]
    h[reason]+=1
    h['sem_material_em_estoque']+=int(not material)
    if ready:
        r['quatro']+=1
        r['quatro_'+reason]+=1
        h['quatro']+=1
        missed[key(t)].add(c)
        if time_ok and budget:
            r['com_prazo_e_teto']+=1
            if result!='almoxarifado':r['sem_justificativa']+=1
        k=(*key(t),reason)
        samples.setdefault(k,[day,gp,car.uid%2+1,c,t.cash,t.available(),price,t.materials,units,cap-slots,duration+assembly,src.occupied(t),src.capacity(t)])
def save(tmp):
    dest=tmp/'equipe.csv'
    for k,r in rows.items():
        r['tipos_sem_inicio_no_ano']=len(missed[k]-made[k])
    def frame(d,cols):
        return pd.DataFrame([dict(zip(cols.split(),k))|dict(r) for k,r in d.items()]).fillna(0)
    a=frame(rows,'seed ano categoria equipe')
    for field in 'inicios_assoalho sem_justificativa sem_bloqueio com_prazo_e_teto quatro quatro_prazo quatro_teto quatro_almoxarifado sem_posto prazo caixa teto almoxarifado sem_projeto atendidas'.split():
        if field not in a:a[field]=0
    assert len(a)==4200 and (a.decisoes==a['atendidas sem_projeto sem_posto prazo almoxarifado caixa teto sem_bloqueio'.split()].sum(axis=1)).all()
    a.to_csv(dest,index=False)
    frame(causes,'categoria tipo').to_csv(tmp/'bloqueios.csv',index=False)
    pd.DataFrame([[*k,*v] for k,v in samples.items()],columns='seed ano categoria equipe motivo dia proximo_gp carro tipo caixa margem preco materiais necessarios postos dias_com_montagem ocupacao capacidade'.split()).to_csv(tmp/'amostras.csv',index=False)
