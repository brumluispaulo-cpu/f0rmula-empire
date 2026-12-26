"""Verifica os 24 mundos e calcula contrastes dentro da mesma semente."""
import hashlib
from pathlib import Path
import sys
import pandas as pd

ROOT=Path(__file__).resolve().parent
OUT=ROOT/'tabelas'
sys.path.insert(0,str(ROOT.parent/'sim_eco_009d'))
import report as previous
base=previous.base
base.ARMS=['A0','FIX','SEL']
SEEDS=range(530101,530109)

def check_seeds():
    for suffix in ('','b','c','d'):
        old=ROOT.parent/('sim_eco_009'+suffix)/'tabelas/mundos.csv'
        assert set(pd.read_csv(old).semente).isdisjoint(SEEDS)

def write(df,name):
    df.to_csv(OUT/(name+'.csv'),index=False,float_format='%.12g')

def main():
    check_seeds()
    rows,hashes,costs,years=[],[],[],[]
    for name in base.ARMS:
        for seed in SEEDS:
            folder=ROOT/'dados'/name/str(seed)
            data=pd.read_csv(folder/'anual.csv.zst',low_memory=False).fillna(0)
            assert set(data.seed)=={seed} and set(data.year)==set(range(1,101))
            assert set(data.id)==set(range(42)) and data.failure.isin([0,1]).all()
            veto=data.get('obras_vetadas009d',pd.Series(dtype=int)).sum()
            assert (veto>0)==(name=='SEL')
            if name=='SEL':
                row=previous.measure(folder)
            else:
                row,_=base.extended(folder)
            assert row['braco']==name and row['semente']==seed
            assert abs((1-row['M1_vaga'])*806400-row['perdas'])<1e-6
            rows.append(row)
            for yr,count in data.groupby('year').failure.sum().items():
                if count>=5:
                    years.append(dict(braco=name,semente=seed,ano=yr,insolvencias=count))
            for cat,g in data.groupby('category'):
                costs.append(dict(braco=name,semente=seed,categoria=cat,equipes_ano=len(g),
                    insolvencias=g.failure.sum(),credito=g.loans.sum(),obras=g.D_obras.sum(),
                    manutencao=g.D_manutencao.sum(),
                    triagens=g.get('obras_vetadas009d',pd.Series(dtype=int)).sum()))
            for f in sorted(folder.iterdir()):
                hashes.append(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+str(f.relative_to(ROOT)))
            print(name,seed,flush=True)
    worlds=pd.DataFrame(rows)
    assert len(worlds)==24 and len(years)==worlds.anos_fora.sum()
    summary=base.aggregate(worlds)
    pairs=[]
    data=worlds.set_index(['braco','semente'])
    for a,b in [('SEL','A0'),('SEL','FIX'),('FIX','A0')]:
        delta=(data.loc[a]-data.loc[b]).reset_index().assign(par=a+'-'+b)
        delta['criterio']=(delta.M1_equipe>0)&(delta.M1_vaga>0)&(delta.insolvencias<=0)
        pairs.append(delta)
    OUT.mkdir(exist_ok=True)
    write(worlds,'mundos')
    write(summary.reset_index(),'resumo')
    write(pd.concat(pairs),'pares')
    write(pd.DataFrame(costs),'categorias')
    write(pd.DataFrame(years,columns=['braco','semente','ano','insolvencias']),'fora_M3')
    (OUT/'SHA256SUMS').write_text('\n'.join(hashes)+'\n')
    print(summary[['M1_equipe','M1_vaga','M2','insolvencias','mundos_M3']])

if __name__=='__main__':
    main()
