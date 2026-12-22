"""Confere a origem das insolvências de Gold em SEL e LATE."""
from diagnosis import ROOT,E,seeds,pd,write
rows=[]
for name,path in [('SEL',E),('LATE',ROOT/'181')]:
    for seed in seeds:
        file=path/'dados/SEL'/str(seed)/'anual.csv.zst'
        a=pd.read_csv(file,usecols=['category','year','id','failure']).sort_values(['id','year'])
        a['origem']=a.groupby('id').category.shift().fillna('inicial')
        for origin,g in a[a.category=='G'].groupby('origem'):
            rows.append(dict(braco=name,semente=seed,origem=origin,exposicoes=len(g),casos=g.failure.sum()))
write(pd.DataFrame(rows),'gold_origem')
