"""Fecha as tabelas somente com a matriz inteira."""
from pathlib import Path
import pandas as pd

out=Path('tabelas')
worlds=pd.read_csv(out/'mundos.csv')
profiles=pd.read_csv(out/'perfis.csv')
failures=pd.read_csv(out/'faltas.csv')
arms=['H','A0','A','C','D','E']
keys=['braco','semente']
expected={(a,s) for a in arms for s in range(530001,530009)}
assert len(worlds)==48 and set(zip(worlds.braco,worlds.semente))==expected
audit=pd.read_csv(out/'conciliacao.csv')
assert len(audit)==40 and set(zip(audit.braco,audit.semente))=={k for k in expected if k[0]!='H'}
assert profiles.groupby(keys).equipes_ano.sum().eq(4200).all()
indexed=worlds.set_index(keys)
for key,n in failures.groupby(keys).faltas.sum().items():
    assert n==round(806400*(1-indexed.loc[key,'M1_vaga']))
for row in audit.itertuples():
    assert row.sessoes_ausentes==round(403200*(1-indexed.loc[(row.braco,row.semente),'M1']))
assert worlds.loc[worlds.braco.eq('H'),'M1_vaga'].isna().all()
assert worlds.loc[~worlds.braco.eq('H'),'M1_vaga'].notna().all()

def save(name,frame):
    frame.to_csv(out/(name+'.csv'),float_format='%.10g')

summary=worlds.groupby('braco').agg(M1=('M1','mean'),vaga=('M1_vaga','mean'),M2=('M2','mean'),
    fabricadas=('fabricadas','sum'),obtidas=('obtidas','sum'),pico=('M3_pico','max'),
    fora=('anos_fora','sum'),mundos_M3=('anos_fora',lambda s:int((s==0).sum())),
    insolvencias=('insolvencias','sum'),multa=('multa','mean'),campeoes=('campeoes','mean'),
    dp=('dp_pontos','mean')).loc[arms]
summary['M2_ponderada']=summary.fabricadas/summary.obtidas
save('resumo',summary)
for col in ['insolvencia','M1','M1_vaga']:
    profiles[col]*=profiles.equipes_ano
p=profiles.groupby(['braco','profile'])[['insolvencia','M1','M1_vaga','equipes_ano']].sum(min_count=1)
save('perfis_resumo',p.iloc[:,:3].div(p.equipes_ano,axis=0).assign(equipes_ano=p.equipes_ano))
save('faltas_resumo',failures.groupby(['braco','estagio','motivo'])[['faltas']].sum())
pairs=[]
for a,b in [('A0','H'),('A','A0'),('C','A'),('D','A'),('E','A'),('E','C'),('E','D')]:
    delta=indexed.loc[a]-indexed.loc[b]
    pairs.append(delta.assign(comparacao=a+' - '+b).reset_index().set_index(['comparacao','semente']))
save('pares',pd.concat(pairs))
print(summary.to_string())
