"""Tabelas de exposição, causas e reincidência da rodada 88."""
from results import root,pd,np,parts,causes,measure,old
from itertools import product

out=root/'tabelas'
out.mkdir(exist_ok=True)
assert (root/'logs/PORTAO').read_text().startswith('PASSOU')
def save(name,d):
    d.to_csv(out/(name+'.csv'),index=False,float_format='%.12g')

worlds,annual,absence,identities=[],[],[],[]
for arm in ['87','88']:
    for seed in range(530001,530009):
        w,d,m=measure(arm,seed)
        worlds.append(w)
        annual.append(d[['year','id','category','sessoes','gps','fabrica_unidades','obtidas','crisis','failure','juros_emprestimos','D_juros88','D_juros','atingiu88','bloqueios88','crise88','insolvencia88','negativo88','juros_pendentes88','faturas88']].assign(braco=arm,semente=seed))
        assert d.juros_emprestimos.sum()<=d.D_juros.sum()
        if arm=='87':
            base=pd.read_csv(old/'tabelas/mundos.csv').set_index(['braco','semente']).loc[87,seed]
            for k in ['M1','M2','M3_pico','crises','insolvencias','ausencias']:
                assert abs(w[k]-base[k])<1e-9
        else:
            end=d.negativo88+d.juros_pendentes88+d.faturas88
            assert np.array_equal(end.groupby(d.id).shift().fillna(0),d.passivo_inicial88)
        assert w['corridas']==4200*24-d.gps.sum()
        absence.append(m.assign(braco=arm,semente=seed))
        for unit,x in [('sessões',m),('corrida',m[m.tipo=='corrida'])]:
            g=x.groupby('equipe')
            tab=pd.DataFrame(dict(faltas=g.size(),anos_com_falta=g.ano.nunique(),
                                  max_ano=x.groupby(['equipe','ano']).size().groupby(level=0).max())).reindex(range(42),fill_value=0)
            tab['limite_despacho']=d.groupby('id').atingiu88.max()
            tab['bloqueios']=d.groupby('id').bloqueios88.sum()
            identities.append(tab.reset_index().assign(braco=arm,semente=seed,escopo=unit))
w=pd.DataFrame(worlds)
save('mundos',w)
def side(arm):
    return w[w.braco==arm].set_index('semente').drop(columns='braco')
save('pareado',(side('88')-side('87')).reset_index())
a=pd.concat(annual)
save('equipes_ano',a)
m=pd.concat(absence,ignore_index=True)
save('faltas_detalhadas',m.groupby(['braco','divisao','tipo','fase','causa','subcausa','detalhe','bloqueio','componente']).size().reset_index(name='faltas'))
teams=pd.concat(identities)
save('reincidencia',teams)
stats=[]
for (arm,scope),x in teams.groupby(['braco','escopo']):
    for seed in [0,*range(530001,530009)]:
        g=x if seed==0 else x[x.semente==seed]
        n=len(g)
        count=g.faltas.sort_values(ascending=False)
        stats.append(dict(braco=arm,escopo=scope,semente=seed,identidades=n,
            atingidas=(count>0).sum(),reincidentes=(count>=2).sum(),varios_anos=(g.anos_com_falta>=2).sum(),
            mediana=count.median(),p90=count.quantile(.9),maximo=count.max(),total=count.sum(),
            top10_n=int(np.ceil(n/10)),top10_parcela=count.head(int(np.ceil(n/10))).sum()/count.sum(),
            metade_minima=(count.cumsum()<count.sum()/2).sum()+1))
save('concentracao',pd.DataFrame(stats))
# Cruzamento completo e marginais. Denominador sempre restrito ao recorte da linha.
dimensions={'divisao':['B','S','G'],'tipo':['treino','classificação','corrida'],'fase':['1-8','9-16','17-24']}
def breakdown(field,values):
    table=[]
    for arm in ['87','88']:
        x=m[m.braco==arm]
        if field=='subcausa': x=x[x.causa=='peça ou carro']
        for mask in product([0,1],repeat=3):
            keys=[k for k,v in zip(dimensions,mask) if v]
            grouped=x.groupby(keys+[field]).size()
            for group in product(*(dimensions[k] for k in keys)):
                rec=dict.fromkeys(dimensions,'Total')
                rec.update(zip(keys,group))
                counts=[grouped.get((*group,c) if keys else c,0) for c in values]
                n=sum(counts)
                population={'B':16,'S':14,'G':12,'Total':42}[rec['divisao']]
                slots={'treino':2,'classificação':1,'corrida':1,'Total':4}[rec['tipo']]
                possible=8*100*population*slots*(24 if rec['fase']=='Total' else 8)
                for c,v in zip(values,counts):
                    table.append(dict(braco=arm,**rec,**{field:c},faltas=v,total=n,
                        parcela=v/n if n else None,possiveis=possible,taxa=v/possible))
    return pd.DataFrame(table)
save('causas',breakdown('causa',causes))
save('pecas',breakdown('subcausa',parts))
print(w.groupby('braco')[['M1','M2','M3_media','M3_pico']].mean().T)
print(w.groupby('braco').sum().T.to_string())
print(pd.DataFrame(stats).query('semente==0').to_string(index=False))
