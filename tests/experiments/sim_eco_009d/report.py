"""Conferência dos braços 009D e pares com as referências publicadas."""
from pathlib import Path
import sys, hashlib
import pandas as pd

ROOT=Path(__file__).resolve().parent
OUT=ROOT/'tabelas'
C=ROOT.parent/'sim_eco_009c'
sys.path.insert(0,str(C))
import analyze as base

arms=['A0','FIX','SEM','REV','SEL']
base.ARMS=arms
# Reutiliza todas as conciliações de 009C. SEM tem o corte de C e
# nenhuma fabricação prioritária. REV preserva as duas regras de FIX.
def measure(folder):
    name=folder.parent.name
    tag={'SEM':'C','REV':'FIX','SEL':'FIX'}[name]
    original=base.measure
    def proxy(path):
        row,diag=original(path)
        row['braco']=tag
        return row,diag
    base.measure=proxy
    try:
        row,_=base.extended(folder)
    finally:
        base.measure=original
    row['braco']=name
    return row

def write(df,name):
    df.to_csv(OUT/(name+'.csv'),index=False,float_format='%.12g')

def main():
    refs=pd.read_csv(C/'tabelas/mundos.csv')
    rows=refs[refs.braco.isin(arms[:2])].to_dict('records')
    hashes=[]
    costs=[]
    for name in arms:
        for seed in base.SEEDS:
            folder=(C if name in arms[:2] else ROOT)/'dados'/name/str(seed)
            if name in arms[2:]:
                rows.append(measure(folder))
                for f in sorted(folder.iterdir()):
                    hashes.append(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+str(f.relative_to(ROOT)))
            annual=pd.read_csv(folder/'anual.csv.zst',low_memory=False).fillna(0)
            vetos=annual.get('obras_vetadas009d',pd.Series(dtype=int)).sum()
            assert (vetos>0)==(name in ('REV','SEL'))
            for cat,g in annual.groupby('category'):
                costs.append(dict(braco=name,semente=seed,categoria=cat,insolvencias=g.failure.sum(),
                    obras=g.D_obras.sum(),manutencao=g.D_manutencao.sum(),credito=g.loans.sum(),
                    bloqueios=g.get('obras_vetadas009d',pd.Series(dtype=int)).sum()))
    worlds=pd.DataFrame(rows)
    assert len(worlds)==40 and not worlds.duplicated(['braco','semente']).any()
    summary=base.aggregate(worlds)
    assert summary.loc['FIX','insolvencias']==1014 and summary.loc['A0','insolvencias']==904
    pairs=[]
    data=worlds.set_index(['braco','semente'])
    for a,b in [('FIX','SEM'),('REV','FIX'),('SEM','A0'),('REV','A0'),('SEL','FIX'),('SEL','A0'),('SEL','REV')]:
        pairs.append((data.loc[a]-data.loc[b]).reset_index().assign(par=a+'-'+b))
    OUT.mkdir(exist_ok=True)
    write(worlds,'mundos')
    write(summary.reset_index(),'resumo')
    write(pd.concat(pairs),'pares')
    write(pd.DataFrame(costs),'custos')
    (OUT/'SHA256SUMS').write_text('\n'.join(hashes)+'\n')
    print(summary[['M1_equipe','M1_vaga','M2','insolvencias','mundos_M3']])

if __name__=='__main__':
    main()
