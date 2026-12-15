"""Lê exclusivamente os dois mundos completos comuns de cada controle."""
from pathlib import Path
import pandas as pd, numpy as np
import matplotlib.pyplot as plt
import subprocess
out=Path('fase32/tabelas')
windows=[(1,1),(2,5),(6,10),(11,20),(21,50),(51,100)]
labels=['1','2–5','6–10','11–20','21–50','51–100']
arms={'T3':'fase29','T4':'fase28','EXP-AB':'fase29','IND30':'fase30'}
rows=[];targets=[];champ=[];longevity=[];hashes=[]
for arm,d in arms.items():
 for s in (530001,530002):
    path=Path(d)/'dados'/arm/str(s)
    subprocess.run(['sha256sum','--quiet','-c','SHA256SUMS'],cwd=path,check=True)
    h=next(x.split()[0] for x in (path/'SHA256SUMS').read_text().splitlines() if x.split()[1]=='anual.csv.zst')
    hashes.append([arm,s,str(path/'anual.csv.zst'),h])
    x=pd.read_csv(path/'anual.csv.zst',low_memory=False).fillna(0)
    assert len(x)==4200 and x.seed.eq(s).all() and not x.duplicated(['year','id']).any()
    assert (x.opening+x.income-x.expenses==x.cash).all() and (x.spent<=x.cap).all()
    assert (x.sessoes+x.filter(regex='^ausencia_m1_').sum(axis=1)==96).all()
    x['cenario']=arm
    x['janela']=pd.cut(x.year,[0,1,5,10,20,50,100],labels=labels)
    assert x.janela.notna().all()
    x['externas']=x.filter(regex='^(normal|usada|expresso|emergencia)_unidades$').sum(axis=1)
    x['titulos']=x['rank'].eq(1).astype(int)
    x['receita']=x.income-x.loans
    x['abaixo99']=x.sessoes.lt(96*.99).astype(int)
    x['GP_media']=x.gps
    x['div']=x.category.map({'B':0,'S':1,'G':2})
    x=x.sort_values(['id','year'])
    delta=x.groupby('id')['div'].shift(-1)-x['div']
    x['promocoes']=delta.gt(0)
    x['rebaixamentos']=delta.lt(0)
    for j in range(4):
        k='sessao_'+str(j)
        if k not in x:x[k]=np.nan
    keep='cenario seed category profile janela year gps GP_media sessoes sessao_0 sessao_1 sessao_2 sessao_3 abaixo99 projects fabrica_unidades externas materials receita expenses cash debt crisis failure promocoes rebaixamentos titulos'.split()
    rows.append(x[keep])
    for c in 'BSG':
        for lo,hi in windows:
            v=x[(x.category==c)&x.year.between(lo,hi)&(x.titulos==1)]
            assert len(v)==hi-lo+1
            champ.append([arm,s,c,lo,hi,v.id.nunique(),(v.id.value_counts(normalize=True)**2).sum(),v.profile.value_counts(normalize=True).max()])
    for lo,hi in ((1,5),(6,20),(21,50),(51,100)):
        v=x[x.category.eq('B')&x.year.between(lo,hi)].gps
        longevity.append([arm,s,lo,hi,v.median(),v.mean(),v.median()>=22])
    y=x.groupby('year')
    t=x[(x.category=='G')&(x.year>=51)&x.titulos.eq(1)]
    total=x.fabrica_unidades.sum()+x.externas.sum()
    values=dict(pre_gp1=x.early.mean(),pequenas=x[(x.cohort=='B')&(x.age0<=2)&(x.year==5)].ever_crisis.mean(),pior_crise=y.crisis.mean().loc[5:].max(),
                bronze_mediana=x[x.category=='B'].gps.median(),acesso_gold=x[(x.cohort=='B')&(x.year==100)].gold.mean(),
                hhi=(t.id.value_counts(normalize=True)**2).sum(),campeas=t.id.nunique(),perfil_max=t.profile.value_counts(normalize=True).max(),
                M1=x.sessoes.mean()/96,M2_obtidas=x.fabrica_unidades.sum()/total,M3_pior_ano=y.failure.mean().max(),
                M3_identidades=x.groupby('id').failure.max().mean(),insolvencias=x.failure.sum(),crises=x.crisis.sum())
    for year in (5,30,100):
        for k in ('staff','drivers'):values[k+str(year)]=y[k].mean()[year]
    for c in 'BSG':
        for yr in (1,5):
            v=x[(x.category==c)&(x.year==yr)]
            values[f'r_{c}_{yr}']=v.age0.corr(v.points) if min(v.age0.nunique(),v.points.nunique())>1 else np.nan
    targets.append(dict(cenario=arm,seed=s,**values))
def save(name,df):df.to_csv(out/(name+'.csv'),index=False,float_format='%.10g')
save('controles',pd.DataFrame(hashes,columns=['cenario','seed','arquivo','sha256']))
save('saude',pd.DataFrame(targets))
save('titulos',pd.DataFrame(champ,columns='cenario seed categoria inicio fim campeas HHI perfil_max'.split()))
save('D85',pd.DataFrame(longevity,columns='cenario seed inicio fim mediana media hipotese_22'.split()))
a=pd.concat(rows)
assert len(a)==33600
for keys,name in [(['cenario','seed','category','profile','janela'],'janelas'),(['cenario','category'],'categorias')]:
    cols={k:'sum' for k in a.columns if k not in 'cenario seed category profile janela year'.split()}
    cols.update(year='size',GP_media='mean',cash='mean',debt='mean',materials='mean')
    for j in range(4):cols['sessao_'+str(j)]=lambda v:v.sum(min_count=1)
    b=a.groupby(keys,observed=True).agg(cols).reset_index().rename(columns={'year':'equipe_anos'})
    b['M1']=b.sessoes/(96*b.equipe_anos)
    assert b.equipe_anos.sum()==33600
    save(name,b)
print(b[['cenario','category','GP_media','M1','failure']].round(3).to_string(index=False))
fig,axes=plt.subplots(1,3,figsize=(12,4),sharey=True,layout='constrained')
for ax,c,t in zip(axes,'BSG',['Bronze','Silver','Gold']):
    for arm,color in zip(arms,['#29658a','#8b548c','#c35a19','#08775c']):
        v=a[(a.category==c)&(a.cenario==arm)].groupby('janela',observed=True).gps.mean()
        ax.plot(labels,v.reindex(labels),label=arm,color=color,lw=2,marker='o',ms=4)
    ax.set_title(t)
    ax.set_ylim(0,25)
    ax.set_yticks(range(0,25,4))
    ax.grid(axis='y',alpha=.25)
    ax.tick_params(axis='x',rotation=35)
    ax.spines[['right','top']].set_visible(False)
axes[0].set_ylabel('GPs por equipe e temporada')
axes[0].legend(frameon=False,ncol=2,fontsize=8)
fig.suptitle('Controles completos · médias das sementes 530001 e 530002 por janela de anos')
fig.savefig('fase32/graficos/controles.png',dpi=160)
