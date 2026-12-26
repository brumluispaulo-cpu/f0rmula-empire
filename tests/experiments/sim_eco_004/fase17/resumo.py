"""Consolidar apenas resultados já validados. Rodar da raiz da SIM-ECO-004."""
import sys
from pathlib import Path
import subprocess
import numpy as np
import pandas as pd
sys.path.insert(0,str(Path.cwd()))
import analyze
from verify import validate

root=Path('fase17')
pilot='--pilot' in sys.argv
out=Path('/tmp/tabelas17') if pilot else root/'tabelas'
out.mkdir(exist_ok=True)
analyze.OUT=out
arms=['C3','R4','F1','F2','F3','F123']
health=[]
rows=[]
plants=[]
stocks=[]
orders=[]
measures=[]
losses=[]
attrs=[]
def save(name,df):
    df.to_csv(out/(name+'.csv'),index=False,float_format='%.10g')

def average(data,keys,values):
    tmp=data[values].mul(data.peso,axis=0)
    tmp['peso']=data.peso
    total=pd.concat([data[keys],tmp],axis=1).groupby(keys,observed=True).sum()
    total[values]=total[values].div(total.peso,axis=0)
    return total.reset_index()

def window(d):
    return pd.cut(d.ano,[0,5,20,100],labels=['01-05','06-20','21-100'])

for arm in arms:
    for seed in range(530001,530003 if arm=='R4' or pilot else 530009):
        p=(Path('fase13/lotes') if arm=='C3' else root/'dados'/arm)/str(seed)
        subprocess.run(['sha256sum','--quiet','-c','SHA256SUMS'],cwd=p,check=True)
        def read(name,**options):
            return pd.read_csv(p/(name+'.csv.zst'),low_memory=False,**options)
        df=read('anual').fillna(0)
        validate(df)
        assert df.seed.eq(seed).all() and df.arm.eq('A0').all()
        h=df['arm seed year category id age0 cohort points rank profile crisis early ever_crisis gps gold new_people high staff drivers'.split()].copy()
        h.arm=arm
        health.append(h)
        ev=read('eventos',usecols=['ano','div','origem','centavos','etapa','motivo','adaptada'])
        assert ev.adaptada.sum()==df.adaptadas_fabricadas.sum()
        test=ev.etapa.eq('teste')
        assert ev.loc[test,'centavos'].sum()==df.D_testes.sum()
        ev=ev[~test]
        own=ev.origem.eq('fabrica')
        assert ev.loc[own,'centavos'].sum()==df.D_fabricacao.sum()
        assert ev.loc[~own,'centavos'].sum()==df.D_externa.sum()
        counts=ev.groupby(['ano','div','origem','etapa','motivo'],dropna=False).centavos.agg(['size','sum']).reset_index()
        orders.append(counts.rename(columns={'size':'unidades','sum':'centavos'}).assign(arm=arm,seed=seed))
        d=dict(arm=arm,seed=seed,fabricadas=own.sum(),compradas=(~own).sum(),fatia=own.mean(),
               crise=df.crisis.sum(),insolvencia=df.failure.sum(),projetos=df.projects.sum(),
               divida_real_media=(df.debt/100/1.03**(df.year-1)).mean(),
               credito_real=(df.loans/100/1.03**(df.year-1)).sum(),gp_bronze=df[df.category=='B'].gps.mean())
        for k in ['fabrica','normal','expresso','usada','emergencia']:
            g=ev[ev.origem==k]
            d['n_'+k]=len(g)
            d['usd_'+k]=g.centavos.sum()/100
            d['real_'+k]=(g.centavos/100/1.03**(g.ano-1)).sum()
        if arm!='C3':
            f=read('fabrica')
            e=read('estoque')
            assert f.dias.sum()==4200*365 and e.dias.sum()==(16*13+26*15)*365*100
            assert (e.meta_dias<=e.dias).all()
            plants.append(f.assign(arm=arm,seed=seed))
            stocks.append(e.assign(arm=arm,seed=seed))
            d.update(ociosidade=1-f.ocupada.sum()/f.capacidade.sum(),pico=f.pico.max(),
                     estoque_atendido=e.meta_dias.sum()/e.dias.sum(),obsoletas=df.obsoletas.sum(),
                     perda_usd=df.valor_obsoleto.sum()/100)
            loss=df.groupby(['year','category'])[['obsoletas','valor_obsoleto','debt','loans','crisis','failure']].sum().reset_index()
            losses.append(loss.assign(arm=arm,seed=seed))
            u=read('med02')
            assert u[u.etapa.eq('unica') & u.origem.ne('abertura')].peso.sum()==len(ev)
            keys=['ano','divisao','origem','etapa']
            vals='cond conf dur cx desempenho custo prazo reparos reinstalacoes km'.split()
            a=average(u,keys,vals)
            measures.append(a.assign(arm=arm,seed=seed))
            for ori in ['fabrica','normal','usada']:
                q=a[(a.origem==ori)&(a.etapa=='unica')]
                for val in ['conf','dur','desempenho']:
                    d[ori+'_'+val]=np.average(q[val],weights=q.peso) if len(q) else np.nan
            u['janela']=window(u)
            # Mesma ordem de atributos para um tipo em todo o catálogo.
            for kind,group in u.groupby('tipo'):
                expanded=group.atributos.str.split(';',expand=True)
                names=[]
                for col in expanded:
                    key=expanded[col].iloc[0].split('=')[0]
                    names.append(key)
                    group=group.assign(**{key:expanded[col].str.split('=').str[1].astype(float)})
                agg=average(group,['janela','divisao','origem','etapa','tipo'],names)
                attrs.append(agg.melt(id_vars=['janela','divisao','origem','etapa','tipo','peso'],var_name='atributo',value_name='valor').assign(arm=arm,seed=seed))
        rows.append(d)
        print(arm,seed,flush=True)

x=pd.concat(health,ignore_index=True)
analyze.health(x,analyze.championships(x))
m=pd.read_csv(out/'metas.csv')
s=pd.read_csv(out/'saude.csv')
r=pd.DataFrame(rows).merge(s,on=['arm','seed'],validate='1:1')
save('mundos',r)
save('medias',r.drop(columns='seed').groupby('arm').mean().reset_index())
save('aceite',m.drop(columns='seed').groupby('arm').sum().reset_index())
delta=[]
for ref in ['C3','R4']:
    refdata=r[r.arm==ref].set_index('seed').drop(columns='arm').astype(float)
    for arm in arms[1:]:
        if arm==ref:continue
        t=r[r.arm==arm].set_index('seed').drop(columns='arm').astype(float)
        seeds=t.index.intersection(refdata.index)
        delta.append((t.loc[seeds]-refdata.loc[seeds]).reset_index().assign(arm=arm,referencia=ref))
paired=pd.concat(delta)
save('pareado',paired)
save('deltas',paired.drop(columns='seed').groupby(['arm','referencia']).mean().reset_index())
save('perdas_divida_crises',pd.concat(losses))
save('pedidos',pd.concat(orders))
f=pd.concat(plants).groupby(['arm','ano','divisao','nivel']).agg(dict(dias='sum',capacidade='sum',ocupada='sum',pico='max')).reset_index()
save('fabrica',f.assign(media=f.ocupada/f.dias,ociosas_pct=100*(1-f.ocupada/f.capacidade)))
e=pd.concat(stocks).groupby(['arm','ano','divisao','tipo']).sum(numeric_only=True).drop(columns='seed').reset_index()
save('estoque',e.assign(media=e.unidades/e.dias,meta_pct=e.meta_dias/e.dias*100))
u=pd.concat(measures,ignore_index=True)
u['janela']=window(u)
for k in ['ano','janela']:
    save('med02_'+k,average(u,['arm',k,'divisao','origem','etapa'],vals))
save('atributos',average(pd.concat(attrs,ignore_index=True),['arm','janela','divisao','origem','etapa','tipo','atributo'],['valor']))
