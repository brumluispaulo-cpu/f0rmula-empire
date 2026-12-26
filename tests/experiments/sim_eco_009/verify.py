"""Conciliação independente da logística, presença e crédito após cada mundo."""
from pathlib import Path
import sys
import hashlib
import pandas as pd

def check(folder):
    read=lambda name:pd.read_csv(folder/(name+'.csv.zst'),low_memory=False).fillna(0)
    annual=read('anual').sort_values(['year','id'])
    assert len(annual)==4200
    assert (annual.passivo_inicial88+annual.faturado88+annual.incorrido88==
        annual.D_logistica+annual.D_juros88+annual.faturas88+
        annual.negativo88+annual.juros_pendentes88).all()
    log=read('logistica')
    assert len(log)==100800 and not log.duplicated(['ano','equipe','gp']).any()
    assert not ((log.distancia<0)&log.viajou.eq(1)).any()
    assert (log.custo*log.viajou).sum()==annual.faturado88.sum()
    debt=read('dividas')
    issued=debt[debt.evento=='emissao']
    key=['ano_gp','equipe','gp']
    assert not issued.duplicated(key).any() and len(issued)==log.viajou.sum()
    freight=issued.set_index(key).principal
    paid=debt[(debt.evento=='baixa')&(debt.origem=='frete')].groupby(key).principal.sum()
    remaining=freight.sub(paid,fill_value=0)
    assert remaining.min()>=0
    assert remaining.sum()==annual.loc[annual.year==100,['faturas88','negativo88']].sum().sum()
    assert debt.loc[debt.evento=='credito','principal'].sum()==annual.loans.sum()
    assert annual.R_credito.sum()==annual.loans.sum()
    for row in (folder/'SHA256SUMS').read_text().splitlines():
        sha,name=row.split()
        if name!='unidades.csv.zst':
            assert hashlib.sha256((folder/name).read_bytes()).hexdigest()==sha
    team=read('faltas')
    assert not team.duplicated(['ano','equipe','gp','sessao']).any()
    return dict(braco=folder.parent.name,semente=folder.name,
                faturas=len(issued),principal_final=int(remaining.sum()),
                viagens=log.viajou.sum(),sessoes_ausentes=len(team))

if __name__=='__main__':
    rows=[]
    for folder in sorted(Path('dados').glob('*/53*')):
        if folder.parent.name=='traces': continue
        rows.append(check(folder))
        print(folder,flush=True)
    Path('tabelas').mkdir(exist_ok=True)
    pd.DataFrame(rows).to_csv('tabelas/conciliacao.csv',index=False)
