"""Indicadores intermediários observados. Ponderar por exposição, não por divisão."""
from pathlib import Path
import pandas as pd
import zstandard
import sys

rows=[]
for folder in sorted(Path('dados').glob('*/530*')):
    def read(name,cols=None):
        return pd.read_csv(folder/(name+'.csv.zst'),usecols=cols,low_memory=False).fillna(0)
    s=read('estoque')
    f=read('fabrica')
    a=read('anual',['loans','income','year','cash','D_juros','debt','D_principal','failure'])
    loans=read('dividas',['evento','origem','principal'])
    c=loans[loans.evento=='credito'].groupby('origem').principal.sum()
    assert c.sum()==a.loans.sum()
    ev=read('eventos',['etapa','motivo'])
    counts=ev.etapa.value_counts()
    curve=folder/'curva.tsv.zst'
    projections=blocked=0
    if curve.exists():
        with zstandard.open(curve,'rt') as fp:
            for line in fp:
                projections+=1
                blocked+=int(line.split('\t',8)[7])>=2
    rows.append(dict(braco=folder.parent.name,semente=int(folder.name),dias_tipo=s.dias.sum(),
              estoque_dias=s.unidades.sum(),dois_ou_mais=s.meta_dias.sum(),
              capacidade=f.capacidade.sum(),ocupada=f.ocupada.sum(),
              preventivo=c.get('preventivo',0),pre_viagem=c.get('pre_viagem',0),
              vencidos=c.get('vencidos',0),liquidacao=c.get('liquidacao',0),
              entradas=a.income.sum(),emprestimos=a.loans.sum(),juros=a.D_juros.sum(),
              caixa_zero=(a.cash==0).sum(),avaliacoes=projections,risco_critica=blocked,
              **{'etapa_'+str(k):v for k,v in counts.items()}))
    print(folder,flush=True)

m=pd.DataFrame(rows).fillna(0)
if '--partial' not in sys.argv: assert len(m)==56
m.to_csv('tabelas/mecanismos.csv',index=False)
d=m.groupby('braco').sum().drop(columns='semente')
d['estoque_medio']=d.estoque_dias/d.dias_tipo
d['cobertura']=d.dois_ou_mais/d.dias_tipo
d['uso']=d.ocupada/d.capacidade
d['bloqueio_faixa']=d.risco_critica/d.avaliacoes
for k in ['preventivo','pre_viagem','vencidos','liquidacao','emprestimos','juros']:
    d[k+'_sobre_entradas']=d[k]/d.entradas
d.to_csv('tabelas/mecanismos_resumo.csv',float_format='%.10g')
print(d.T.to_string())
