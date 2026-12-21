"""Concilia os mundos e fecha diferenças pareadas em sessões de vaga."""
from pathlib import Path
import sys
import hashlib

import numpy as np
import pandas as pd

HERE=Path(__file__).resolve().parent
BASE=HERE.parent/'sim_eco_009'
sys.path.insert(0,str(BASE))
from verify import check

ARMS=['A','P50','P100','S6','F','T7','C']
KEY=['ano','equipe','gp','vaga']

def measure(folder):
    arm,seed=folder.parent.name,int(folder.name)
    audit=check(folder)
    diagnostics=pd.read_csv(folder/'diagnostico.csv',keep_default_na=False)
    diagnostics['braco']=arm
    diagnostics['semente']=seed
    seats=pd.read_csv(folder/'vagas.csv',keep_default_na=False).sort_values(KEY)
    assert len(seats)==201600 and not seats.duplicated(KEY).any()
    assert seats.sessoes.between(0,4).all()
    assert seats.sessoes.lt(4).equals(seats.motivo.ne(''))
    seats['perdidas']=4-seats.sessoes
    team=np.fromfile(folder/'presenca.bin',dtype=np.uint8).reshape(4200,24)
    assert np.array_equal(team,seats.sessoes.to_numpy().reshape(4200,24,2).max(axis=2))
    assert audit['sessoes_ausentes']==403200-team.sum()
    annual=pd.read_csv(folder/'anual.csv.zst',low_memory=False).fillna(0)
    assert (annual.opening+annual.income-annual.expenses==annual.cash).all()
    assert (annual.spent<=annual.cap).all()
    def count(kind,reason=None):
        mask=diagnostics.tipo.eq(kind)
        if reason: mask &= diagnostics.causa.eq(reason)
        return int(diagnostics.loc[mask,'n'].sum())
    def lost(reason):
        return int(seats.loc[seats.motivo==reason,'perdidas'].sum())
    started=int(seats.sessoes.gt(0).sum())
    assert count('compra','pago')==started
    assert count('sessao')==lost('interrupcao')
    assert count('corte')==lost('caixa')
    assert (count('compra')-started)*4==lost('pneus')
    cash_post=4*count('compra','caixa')
    cash=lost('caixa')+cash_post
    interrupted=seats[seats.sessoes.between(1,3)]
    summary=dict(braco=arm,semente=seed,M1_equipe=team.mean()/4,M1_vaga=seats.sessoes.mean()/4,
        inicios=started,perdas=seats.perdidas.sum(),caixa_corte=lost('caixa'),caixa_compra=cash_post,
        caixa=cash,ambos=4*count('compra','ambos'),teto_compra=4*count('compra','teto'),
        interrupcoes=len(interrupted),perda_sessao=lost('interrupcao'),
        por_mil_inicios=1000*lost('interrupcao')/started,
        desgaste=count('sessao','desgaste'),quebra=count('sessao','quebra'),
        apos_TL1=3*int(seats.sessoes.eq(1).sum()),apos_TL2=2*int(seats.sessoes.eq(2).sum()),
        apos_Q=int(seats.sessoes.eq(3).sum()),insolvencias=int(annual.failure.sum()),
        anos_fora=int((annual.groupby('year').failure.mean()>=.10).sum()),
        credito_sobre_entradas=annual.loans.sum()/annual.income.sum(),
        fabricadas=int(annual.fabrica_unidades.sum()),viagens=audit['viagens'])
    assert summary['apos_TL1']+summary['apos_TL2']+summary['apos_Q']==summary['perda_sessao']
    return summary,diagnostics

def save(frame,name):
    frame.to_csv('tabelas/'+name+'.csv',index=False,float_format='%.12g')

def main():
    Path('tabelas').mkdir(exist_ok=True)
    rows=[]
    detail=[]
    hashes=[]
    for arm in ARMS:
        for i in range(1,9):
            folder=Path('dados')/arm/str(530000+i)
            if not folder.is_dir() and '--partial' in sys.argv: continue
            row,d=measure(folder)
            rows.append(row)
            detail.append(d)
            for f in sorted(folder.iterdir()):
                hashes.append(f'{hashlib.sha256(f.read_bytes()).hexdigest()}  {f}')
            print(folder,flush=True)
    worlds=pd.DataFrame(rows)
    save(worlds,'mundos')
    save(pd.concat(detail),'diagnostico')
    if '--partial' in sys.argv: return
    assert len(rows)==56
    (Path('tabelas')/'SHA256SUMS').write_text('\n'.join(hashes)+'\n')
    totals=worlds.groupby('braco').sum().loc[ARMS].drop(columns='semente')
    for k in ['M1_equipe','M1_vaga','credito_sobre_entradas']: totals[k]/=8
    totals['por_mil_inicios']=1000*totals.perda_sessao/totals.inicios
    assert totals.loc['C','caixa_corte']==476848
    assert totals.loc['C','perda_sessao']==566639
    save(totals.reset_index(),'resumo')
    print(totals.to_string())
    byseed=worlds.set_index(['braco','semente'])
    pairs=[]
    for arm in ARMS[1:]:
        delta=byseed.loc[arm]-byseed.loc['A']
        pairs.append(delta.reset_index().assign(braco=arm))
    save(pd.concat(pairs),'diferencas_A')
    diag=pd.concat(detail)
    for tipo in ('corte','sessao','compra'):
        group=diag[diag.tipo==tipo].groupby(['braco','causa','detalhe','estado'],as_index=False).n.sum()
        save(group,tipo)

if __name__=='__main__': main()
