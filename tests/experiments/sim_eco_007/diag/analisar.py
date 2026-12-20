from pathlib import Path
import sys
import pandas as pd
out=Path(__file__).resolve().parent
sys.path.insert(0,str(out.parent))
import pair
from pair import simulate as s,race
def save(x,name):
    x.to_csv(out/(name+'.csv'),index=False)
def read(name):
    return pd.read_csv(out/(name+'.csv.zst'))
F=[];A=[];B=[]
for seed in range(530001,530009):
    for arm in [87,88]:
        p=out.parent/'dados'/str(arm)/str(seed)
        f=pd.read_csv(p/'faltas.csv.zst').query('sessao=="GP"').copy()
        assert not f.duplicated(['ano','gp','equipe']).any()
        F.append(f.assign(braco=arm,semente=seed,bloco=(f.gp-1)//8+1))
    a=pd.read_csv(p/'anual.csv.zst',usecols='year id category viagens faturado88 D_pneus D_marketing marketing_pago D_logistica passivo_inicial88 D_juros88 incorrido88 spent cap gps opening cash'.split()).fillna(0)
    A.append(a.assign(semente=seed))
    ages=pd.read_csv(p/'ausencias.csv.zst').query('sessao=="GP"').set_index(['equipe','ano','gp']).atraso.to_dict()
    for team,l in pd.read_csv(p/'logistica.csv.zst').groupby('equipe'):
        due=[];starts=[];last=-1
        for v in l.sort_values(['ano','gp']).itertuples():
            day=365*(v.ano-1)+race.DAYS[v.gp-1]
            due=[x for x in due if day-x[0]<120]
            if v.viajou:due.append((day+30,v.custo,v.ano,v.gp))
            if not v.negativo: starts=[]
            else:
                age=ages.get((team,v.ano,v.gp),119)
                starts+=[x for x in due if last<x[0]<=day]
                starts=[x for x in starts if day-x[0]<=min(119,age) and
                        sum(y[1] for y in due if x[0]<=y[0]<=day)>=v.negativo]
                if v.bloqueado:
                    assert starts,(seed,v,age)
                    B.append([seed,team,v.ano,v.divisao,v.gp,v.negativo,v.juros,v.custo*3,age,
                        day-starts[-1][0],day-starts[0][0],'|'.join(f'{y}/{g}' for d,c,y,g in starts)])
            last=day
b=pd.DataFrame(B,columns='semente equipe ano divisao gp principal juros limite atraso minimo maximo origens'.split())
save(b,'bloqueios')
f=pd.concat(F)
assert f.groupby('braco').size().tolist()==[73011,70851]
save(f.groupby(['braco','divisao','bloco','causa','detalhe']).size().reset_index(name='faltas'),'contagem')
z=f.query('braco==88')
k=['semente','ano','equipe','gp']
assert len(b.merge(z.query('causa=="limite de 3 GPs"'),on=k))==len(b)==15029
save(z.groupby(['divisao','componente','subcausa','bloqueio']).size().reset_index(name='faltas'),'componentes')
a=pd.concat(A)
def price(r):
    i='BSG'.index(r.category)
    m=(1,3,8)[i]
    kit=sum(s.cost(v*m,r.year)*n for v,n in zip((2950,2800,2385,2800,2950),(2,2,3,4,4)))
    return kit,s.m.logistics_cost(r.category,'E1',25*m*s.M,r.year),s.cost(25*m*1e6*(.05,.075,.10)[i]/24,r.year)
a['kit'],a['e1'],a['m0']=zip(*(price(r) for r in a.itertuples()))
assert (a.D_pneus%a.kit==0).all()
a=a.assign(kits=a.D_pneus/a.kit,equivalente=a.faturado88/a.e1,marketing=a.D_marketing/a.m0,heranca=a.passivo_inicial88/a.e1,juros=a.D_juros88/a.e1,margem=(a.cap-a.spent)/a.cap,integral=a.gps==24)
save(a.groupby(['category','integral']).agg({'id':'size',**{x:'mean' for x in 'kits equivalente viagens marketing marketing_pago heranca juros margem'.split()}}).reset_index(),'cobertura')
v=read('despacho')
check=b.query('semente==530002 and ano<=8').merge(v,on=k[1:])
assert check.idade.between(check.minimo,check.maximo).all()
print('idades validadas',len(check))
print(b.assign(exata=b.minimo==b.maximo,efeito=b.principal<=b.limite,ant=b.origens.str.split('/').str[0].astype(int)<b.ano).groupby('divisao').agg({'gp':'size','exata':'sum','efeito':'sum','minimo':'mean','maximo':'mean','ant':'sum'}))
print(f.groupby(['braco','divisao','bloco']).size().unstack())
print(z.groupby(['causa','bloco']).size().unstack(),z.groupby(['causa','detalhe']).size())
print(z.groupby(['componente','divisao']).size().unstack())
print(z.groupby(['subcausa','divisao']).size().unstack())
# Associação por tipo e GP, sem imputar o assento ausente.
links=[]
for seed,g in z[z.componente.notna()].groupby('semente'):
    e=pd.read_csv(out.parent/f'dados/88/{seed}/eventos.csv.zst',usecols='ano id gp carro dia componente etapa origem'.split()).rename(columns={'id':'equipe'})
    keys=['ano','equipe','gp','componente']
    e=e[e.etapa!='teste']
    e['pedido']=e.dia.astype(str)+'/'+e.carro.astype(str)+'/'+e.etapa+'/'+e.origem
    hit=e.merge(g[keys],on=keys).groupby(keys).pedido.agg('|'.join)
    links.append(g.merge(hit,on=keys,how='left'))
h=pd.concat(links)
save(h,'vinculos')
print(h.assign(p=h.pedido.notna(),prev=h.pedido.str.contains('prevencao',na=False)).groupby(['subcausa','divisao'])[['p','prev']].sum())
u=read('pecas')
u['prazo']=u.prazo_fab<=u.janela
u['fundos']=u.verba_preventiva>=u.custo_fab
u['capacidade']=(u.livres>0)&(u.vagas>0)
u['conjunto']=u.prazo&u.fundos&u.capacidade
u['em_sessao']=u.sessoes>0
u['sem_indicio']=(u.estoque_pre+u.futuro_pre+u.pedido_pre+u.preventiva_emitida==0)
print(u.groupby('subcausa')['prazo fundos capacidade conjunto em_sessao sem_indicio'.split()].sum().to_string())
save(u.groupby(['divisao','carro','componente','subcausa']).size().reset_index(name='n'),'assentos')
ids=['ano','equipe']
o=read('abertura').set_index(ids)
v['indice']=v.index
v=v.join(o[['caixa','livre','compromisso','saidas','recebido','herdado']],on=ids,rsuffix='_0')
v['proj']=v.caixa_0-v.compromisso_0
v['desvio']=v.saidas-v.saidas_0+v.compromisso-v.compromisso_0
v['entradas']=v.recebido-v.recebido_0
v['saldo']=v.caixa-v.compromisso
assert (v.saldo==v.proj+v.entradas-v.desvio).all()
v['ausente']=v.causa!='presente'
v['sem']=~v.groupby(ids).ausente.transform('max')
first=v[v.ausente].drop_duplicates(ids)
pairs=[]
for i,x in first.iterrows():
    pool=v[v['sem']&(v.divisao==x.divisao)&(v.ano==x.ano)&(v.gp==x.gp)]
    if len(pool):
        pairs.extend([x.copy(),pool.loc[(pool.caixa_0-x.caixa_0).abs().idxmin()].copy()])
save(pd.DataFrame(pairs),'pares')
d=read('desembolsos')
d=d[d.depois<d.antes].merge(first[ids+['indice','causa']],on=ids,suffixes=('','_fim'))
d=d[d.indice<=d.indice_fim]
d['invade']=(d.antes>=d.reserva)&(d.depois<d.reserva)
d['abaixo']=d.depois<d.reserva
save(d.groupby(['causa','item','funcao','linha']).agg({'valor':'sum','invade':'sum','abaixo':'sum','ano':'size'}).reset_index(),'decisoes')
t=v[v.causa.isin(['caixa','insolvência'])]
print('pneus',len(t), (t.caixa<t.preco_pneu).sum(),(t.caixa==0).sum(),(t.teto>=t.preco_pneu).sum(),(t.negativo>0).sum(),(t.vencido>0).sum())
print('primeiras',len(first),len(pairs)//2)
print(first.assign(deficit=first.proj<0).groupby('causa').agg({'deficit':['sum','size']}))
p=pd.DataFrame(pairs)
x=p.iloc[::2].causa.isin(['caixa','insolvência']).to_numpy()
for r in [p.iloc[::2][x],p.iloc[1::2][x]]:
 print(len(r),r['proj saldo livre caixa entradas desvio obrigacoes discricionario industrial gasto_pneus gasto_log gasto_juros'.split()].div(r.preco_pneu,axis=0).mean().round(2).to_dict())
print(p.iloc[::2][x].head(2).T)
debits=read('desembolsos')
last=debits[debits.antes>debits.depois].merge(t[ids+['gp','indice']],on=ids,suffixes=('','_gp'))
last=last[last.indice<=last.indice_gp].drop_duplicates(ids+['gp'],keep='last')
save(last,'ultimo')
print(last.groupby(['funcao','item']).size())
print(p.query('ano==5 and divisao=="B" and gp==23')[['equipe','causa','proj','saldo','caixa','obrigacoes','industrial','entradas']])
for r in [p.iloc[::2][~x],p.iloc[1::2][~x]]:
 print(r['proj saldo livre caixa entradas desvio obrigacoes discricionario industrial'.split()].div(r.preco_pneu,axis=0).mean().round(2))
print(b.query('divisao=="B" and minimo==maximo').head(1).to_string())
q=[]
for seed in range(530001,530009):
    log=pd.read_csv(out.parent/f'dados/88/{seed}/logistica.csv.zst')
    q.append(log.assign(semente=seed).merge(z[z.detalhe=='caixa_pneus'][k],on=k))
q=pd.concat(q)
assert len(q)==26648 and q.viajou.eq(1).all()
print(q.assign(devedor=q.negativo>0,pendente=q.juros>0).groupby('divisao').agg({'ano':'size','devedor':'sum','pendente':'sum'}))
print(a[['faturado88','D_logistica','incorrido88','D_juros88','passivo_inicial88']].sum())
print('anos com herança', (a.passivo_inicial88>0).sum())
