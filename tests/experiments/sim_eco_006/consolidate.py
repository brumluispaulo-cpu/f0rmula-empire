"""Executar a partir de sim_eco_006."""
from summary import read, cause_table, root, labels, cats, pd, np
from reputation import update
from pathlib import Path
import hashlib

out=root/'tabelas'
out.mkdir(exist_ok=True)
assert (root/'logs/PORTAO').read_text().startswith('PASSOU')

def save(d,name):
    d.to_csv(out/(name+'.csv'),index=False,float_format='%.12g')

worlds,causes,years,ratings,details,totals=[],[],[],[],[],[]
for arm in ['86','87']:
    ds,ms=[],[]
    for seed in range(530001,530009):
        w,d,m,r=read(arm,seed)
        worlds.append(w)
        ds.append(d)
        ms.append(m)
        for item in cause_table(d,m):
            causes.append(dict(braco=arm,semente=seed,**item))
        y=d.groupby('year')[['sessoes','fabrica_unidades','obtidas','crisis','failure']].sum().reset_index()
        y['M1']=y.sessoes/(42*96)
        y['M2']=y.fabrica_unidades/y.obtidas
        y['M3']=y.failure/42
        years.append(y.assign(braco=arm,semente=seed))
        assert (d.opening+d.income-d.expenses==d.cash).all()
        for _,g in r.groupby(['divisao','fabricante']):
            assert len(g)==100 and np.allclose(g.inicio.iloc[1:],g.fim.iloc[:-1],rtol=0,atol=1e-10)
        if arm=='87':
            x=pd.read_csv(root/f'dados/87/{seed}/insumos.csv.zst')
            r=r.merge(x,on=['ano','divisao','fabricante'],validate='one_to_one')
            assert len(r)==1500 and np.allclose(r.taxa,np.where(r.vendas>0,100*r.quebras/r.vendas,0))
            assert np.allclose(r.media,r.groupby(['ano','divisao']).taxa.transform('mean'))
            assert np.array_equal(r.qualidade.isna(),r.vendas.eq(0))
            assert np.allclose(r.fim,[update(a.inicio,a.qualidade if a.vendas else None,a.taxa-a.media)
                                       for a in r.itertuples()],rtol=0,atol=1e-10)
        ratings.append(r.assign(braco=arm,semente=seed))
    d,m=pd.concat(ds),pd.concat(ms)
    totals.extend(dict(braco=arm,**item) for item in cause_table(d,m))
    for cat in cats:
        a=m if cat=='Total' else m[m.divisao==cat]
        g=a.groupby(['causa','motivo','crise','insolvencia']).size().reset_index(name='ausencias')
        details.append(g.assign(braco=arm,divisao=cat,parcela=g.ausencias/len(a)))

w=pd.DataFrame(worlds)
save(w,'mundos')
save(pd.concat(years),'anual')
save(pd.DataFrame(causes),'causas_semente')
save(pd.DataFrame(totals),'causas')
save(pd.concat(details),'detalhes')
a,b=[w.query('braco==@arm').set_index('semente').drop(columns='braco') for arm in ['86','87']]
save((b-a).reset_index(),'pareado')
r=pd.concat(ratings,ignore_index=True)
keys=['semente','divisao','fabricante']
x=r.query('ano==1').pivot(index=keys,columns='braco',values='inicio')
assert len(x)==120 and x['86'].equals(x['87'])
save(r,'reputacao')
f=r.query('ano==100').pivot(index=keys,columns='braco',values='fim')
save(f.reset_index(),'reputacao_final')
bins=[0,10,20,30,40,50,60,70,80,90,100]
def band(value):
    if value==0 or value==100: return str(int(value))
    lo=int(value//10)*10
    return ('(' if lo==0 else '[')+f'{lo},{lo+10})'
idx=['0','(0,10)']+[f'[{n},{n+10})' for n in bins[1:-1]]+['100']
dist=pd.DataFrame({k:f[k].map(band).value_counts() for k in f}).reindex(idx).fillna(0).astype(int)
assert (dist.sum()==120).all()
save(dist.rename_axis('intervalo').reset_index(),'distribuicao')
print(w.groupby('braco').mean(numeric_only=True).T)
print(w.groupby('braco')[['crises','insolvencias','passou_M3','ausencias','zero','cem']].sum())
print((b-a).T)
print(f.describe())

# Leitura complementar: discriminar falta de caixa sem crise formal no ano.
detail=pd.concat(details)
strict=detail.copy()
strict.loc[(strict.causa=='crise financeira') & (strict.crise==0),'causa']='outra'
idx=pd.MultiIndex.from_product([['86','87'],cats,labels],names=['braco','divisao','causa'])
strict=strict.groupby(['braco','divisao','causa']).ausencias.sum().reindex(idx,fill_value=0).reset_index()
strict['total_ausencias']=strict.groupby(['braco','divisao']).ausencias.transform('sum')
strict['parcela']=strict.ausencias/strict.total_ausencias
save(strict,'causas_crise_formal')
