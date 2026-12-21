"""Confere a execução dos gatilhos e as evidências de isolamento."""
from pathlib import Path
import filecmp
import pandas as pd
import zstandard
from analyze import ROOT,B,SEEDS,OUTPUT

OUTPUT.mkdir(exist_ok=True)
rows=[]
for seed in SEEDS:
    a=B/'dados/A'/str(seed)
    a4=ROOT/'dados/A4'/str(seed)
    x,y=[pd.read_csv(p/'anual.csv.zst',low_memory=False).fillna(0) for p in (a,a4)]
    assert set(y)-set(x)=={'plano009','prioridade009','credito009'}
    assert x.eq(y[x.columns]).all().all()
    for f in a.iterdir():
        if f.name not in ('anual.csv.zst','SHA256SUMS'):
            assert filecmp.cmp(f,a4/f.name,shallow=False),f.name
    reference=ROOT.parent/'sim_eco_009'/'dados/A0'/str(seed)
    for f in reference.iterdir():
        assert filecmp.cmp(f,ROOT/'dados/A0'/str(seed)/f.name,shallow=False)
    rows.append(dict(semente=seed,equipes_ano=len(x),campos_iguais=len(x.columns),
                     plano=y.plano009.sum(),prioridade=y.prioridade009.sum(),credito=y.credito009.sum()))
pd.DataFrame(rows).to_csv(OUTPUT/'gatilhos_A4.csv',index=False)
print(pd.DataFrame(rows).sum(),flush=True)

rows=[]
for arm in ('A2','A3','FIX'):
    for seed in SEEDS:
        path=ROOT/'dados'/arm/str(seed)
        bands=[0]*4
        with zstandard.open(path/'curva.tsv.zst','rt') as f:
            for line in f:
                year,team,day,month,net,tyres,low,band,details=line.split('\t',8)
                assert int(tyres)>=0 and int(low)<=int(net)
                assert (int(low)<0)==(band=='3')
                bands[int(band)]+=1
        assert sum(bands)>0
        if arm=='FIX':
            annual=pd.read_csv(path/'anual.csv.zst',usecols=['revisoes009c'])
            assert annual.revisoes009c.sum()<=sum(bands)
        rows.append([arm,seed,*bands])
pd.DataFrame(rows,columns=['braco','semente','saudavel','atencao','risco','critica']).to_csv(
    OUTPUT/'curvas.csv',index=False)
