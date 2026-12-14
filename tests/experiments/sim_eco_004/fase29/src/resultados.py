"""Consolidação dos checkpoints, sem executar a simulação."""
from pathlib import Path
import sys,os,hashlib
import numpy as np
import pandas as pd
import analyze, model
from verify import validate
from installed import summarize
root=Path('fase29')
preview='--preview' in sys.argv
out=Path('/tmp/v29') if preview else root/'entrega/tabelas'
out.mkdir(exist_ok=True,parents=True)
analyze.OUT=out
def save(name,rows):
    pd.DataFrame(rows).to_csv(out/(name+'.csv'),index=False,float_format='%.12g')
def verify(p):
    for l in (p/'SHA256SUMS').read_text().splitlines():
        h,k=l.split()
        assert hashlib.sha256((p/k).read_bytes()).hexdigest()==h
def read(p,name):return pd.read_csv(p/(name+'.csv.zst'),low_memory=False).fillna(0)
def div(a,b):return a/b if b else np.nan
def session(d):return d.filter(regex='^ausencia_m1_').sum(axis=1)
def totals(d,pattern):return d.filter(regex=pattern).sum(axis=1)
modes=['T3','T4']+[arm for arm in ('EXP-A','EXP-B','EXP-AB') if not preview or (root/'replay'/arm/'530002').exists()]
annual=[];health=[];parts=[];absent=[];first=[];digests=[];worlds=[];d85=[];proof=[];freights=[];logs=[];coverage=[];assembly=[];failures=[];wins=[]
for arm in modes:
    t4=arm=='T4'
    for seed in range(530001,530041 if t4 and not preview else 530003):
        p=(Path('fase28') if t4 else root)/'dados'/arm/str(seed)
        if preview and not p.exists():continue
        verify(p)
        pending=arm=='EXP-AB' and seed==530001
        if not t4 and not pending:
            ref=Path('fase27/dados/T3')/str(seed) if arm=='T3' else root/'replay'/arm/str(seed)
            verify(ref)
            if arm!='T3':
                for f in p.iterdir():assert f.read_bytes()==(ref/f.name).read_bytes()
            refhash={k:h for h,k in map(str.split,(ref/'SHA256SUMS').read_text().splitlines())} if arm=='T3' else dict(pd.read_csv(ref/'originais.csv').values)
            for k,h in pd.read_csv(p/'originais.csv').values:
                assert refhash[k]==h
                proof.append([arm,seed,k,h,refhash[k]])
        digests.append([arm,seed,hashlib.sha256((p/'SHA256SUMS').read_bytes()).hexdigest()])
        d=read(p,'anual');validate(d)
        assert d.seed.eq(seed).all() and (session(d)+d.sessoes==96).all()
        d['arm']=arm
        d['compras']=totals(d,'^(normal|expresso|usada|emergencia)_unidades$')
        d['obtidas']=d.compras+d.fabrica_unidades
        d['gasto_externo']=totals(d,'^D_externa$')
        d['sessoes_faltantes']=session(d)
        d['abaixo99']=(d.sessoes<96).astype(int)
        d['equipes']=1
        d['nivel']=d.category.map({'B':0,'S':1,'G':2})
        nxt=d.sort_values(['id','year']).groupby('id').nivel.shift(-1)
        d['promocoes']=(nxt>d.loc[nxt.index,'nivel']).astype(int)
        d['rebaixamentos']=(nxt<d.loc[nxt.index,'nivel']).astype(int)
        for k in ['cash','debt','expenses','income','D_fabricacao','gasto_externo']:
            d[k+'_real']=d[k]/(100*1.03**(d.year-1))
        health.append(d['arm seed year id category rank points gps age0 profile cohort early crisis ever_crisis gold high new_people staff drivers'.split()])
        keys=['year','category']
        cols='equipes gps starts sessoes sessoes_faltantes abaixo99 compras obtidas fabrica_unidades D_fabricacao gasto_externo cash_real debt_real expenses_real income_real D_fabricacao_real gasto_externo_real crisis failure projects promocoes rebaixamentos novas_ofertadas'.split()
        cols+=['sessao_'+str(i) for i in range(4)]
        extra='D_materiais D_logistica transportadas viagens vendidas_materiais emergencia_unidades ofertadas'.split()
        a=d.reindex(columns=keys+cols+extra,fill_value=0).groupby(keys).sum()
        if t4:
            b=read(p,'temporadas').set_index(keys)
            for k in cols[-4:]+['D_materiais','emergencia_unidades','vendidas_materiais']:a[k]=b[k] if k in b else 0
            a['D_logistica']=b.consumo_logistica
            a['inicios']=b.iniciados
            a[['ofertadas','viagens','transportadas']]=np.nan
            types=read(p,'componentes')[['categoria','tipo','fabrica']].copy()
            miss=read(p,'ausencias')
        else:
            ind=pd.read_csv(p/'industria.csv').set_index(keys)
            for k in ['compras_lote','compras_avulsas','consumo_dev','consumo_fabrica','trocas_TL1','trocas_TL2','trocas_Q','trocas_GP']+['uso_'+str(i) for i in range(7)]:
                if k not in ind:ind[k]=0
            ind['faltantes']=totals(ind,'^falta_')
            ind['compras_material']=ind.compras_lote+ind.compras_avulsas
            ind['consumo']=ind.consumo_dev+ind.consumo_fabrica
            ind['trocas_pista']=ind.trocas_TL2+ind.trocas_Q+ind.trocas_GP+a.emergencia_unidades
            ind['uso_centros']=totals(ind,'^uso_[0-6]$')
            ind['cap_centros']=totals(ind,'^cap_[0-6]$')
            assert (totals(ind,'^carga_')==a.transportadas).all()
            assert (totals(ind,'^viagens_')==a.viagens).all()
            assert ind.compras_material.sum()-ind.consumo.sum()-a.vendidas_materiais.sum()==d[d.year==100].materials.sum()
            for company in range(1,6):
                cap=(9+5*company) if arm in ('EXP-B','EXP-AB') else (5*company+5)/2
                key='E'+str(company)
                loads=[ind.get('carga_'+key+'_'+str(i),pd.Series([0])).sum() for i in (1,2)]
                peaks=[ind.get('pico_'+key+'_'+str(i),pd.Series([0])).max() for i in (1,2)]
                if arm in ('EXP-B','EXP-AB'):assert max(peaks)<=cap
                logs.append([arm,seed,key,ind.get('viagens_'+key,pd.Series([0])).sum(),cap*2,*loads,*peaks])
            actual=np.zeros(len(a),dtype="int64")
            cats="BSG"
            for cat in cats:
                base_cap=(25,75,200)[cats.index(cat)]*model.M
                rows=ind.loc[(slice(None),cat),:]
                prices=np.array([model.logistics_cost(cat,'E1',base_cap,y) for y in rows.index.get_level_values(0)])
                for firm in model.COMPANIES:
                    cost=np.array([model.logistics_cost(cat,firm,base_cap,y) for y in rows.index.get_level_values(0)])
                    q=rows.get('viagens_'+firm,pd.Series(np.zeros(len(rows),dtype="int64"))).to_numpy()
                    actual[a.index.get_indexer(rows.index)]+=cost*q
                    deflate=100*1.03**np.arange(100)
                    freights.append([arm,seed,cat,firm,q.sum(),(cost*q/deflate).sum(),(prices*q/deflate).sum(),((cost-prices)*q/deflate).sum()])
            assert np.array_equal(actual,a.D_logistica.to_numpy())
            a=a.join(ind)
            types=pd.read_csv(p/'tipos.csv')
            miss=d.groupby(keys)[d.filter(regex='^(ausencia_m1_|falta_)').columns].sum().stack().rename_axis(['year','category','motivo']).rename('n').reset_index()
            miss=miss[miss.n>0]
            if arm=='T3':
                orig=Path('fase27/referencias')/f'primeira_T3_{seed}.csv'
                g=pd.read_csv(orig) if orig.exists() else summarize(ref/'unidades.csv.zst')
            else:g=pd.read_csv(p/'primeira.csv')
            first.append(g.assign(arm=arm,seed=seed))
        types.columns=['categoria','tipo','fabricadas']
        assert types.fabricadas.sum()==a.fabrica_unidades.sum()
        assert a.sessao_3.eq(a.gps).all() and a.sessoes.eq(totals(a,'^sessao_[0-3]$')).all()
        assert miss[miss.motivo.str.startswith('falta_')].n.sum()==4200*48-a.starts.sum()
        absent.append(miss.assign(arm=arm,seed=seed))
        parts.append(types.assign(arm=arm,seed=seed))
        factory=read(p,'fabrica').groupby(['ano','divisao'])[['ocupada','capacidade']].sum()
        factory.index.names=keys
        a=a.join(factory).reset_index()
        a['logistica_real']=a.D_logistica/(100*1.03**(a.year-1))
        a['materiais_real']=a.D_materiais/(100*1.03**(a.year-1))
        if not t4:
            for cat,dc in d.groupby('category'):
                for field in dc.filter(regex='^nivel_centro_'):
                    for state,jobs in dc.groupby(dc[field]>0):
                        coverage.append([arm,seed,cat,field[13:],state,len(jobs),jobs.gps.sum(),jobs.gps.mean(),jobs.gps.eq(0).sum(),jobs.projects.sum()])
            unready=totals(d,'^falta_(?!sessao_|sem_piloto|caixa_pneu|teto_pneu|caixa_logistica|teto_logistica)')
            status=d.assign(kit=unready,kit_falhou=(unready>0).astype(int))
            a['equipe_ano_kit']=a.set_index(keys).index.map(status.groupby(keys).kit_falhou.sum())
            for cat,h in status.groupby('category'):
                assembly.append([arm,seed,cat,h.id.nunique(),h[h.kit>0].id.nunique(),h.kit_falhou.sum(),h.kit.sum(),a[a.category==cat].incompletos.sum()])
        for cat,group in d.groupby('category'):
            for yr,sub in group.groupby('year'):
                wins.append([arm,seed,cat,yr,int(sub.loc[sub['rank']==1,'id'].iloc[0]),(sub.points==sub.points.max()).sum(),sub.points.sum(),sub.points.max(),(sub.gps==0).sum()])
        annual.append(a.assign(arm=arm,seed=seed))
        sick=d.groupby('year').failure.mean()
        for y,g in d.groupby('year'):failures.append([arm,seed,y,g.crisis.sum(),g.failure.sum(),g.failure.mean(),g.failure.mean()<.1])
        worlds.append(dict(arm=arm,seed=seed,D26A=not pending,M1=d.sessoes.mean()/96,M2=d.fabrica_unidades.sum()/d.obtidas.sum(),
            M2_gasto=d.D_fabricacao.sum()/(d.D_fabricacao+d.gasto_externo).sum(),M3=d.failure.mean(),M3_ever=d.groupby('id').failure.max().mean(),pico_M3=sick.max(),anos_fora=(sick>=.1).sum(),
            crises=d.crisis.sum(),insolvencias=d.failure.sum(),compras=d.compras.sum(),fabricadas=d.fabrica_unidades.sum(),sessoes=d.sessoes.sum(),gps=d.gps.sum(),ofertas=a.novas_ofertadas.sum(),usadas=a.ofertadas.sum(min_count=1),gasto_externo=d.gasto_externo.sum()))
        for cat,x in d.groupby('category'):
            for lo,hi in ((1,5),(6,20),(21,50),(51,100)):
                y=x[x.year.between(lo,hi)].gps
                d85.append([arm,seed,cat,f'{lo:02}–{hi:02}',y.mean(),y.median(),y.median()>=22])
    print(arm,'ok',flush=True)
data=pd.concat(health,ignore_index=True)
analyze.health(data,analyze.championships(data))
w=pd.DataFrame(worlds)
if first:
    f=pd.concat(first,ignore_index=True)
    save('primeiras_instalacoes',f)
    for k in ['B','G','S','geral']:
        z=f if k=='geral' else f[f.divisao==k]
        den=z.groupby(['arm','seed']).n.sum()
        rate=z[z.origem=='fabrica'].groupby(['arm','seed']).n.sum()/den
        w=w.merge(rate.rename('M2_instalacao_'+k).reset_index(),on=['arm','seed'],how='left')
w['M1_inf']=w.gps/(4200*24)
w['M1_sup']=(w.M1_inf+3)/4
w.loc[(w.arm=='EXP-AB')&(w.seed==530001),'D26A']=None
save('mundos',w)
save('cobertura_centros',pd.DataFrame(coverage,columns=['arm','seed','category','centro','ativo_no_fechamento','equipes_ano','gps','media_gp','sem_gp','projetos_todos_centros']))
assert all(row[-1]==row[-2] for row in assembly)
save('montagem',pd.DataFrame(assembly,columns=['arm','seed','category','identidades','identidades_sem_kit','anos_sem_kit','carros_sem_kit','incompletos']))
save('classificacao',pd.DataFrame(wins,columns=['arm','seed','category','year','campea','empatadas_lider','pontos_totais','pontos_lider','equipes_sem_gp']))
save('crises',pd.DataFrame(failures,columns=['arm','seed','year','crises','insolvencias','M3','passou']))
save('D85',pd.DataFrame(d85,columns=['arm','seed','category','janela','media','mediana','atinge22']))
save('manifestos_mundos',pd.DataFrame(digests,columns=['arm','seed','sha256']))
save('determinismo',pd.DataFrame(proof,columns=['arm','seed','arquivo','sha256','controle_ou_repeticao']))
save('fretes',pd.DataFrame(freights,columns=['arm','seed','category','transportadora','viagens','custo_real','base_E1','adicional']))
save('transportadoras',pd.DataFrame(logs,columns=['arm','seed','empresa','viagens','limite_equipe','carga_1','carga_2','max_1','max_2']))
types=pd.concat(parts,ignore_index=True)
miss=pd.concat(absent,ignore_index=True)
save('ausencias',miss.groupby(['arm','seed','category','motivo']).n.sum().reset_index())
save('fabricadas',types)
t=pd.concat(annual,ignore_index=True)
if not preview:
    assert len(t)==48*300
    assert w[w.arm.str.startswith('EXP')].shape[0]==6
    assert w[w.arm.isin(['EXP-A','EXP-AB'])][['ofertas','usadas','compras','gasto_externo']].eq(0).all().all()
    assert w[w.arm.str.startswith('EXP')].sessoes.sum()==t[t.arm.str.startswith('EXP')].sessoes.sum()
for k in t.columns:
    if k.startswith(('pico_','falta_','carga_','viagens_')):t.loc[t.arm!='T4',k]=t.loc[t.arm!='T4',k].fillna(0)
def aggregate(d,keys):
    h=d.drop(columns=[k for k in ['seed','year'] if k not in keys])
    a=h.groupby(keys).sum(numeric_only=True,min_count=1)
    for k in h:
        if k.startswith(('max_','pico_')):a[k]=h.groupby(keys)[k].max()
    return a.reset_index()
def rates(a):
    for j,k in enumerate(['TL1','TL2','Q','GP']):a[k]=a['sessao_'+str(j)]/(24*a.equipes)
    a['M1']=a.sessoes/(96*a.equipes)
    a['M2']=a.fabrica_unidades/a.obtidas
    a['M2_gasto']=a.D_fabricacao/(a.D_fabricacao+a.gasto_externo)
    a['M3']=a.failure/a.equipes
    a['uso_fabrica']=a.ocupada/a.capacidade
    a['gps_media']=a.gps/a.equipes
    for k in ['cash','debt','income','expenses','logistica','materiais']:a[k+'_medio']=a[k+'_real']/a.equipes
    if 'inicios' in a and 'uso_centros' in a:
        for k in ['estoque','materiais']:a[k+'_diario']=a[k]/(365*a.equipes)
        a['centros']=a.uso_centros/a.cap_centros
        a['fracao_sem_dupla']=a.sem_dupla/(24*a.equipes)
        a['extras_viagem']=a.transportadas/a.viagens
        a['extras_gp']=a.transportadas/(24*a.equipes)
        a['trocas_gp']=a.trocas_pista/(24*a.equipes)
    return a
save('categorias_mundos',rates(aggregate(t,['arm','seed','category'])))
save('temporadas',rates(aggregate(t[t.seed<=530002],['arm','category','year'])))
paired=t[t.seed<=530002]
allcats=pd.concat([aggregate(paired,['arm','category']),aggregate(t[t.arm=='T4'],['arm','category']).assign(arm='T4_40')],ignore_index=True)
save('categorias',rates(allcats))
save('geral',rates(aggregate(paired,['arm'])))
if first:
    center=[]
    for _,r in allcats[~allcats.arm.str.startswith('T4')].iterrows():
        for i,k in enumerate(('aero','carroceria','potencia','hibrido','transmissao','chassi','auxiliares')):
            u=r['uso_'+str(i)];c=r['cap_'+str(i)]
            center.append([r.arm,r.category,k,u,c,div(u,c)])
    save('centros',pd.DataFrame(center,columns=['arm','category','centro','ocupacao','capacidade','utilizacao']))
    diff=[]
    for cat,block in paired.groupby('category'):
        if len(block.arm.unique())<5:continue
        for seed,vals in block.groupby('seed'):
            a=rates(aggregate(vals,['arm'])).set_index('arm')
            for k in ['M1','M2','M3','GP','fabrica_unidades','compras','sem_dupla','faltantes','uso_fabrica','centros','extras_viagem','trocas_pista','inicios','projects','cash_medio','debt_medio','logistica_medio','crisis','failure']:
                x=a[k];base=x['T3'];aa=x['EXP-A'];bb=x['EXP-B'];both=x['EXP-AB']
                diff.append([seed,cat,k,aa-base,bb-base,both-base,both-aa,both-bb,both-aa-bb+base])
    save('contrastes',pd.DataFrame(diff,columns=['seed','category','indicador','A_T3','B_T3','AB_T3','AB_A','AB_B','interacao']))
print('Conferido',len(w),'mundos',len(t),'linhas')
z=pd.read_csv(out/'D85.csv')
m=pd.read_csv(out/'metas.csv')
flags=[]
for arm in [*modes,'T4_40']:
    sub=w[w.arm==arm] if arm!='T4_40' else w[w.arm=='T4']
    if arm=='T4':sub=sub[sub.seed<=530002]
    if sub.empty:continue
    r=sub[['arm','seed','D26A']].assign(M1=sub.M1>=.99,M2=sub.M2>=.50,M3=sub.pico_M3<.10).merge(m,on=['arm','seed'])
    for k in r.columns[2:]:
        flags.append([arm,k,r[k].sum(),len(sub),r[k].mean()])
    v=z.merge(sub[['arm','seed']],on=['arm','seed'])
    for j,h in v[v.category=='B'].groupby('janela'):
        flags.append([arm,'D85_'+j,h.atinge22.sum(),len(sub),h.mediana.median()])
save('semaforo',pd.DataFrame(flags,columns=['arm','indicador','aprovados','mundos','fracao_ou_mediana_D85']))
if not preview:
    import re
    checks=[]
    def ok(name,n,unit):
        checks.append([name,n,unit,'Passou'])
    evidence=root/'evidencias'
    text=(evidence/'local.txt').read_text()
    assert text.count('\nOK\n')==6
    totals_local=list(map(int,re.findall(r'Ran (\d+) tests',text)))
    ok('Herdados da T3',sum(totals_local[:-1]),'testes')
    ok('Chaves industriais e frete',totals_local[-1],'testes')
    for file,label in [('portao','Contrato PR 99 no portão'),]:
        assert '957 passed' in (evidence/(file+'.txt')).read_text()
        ok(label,957,'testes')
    ok('Regressão T3',2,'mundos')
    ok('Reprodutibilidade dos braços',5,'mundos')
    checks.append(['Repetição EXP-AB 530001',1,'mundo','Suspensa'])
    checks.append(['Contrato PR 99 pós-execução',1,'suíte','Pendente'])
    ok('Balanços financeiros e físicos',25200,'anos-equipe')
    ok('Ausência de ofertas e compras em A e AB',16800,'anos-equipe')
    ok('Limites por carro e equipe',int(paired[paired.arm.isin(['EXP-AB','EXP-B'])].viagens.sum()),'viagens B e AB')
    ok('Integridade da T4 suspensa',40,'mundos completos')
    save('testes',checks and pd.DataFrame(checks,columns=['verificacao','quantidade','unidade','resultado']))
    inventory=[]
    for line in (root/'t4.sha256').read_text().splitlines():
        digest,path=line.split()
        assert hashlib.sha256(Path(path).read_bytes()).hexdigest()==digest
        inventory.append([path,digest])
    save('inventario_T4',pd.DataFrame(inventory,columns=['arquivo','sha256']))
