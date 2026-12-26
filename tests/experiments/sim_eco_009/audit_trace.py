"""Revalidação de dados de decisão e repetições em processo limpo."""
from pathlib import Path
import io
import json
import re
import pandas as pd
import zstandard
import hashlib

def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def validate_curve(path):
    count=0
    blocked=0
    with zstandard.open(path,'rt') as f:
        for raw in f:
            year,team,day,month,net,tyres,low,band,detail=raw.rstrip().split('\t')
            # Somente mapas gerados por policy.curve, sem executar código.
            flows=json.loads(re.sub(r'(\d+): \{',r'"\1": {',detail.replace("'",'"')))
            balance=int(net)
            minimum=None
            for date in sorted(map(int,flows)):
                assert int(day)<=date<=min(364,int(day)+90)
                items=flows[str(date)]
                assert all(key.startswith(('frete','multa','parcela','pendente','juros','combustivel',
                    'marketing','pneus','salario','manutencao')) for key in items)
                balance-=sum(items.values())
                minimum=balance if minimum is None else min(balance,minimum)
            assert (balance if minimum is None else minimum)==int(low)
            assert int(tyres)>=0
            blocked+=int(low)<0
            count+=1
    return count,blocked

def verify(arm):
    base=Path('dados')
    assert 'BYTE OK '+arm+' 530001' in (base/f'replay-{arm}.log').read_text()
    path=base/'traces'/arm/'530001'
    income=pd.read_csv(path/'entradas.csv.zst')
    assert (income.caixa_antes+income.valor-income.principal_antes-income.juros_antes==
            income.caixa_depois-income.principal_depois-income.juros_depois).all()
    assert (income.salarios_antes==income.salarios_depois).all()
    assert not ((income.principal_antes>income.principal_depois)&(income.juros_depois>0)).any()
    assert not ((income.salarios_antes>income.caixa_depois)&
        ((income.principal_antes>income.principal_depois)|(income.juros_antes>income.juros_depois))).any()
    registrations=pd.read_csv(path/'inscricao.csv.zst')
    assert len(registrations)==201600
    drivers=registrations.dropna(subset=['piloto'])
    assert not drivers.duplicated(['ano','gp','piloto']).any()
    assert drivers.idade.min()>=18
    forecasts=pd.read_csv(path/'previsao.csv.zst')
    count=neg=None
    if arm in ('C','E'):
        count,neg=validate_curve(base/arm/'530001'/'curva.tsv.zst')
        assert count>=len(forecasts[forecasts.rebaixamento==0])
    return dict(braco=arm,semente=530001,byte_a_byte='OK',entradas=len(income),
        vagas=len(registrations),pilotos=len(drivers),previsoes=len(forecasts),
        curvas=count,minimo_negativo=neg)

if __name__=='__main__':
    checks=[]
    results=[]
    for arm in ('A0','A','C','D','E'):
        row=verify(arm)
        print(row,flush=True)
        results.append(row)
        for p in sorted((Path('dados/traces')/arm/'530001').iterdir()):
            checks.append(f'{digest(p)}  {p}')
    Path('tabelas').mkdir(exist_ok=True)
    Path('tabelas/TRACES.sha256').write_text('\n'.join(checks)+'\n')
    pd.DataFrame(results).to_csv('tabelas/repeticoes.csv',index=False)
