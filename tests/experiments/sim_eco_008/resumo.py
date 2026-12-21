from pathlib import Path
import pandas as pd
p=Path(__file__).resolve().parent/'tabelas'
def read(name):
    return pd.read_csv(p/(name+'.csv'),dtype={'braco':str})
def table(name,g):
    g.to_csv(p/(name+'.csv'),index=False,float_format='%.12g')
    print(name)
    print(g.round(5).to_string(index=False))
m=read('mundos')
f=read('financeiro')
c=read('credito')
k=read('competicao')
a=read('faltas')
table('indicadores',m.groupby('braco',sort=False).agg({'M1':'mean','M2':'mean','M3_pico':'max','M3_media':'mean','passou_M3':'sum','anos_fora':'sum','crises':'sum','insolvencias':'sum','ausencias':'sum','corridas':'sum'}).reset_index())
table('esporte',k.groupby(['braco','divisao'],sort=False).agg({'dp_pontos':'mean','cv':'mean','campeoes':'mean','trocas':'sum','promocoes':'sum','rebaixamentos':'sum','M1':'mean','M2':'mean','crises':'sum','insolvencias':'sum','faltas':'sum'}).reset_index())
for name,mask in [('gps',a.tipo=='corrida'),('sessoes',a.n>0)]:
    table(name,a[mask].groupby(['braco','causa']).n.sum().unstack(fill_value=0).reset_index())
for name,keys,mask in [('financas',['braco'],f.year>0),('categorias',['braco','category'],f.year>0),('anos5a100',['braco'],f.year>=5)]:
    g=f[mask].groupby(keys,sort=False).sum(numeric_only=True,min_count=1)
    u=g[['R_investidor','R_bonus_investidor','contratos','propria','loans','rescisao89','rival89','academia89']].div(g.income,axis=0)*100
    u['media_divida_mi']=g.debt/g.n/1e8
    u['media_real_mi']=g.divida_real/g.n/1e8
    u['rolagem']=g.rolou/g.n
    u['sobreposicao']=g.sobreposto89/g.loans
    u['acima50']=g.acima50
    u['excesso_mi']=g.excedente50/1e8
    u['sensivel']=g.sensivel
    u['pre_viagem_mi']=g.pre_viagem_89/1e8
    u['deficit_mi']=g.deficit89/1e8
    u['residual_mi']=g.residual89/1e8
    table(name,u.reset_index())
table('dependencia',c.assign(mais50=c.anos_credito>=50,mais75=c.anos_credito>=75,quinquenio=c.sequencia>=5).groupby('braco',sort=False).agg({'anos_credito':'mean','mais50':'sum','mais75':'sum','quinquenio':'sum','sequencia':'max','anos_rolagem':'sum'}).reset_index())
table('teto',a[(a.causa=='outra')&(a.tipo=='corrida')].groupby(['braco','divisao','detalhe']).n.sum().unstack(fill_value=0).reset_index())
pairs=read('pares')
for level,g in pairs.groupby('braco'):
    print(level,'pares com aumento M1 M2 e queda de crises insolvências e faltas',sum(g.M1>0),sum(g.M2>0),sum(g.crises<0),sum(g.insolvencias<0),sum(g.corridas<0))
data=read('mundos')
assert (m.groupby('braco').corridas.sum().sort_index()==a[a.tipo=='corrida'].groupby('braco').n.sum().sort_index()).all()
assert (m.groupby('braco').ausencias.sum().sort_index()==a.groupby('braco').n.sum().sort_index()).all()
