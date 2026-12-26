"""Comparações por semente e verificações de integridade das execuções."""
from pathlib import Path
import hashlib
import sys

import numpy as np
import pandas as pd

ROOT=Path(__file__).resolve().parent
B=ROOT.parent/'sim_eco_009b'
sys.path.insert(0,str(B))
from measure import measure

OUTPUT=ROOT/'tabelas'
ARMS=['A0','A','A2','A3','A4','F','C','FIX']
SEEDS=range(530001,530009)


def extended(folder):
    row,diag=measure(folder)
    annual=pd.read_csv(folder/'anual.csv.zst',low_memory=False).fillna(0)
    assert not annual.duplicated(['year','id']).any()
    assert annual.groupby('year').size().eq(42).all()
    channels=['fabrica','normal','expresso','usada','emergencia']
    units=annual.reindex(columns=[c+'_unidades' for c in channels],fill_value=0).sum().sum()
    events=pd.read_csv(folder/'eventos.csv.zst',usecols=['etapa','motivo'])
    essential=int(events.motivo.eq('essencial009c').sum())
    guard=int(annual.get('protegidas009c',pd.Series(dtype=int)).sum())
    assert essential==annual.get('essenciais009c',pd.Series(dtype=int)).sum()
    assert 0<=guard<=essential
    if row['braco']=='FIX':
        assert row['caixa_compra']==0 and essential>0
    elif row['braco']=='C':
        assert row['caixa_compra']==0 and essential==0
    else:
        assert row['caixa_corte']==0 and essential==0
    row.update(M2=row['fabricadas']/units,obtidas=int(units),
               pico=annual.groupby('year').failure.mean().max(),
               prevencao=events.etapa.eq('prevencao').sum(),
               obrigatoria=events.etapa.eq('obrigatoria').sum(),
               essenciais=essential,sob_congelamento=guard,
               caixa_final_zero=annual.cash.eq(0).sum(),
               juros_sobre_entradas=annual.D_juros.sum()/annual.income.sum())
    return row,diag


def aggregate(worlds):
    result=worlds.groupby('braco').sum().drop(columns='semente')
    for field in ['M1_equipe','M1_vaga','M2','credito_sobre_entradas','juros_sobre_entradas']:
        result[field]=worlds.groupby('braco')[field].mean()
    result['pico']=worlds.groupby('braco').pico.max()
    result['mundos_M3']=worlds.anos_fora.eq(0).groupby(worlds.braco).sum()
    result['por_mil_inicios']=1000*result.perda_sessao/result.inicios
    result['n']=worlds.groupby('braco').size()
    return result.loc[[k for k in ARMS if k in result.index]]


def main(partial=False):
    OUTPUT.mkdir(exist_ok=True)
    rows=[]
    details=[]
    hashes=[]
    for arm in ARMS:
        for seed in SEEDS:
            old=arm in ('A','F','C')
            folder=(B if old else ROOT)/'dados'/arm/str(seed)
            if partial and not folder.exists(): continue
            row,diag=extended(folder)
            rows.append(row)
            details.append(diag)
            if not old:
                for p in sorted(folder.iterdir()):
                    digest=hashlib.sha256(p.read_bytes()).hexdigest()
                    hashes.append(f'{digest}  {p.relative_to(ROOT)}')
            print(arm,seed,flush=True)
    worlds=pd.DataFrame(rows)
    summary=aggregate(worlds)
    print(summary[['n','M1_equipe','M1_vaga','M2','caixa','perda_sessao','insolvencias',
                   'anos_fora','essenciais','sob_congelamento']].to_string())
    if partial: return
    assert len(worlds)==64 and summary.n.eq(8).all()
    control=pd.read_csv(ROOT.parent/'sim_eco_009/tabelas/mundos.csv')
    old=control[control.braco=='A0'].sort_values('semente')
    new=worlds[worlds.braco=='A0'].sort_values('semente')
    for x,y in [('M1','M1_equipe'),('M2','M2'),('M1_vaga','M1_vaga'),('insolvencias','insolvencias')]:
        np.testing.assert_allclose(old[x],new[y],rtol=0,atol=1e-10)
    previous=pd.read_csv(B/'tabelas/mundos.csv').set_index(['braco','semente'])
    indexed=worlds.set_index(['braco','semente'])
    for arm in ['A','C','F']:
        np.testing.assert_allclose(indexed.loc[arm,previous.columns].to_numpy(dtype=float),
                                   previous.loc[arm].to_numpy(dtype=float),rtol=1e-10,atol=1e-10)
    def save(df,name):
        df.to_csv(OUTPUT/(name+'.csv'),index=False,float_format='%.12g')
    save(worlds,'mundos')
    save(summary.reset_index(),'resumo')
    pairs=[]
    for a,b in [(a,'A0') for a in ARMS[1:]]+[(a,'A') for a in ('A2','A3','A4','F','C','FIX')]+[('FIX','C')]:
        delta=indexed.loc[a]-indexed.loc[b]
        pairs.append(delta.reset_index().assign(braco=a,referencia=b))
    save(pd.concat(pairs),'pares')
    diag=pd.concat(details)
    save(diag.groupby(['braco','tipo','causa','estado'],as_index=False).n.sum(),'diagnostico')
    (OUTPUT/'SHA256SUMS').write_text('\n'.join(hashes)+'\n')

if __name__=='__main__': main('--partial' in sys.argv)
