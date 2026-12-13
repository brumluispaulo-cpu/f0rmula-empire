"""Projeção dos 32 mundos F e controle de integridade da cadeia de pedidos."""
import csv,sys
from pathlib import Path
import pandas as pd
sys.path.insert(0,str(Path.cwd()))
from financial import project

base=Path('fase17')
out=base/'tabelas'
def process():
    writer=None
    with (out/'financeiro32.csv').open('w',newline='') as f:
        for path in sorted((base/'dados').glob('F*/53*/anual.csv.zst')):
            arm=path.parent.parent.name
            df=pd.read_csv(path,dtype=str,low_memory=False)
            for row in df.to_dict('records'):
                item=dict(cenario=arm,**project(row))
                if writer is None:
                    writer=csv.DictWriter(f,item.keys(),lineterminator='\n')
                    writer.writeheader()
                writer.writerow(item)
    v=pd.read_csv(out/'financeiro32.csv')
    assert len(v)==134400 and not v.duplicated(['cenario','mundo','ano','equipe']).any()
    assert (v.caixa_inicial+v.receitas_operacionais+v.aportes_capital-v.despesas==v.caixa_final).all()
    print(len(v),'registros financeiros OK')
    d=pd.read_csv(out/'pedidos.csv')
    g=d.groupby(['arm','origem','etapa','motivo'],dropna=False)[['unidades','centavos']].sum().reset_index()
    g.to_csv(out/'motivos.csv',index=False)
    for name,parts in [('fabrica',['divisao','nivel']),('estoque',['divisao','tipo'])]:
        x=pd.read_csv(out/(name+'.csv'))
        if name=='fabrica':
            r=x.groupby(['arm']+parts).agg(dict(dias='sum',capacidade='sum',ocupada='sum',pico='max'))
            r['media']=r.ocupada/r.dias
            r['ociosidade']=1-r.ocupada/r.capacidade
        else:
            r=x.groupby(['arm']+parts)[['dias','unidades','meta_dias']].sum()
            r['meta']=r.meta_dias/r.dias
        r.to_csv(out/(name+'_resumo.csv'),float_format='%.9g')

if __name__=='__main__':process()
