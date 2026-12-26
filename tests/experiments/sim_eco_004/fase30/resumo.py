"""Conferência e consolidação dos três cenários de 100 temporadas."""
import sys,hashlib
from pathlib import Path
import pandas as pd
import numpy as np
import analyze
from verify import validate
root=Path('fase30')
preview='--preview' in sys.argv
out=Path('/tmp/prev30') if preview else root/'entrega/tabelas'
out.mkdir(parents=True,exist_ok=True)
analyze.OUT=out
def save(name,d):
    pd.DataFrame(d).to_csv(out/(name+'.csv'),index=False,float_format='%.12g')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def verify(p):
    for l in (p/'SHA256SUMS').read_text().splitlines():
        h,k=l.split()
        assert sha(p/k)==h,(k,p)
def read(p,k):return pd.read_csv(p/(k+'.csv.zst'),low_memory=False).fillna(0)
def add(d,reg):return d.filter(regex=reg).sum(axis=1)
def grouped(d,keys):return d.groupby(keys,as_index=False).sum(numeric_only=True,min_count=1)
def annual(g):
    g['M1']=g.sessoes/(96*g.n)
    g['M2']=g.fabrica_unidades/g.obtidas
    g['M3']=g.failure/g.n
    g['gp_media']=g.gps/g.n
    g['util_fab']=g.ocupada/g.capacidade
    g['util_dev']=g.ocup_dev/g.cap_dev
    g['util_eng']=g.engenheiros_dias/g.quadro_dias
    g['projetos_validos']=g.validos_dias/(365*g.n)
    g['dupla_incompleta']=g.sem_dupla/(24*g.n)
    g['estoque_medio']=g.estoque/(365*g.n)
    for k in ['cash','debt','D_fabricacao','D_materiais','D_externa','D_projetos','D_reparos','income','expenses']:
        g[k+'_medio']=g[k+'_real']/g.n
    g['custo_por_unidade']=g.D_fabricacao_real/g.fabrica_unidades
    return g
def gate():
    short=[];hashes=[];kits=[]
    for seed in (530001,530002):
        for mode,rep,label in [('curto123','curto123_reg','D113–D123'),('curto','curto_replay','IND30')]:
            p=root/mode/'IND30'/str(seed)
            r=root/rep/'IND30'/str(seed)
            verify(p);verify(r)
            for f in sorted(p.iterdir()):
                assert f.read_bytes()==(r/f.name).read_bytes()
                hashes.append([seed,label,f.name,sha(f),sha(r/f.name)])
            a=read(p,'anual')
            validate(a,1)
            assert not add(a,'^(ofertadas|novas_ofertadas|D_externa|compradas)$').any()
            assert a.fisicas_inicio.add(a.nascidas).eq(a.fisicas_fim+add(a,'^estudos$|^vendidas_(sucata|terceiros|reciclagem)$')).all()
            f=read(p,'fabrica')
            b=read(p,'desenvolvimento')
            d=pd.read_csv(p/'industria.csv')
            if mode=='curto':
                k=pd.read_csv(p/'gp1.csv')
                assert len(k)==598 and k.id.nunique()==42 and not k.duplicated(['id','tipo']).any()
                assert (k.groupby('id').tipo.size()==k.groupby('id').categoria.first().map({'B':13,'S':15,'G':15})).all()
                assert k[k.instaladas<2].bloqueio_fabrica.notna().all()
                kits.append(k.assign(seed=seed))
            short_designs=read(p,'projetos_tipo')
            for cat,z in a.groupby('category'):
                u=f.query('divisao==@cat')
                v=b.query('categoria==@cat')
                w=d.query('category==@cat')
                summary=dict(seed=seed,conclusoes_assoalho=short_designs.query('categoria==@cat and tipo=="assoalho"').concluidos.sum(),arm=label,categoria=cat,n=len(z),M1=z.sessoes.mean()/96,gps=z.gps.mean(),inicios=w.inicios.sum(),conclusoes=z.projects.sum(),fabricacao=z.fabrica_unidades.sum(),fabrica=u.ocupada.sum()/u.capacidade.sum(),centros=add(w,'^uso_[0-6]$').sum()/add(w,'^cap_[0-6]$').sum(),engenheiros=v.engenheiros_dias.sum()/v.quadro_dias.sum(),insolvencias=z.failure.sum())
                if mode=='curto':
                    one=k.query('categoria==@cat and tipo=="assoalho"')
                    summary.update(duplas=(one.carros==2).sum(),biblioteca=(one.validos==(13 if cat=='B' else 15)).sum(),assoalho=one.primeira_versao.count(),dia_assoalho=one.primeira_versao.mean())
                short.append(summary)
    save('pre_temporada',pd.concat(kits))
    save('portao_curto',short)
    save('regressao_curta',pd.DataFrame(hashes,columns=['seed','arm','arquivo','original','comparado']))
gate()

zero=[]
prioridades=[]
worlds=[];seasons=[];pieces=[];d85=[];allx=[];checks=[];materials=[];dev=[];prj=[];finance=[];f1=[];causes=[]
arms=['T3','EXP-AB']+([] if preview else ['IND30'])
for arm in arms:
    for seed in (530001,530002):
        p=(Path('fase29') if arm!='IND30' else root)/'dados'/arm/str(seed)
        verify(p)
        ref=Path('fase27/dados/T3')/str(seed) if arm=='T3' else root/('dados/EXP-AB' if arm=='EXP-AB' else 'replay/IND30')/str(seed)
        verify(ref)
        for f in p.iterdir():
            if arm=='T3' and not (ref/f.name).exists():continue
            if arm=='T3' and f.name=='SHA256SUMS':continue
            assert f.read_bytes()==(ref/f.name).read_bytes()
            checks.append([arm,seed,f.name,sha(f),sha(ref/f.name)])
        orig=pd.read_csv(p/'originais.csv')
        if arm=='T3':
            for k,h in orig.values:assert sha(ref/k)==h
        for k,h in orig.values:checks.append([arm,seed,'fluxo/'+k,h,h])
        x=read(p,'anual');validate(x)
        assert x.seed.eq(seed).all() and x.arm.eq('A0').all()
        assert (x.sessoes+add(x,'^ausencia_m1_')==96).all()
        assert x.fisicas_inicio.add(x.nascidas).eq(x.fisicas_fim+add(x,'^estudos$|^vendidas_(sucata|terceiros|reciclagem)$')).all()
        x['arm']=arm
        x['n']=1
        x['compras']=add(x,'^(normal|usada|emergencia|expresso)_unidades$')
        x['obtidas']=x.fabrica_unidades+x.compras
        if arm!='T3':assert not add(x,'^(ofertadas|novas_ofertadas|D_externa|compras)$').any()
        for k in ['cash','debt','D_fabricacao','D_materiais','D_externa','D_projetos','D_reparos','income','expenses']:
            if k not in x:x[k]=0
            x[k+'_real']=x[k]/(100*1.03**(x.year-1))
        allx.append(x['arm seed year id category rank points gps age0 profile cohort early crisis ever_crisis gold high new_people staff drivers'.split()])
        u=x.groupby(['year','category'])[x.filter(regex='^ausencia_m1_').columns].sum().stack().rename_axis(['year','category','motivo']).rename('n').reset_index()
        causes.append(u[u.n>0].assign(arm=arm,seed=seed))
        for cat,z in x.groupby('category'):
            for lo,hi in [(1,5),(6,20),(21,50),(51,100)]:
                q=z[z.year.between(lo,hi)].gps
                d85.append([arm,seed,cat,f'{lo:02}–{hi:02}',q.median(),q.mean()])
        y=x.groupby('year')[['failure','crisis']].sum()
        for j,row in y.iterrows():finance.append([arm,seed,j,row.crisis,row.failure,row.failure/42])
        worlds.append(dict(arm=arm,seed=seed,D26A=True,M1=x.sessoes.mean()/96,M2=x.fabrica_unidades.sum()/x.obtidas.sum(),
          M2_gasto=x.D_fabricacao.sum()/(x.D_fabricacao+x.D_externa).sum(),M3=x.failure.mean(),M3_pico=y.failure.max()/42,M3_fora=(y.failure>=5).sum(),
          M3_ever=x.groupby('id').failure.max().mean(),crises=x.crisis.sum(),insolvencias=x.failure.sum(),compras=x.compras.sum(),ofertas=add(x,'^ofertadas$|^novas_ofertadas$').sum(),fabricadas=x.fabrica_unidades.sum()))
        c=grouped(x,['year','category'])
        cols='year category n sessoes sessao_0 sessao_1 sessao_2 sessao_3 gps starts fabrica_unidades compras obtidas projects crisis failure viagens transportadas D_fabricacao D_externa'.split()+[k for k in c if k.endswith('_real')]
        c=c[cols].set_index(['year','category'])
        f=read(p,'fabrica').groupby(['ano','divisao'])[['ocupada','capacidade']].sum()
        f.index.names=c.index.names
        a=pd.read_csv(p/'industria.csv').set_index(['year','category'])
        a['ocup_dev']=add(a,'^uso_[0-6]$');a['cap_dev']=add(a,'^cap_[0-6]$')
        a['faltantes']=add(a,'^falta_')
        c=c.join(f).join(a)
        if arm=='IND30':
            for ex in ('d54','d10'):
                for (yr,cat),zz in x.groupby(['year','category']):
                    zero.append([seed,yr,cat,ex,add(zz,'^utilidade_zero_'+ex+'$').sum(),add(zz,'^custo_utilidade_zero_'+ex+'$').sum()])
            m=read(p,'materiais')
            assert m.pecas.sum()==x.fabrica_unidades.sum()
            assert m.desembolso.sum()==x.D_fabricacao.sum()
            assert m.unidades.sum()==a.consumo_fabrica.sum()
            assert not add(a,'^consumo_dev$').any()
            assert (m.baixa*8000+m.media*15000+m.alta*25000+m.muito_alta*40000+m.rara*70000).eq(m.valor_materiais).all()
            materials.append(m.assign(seed=seed))
            b=read(p,'desenvolvimento')
            b['bloqueadas']=b.avaliacoes-b.iniciados
            cols2=[k for k in b if k not in 'ano categoria avaliacoes iniciados dias quadro_dias capacidade_eng_dias engenheiros_dias validos_dias bloqueadas'.split()]
            assert b[cols2].sum(axis=1).eq(b.bloqueadas).all()
            dev.append(b.assign(seed=seed))
            q=read(p,'projetos_tipo')
            assert q.iniciados.sum()==a.inicios.sum() and q.concluidos.sum()==x.projects.sum()
            prj.append(q.assign(seed=seed))
            h=read(p,'prioridades')
            assert add(h,'^p[1-7]$').sum()==q.iniciados.sum()
            assert add(h,'^dias_(?!sem$)').sum()==h.dias_sem.sum()
            assert h.dias_sem.sum()+b.validos_dias.sum()==598*365*100
            assert (p/'gp1.csv').read_bytes()==(root/'curto'/arm/str(seed)/'gp1.csv').read_bytes()
            prioridades.append(h.assign(seed=seed))
            v=b.set_index(['ano','categoria'])[['engenheiros_dias','quadro_dias','capacidade_eng_dias','validos_dias','bloqueadas']]
            v.index.names=c.index.names;c=c.join(v)
        else:
            for k in ['quadro_dias','engenheiros_dias','validos_dias','bloqueadas']:c[k]=np.nan
        seasons.append(c.reset_index().assign(arm=arm,seed=seed))
        z=pd.read_csv(p/'tipos.csv')
        assert z.quantidade.sum()==x.fabrica_unidades.sum()
        pieces.append(z.assign(arm=arm,seed=seed))
        init=pd.read_csv(p/'primeira.csv' if arm!='T3' else Path('fase27/referencias')/f'primeira_T3_{seed}.csv')
        f1.append([arm,seed,init[init.origem=='fabrica'].n.sum()/init.n.sum()])
        print(arm,seed,flush=True)
data=pd.concat(allx,ignore_index=True)
analyze.health(data,analyze.championships(data))
w=pd.DataFrame(worlds).merge(pd.DataFrame(f1,columns=['arm','seed','M2_primeira']),on=['arm','seed'])
save('mundos',w)
save('D85',pd.DataFrame(d85,columns=['arm','seed','categoria','janela','mediana','media']))
save('ausencias',pd.concat(causes))
save('crises',pd.DataFrame(finance,columns=['arm','seed','ano','crises','insolvencias','M3']))
save('fabricadas',pd.concat(pieces))
save('determinismo',pd.DataFrame(checks,columns=['arm','seed','arquivo','original','comparado']))
s=pd.concat(seasons,ignore_index=True)
fields='arm category year seed n sessoes sessao_0 sessao_1 sessao_2 sessao_3 gps starts fabrica_unidades compras obtidas projects crisis failure viagens transportadas D_fabricacao D_externa ocupada capacidade ocup_dev cap_dev faltantes sem_dupla sem_carro estoque inicios engenheiros_dias quadro_dias validos_dias bloqueadas consumo_dev consumo_fabrica compras_avulsas compras_lote'.split()
s=s[fields+[k for k in s if k.endswith('_real') or k.startswith('falta_')]].copy()
s.loc[s.arm=='IND30','consumo_dev']=0
save('categorias_mundos',annual(grouped(s.drop(columns=['year']),['arm','category','seed'])))
save('temporadas',annual(grouped(s.drop(columns=['seed']),['arm','category','year'])))
save('categorias',annual(grouped(s.drop(columns=['year','seed']),['arm','category'])))
save('geral',annual(grouped(s.drop(columns=['year','seed']),['arm'])))
if preview:sys.exit()
h=pd.concat(prioridades,ignore_index=True).fillna(0)
save('prioridades',h)
save('utilidade_zero',pd.DataFrame(zero,columns=['seed','ano','categoria','excecao','pecas','centavos']))
save('biblioteca',grouped(h.drop(columns=['seed','ano']),['categoria','tipo']))
m=pd.concat(materials,ignore_index=True)
m['janela']=pd.cut(m.ano,[0,5,20,50,100],labels=['01–05','06–20','21–50','51–100']).astype(str)
m['ciclo']=(m.ano-1)%5+1
m['origem']='fabrica'
def quality(keys):
    z=grouped(m.drop(columns=[k for k in ['seed','ano','ciclo'] if k not in keys]),keys)
    for k in ['confiabilidade','durabilidade','complexidade','desempenho','vida']:
        z[k]/=z.pecas;z[k+'_antes']/=z.pecas
    z['custo_medio']=z.custo_total/z.pecas
    z['fracao_piso']=z.piso/z.pecas
    z['fracao_baixa']=z.baixa/z.unidades
    z['fracao_baixa_sem_piso']=z.baixa_sem_piso/z.unidades
    return z
for name,keys in [('materiais','categoria classe origem janela'),('tecnologia','categoria ano'),('componentes','categoria tipo classe excecao'),('ciclo','categoria ciclo'),('piso','categoria excecao'),('piso_classe','excecao classe'),('classes','classe'),('composicao','categoria'),('materiais_mundos','seed categoria classe')]:
    save(name,quality(keys.split()))
b=pd.concat(dev).fillna(0);save('bloqueios',b)
save('motivos',grouped(b.drop(columns=['seed','ano']),['categoria']))
q=pd.concat(prj).fillna(0)
save('projetos',grouped(q.drop(columns=['seed']),['ano','categoria','tipo']))
save('projetos_mundos',grouped(q.drop(columns=['ano']),['seed','categoria','tipo']))
print('OK',len(data),len(m))
