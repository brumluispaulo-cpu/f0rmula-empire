from pathlib import Path
from runpy import run_path
import sys
import pandas as pd
import numpy as np
base=Path(sys.argv[1])
lib=run_path('FEM-CDX-analisar.py')
d=pd.read_csv(base/'horizontes_brutos/progressao_categoria.csv.gz')
rows=[]
for year,block in d.groupby('season'):
    assert len(block)==5376
    unavailable=np.full(len(block),np.nan)
    rows.extend(lib['summarize'](block.reset_index(drop=True),'D',year,unavailable,unavailable,unavailable))
pd.concat(rows).drop(columns=['insolvent_acc_pct','insolvencies_acc','expired_acc_pct','never_expired_pct','engineering_acc_real']).to_csv('tabelas/FEM-CDX-D-anos.csv.gz',index=False)
t=pd.read_csv(base/'tables/titulos_janelas.csv')
t=t[(t.arm=='progressao_categoria')&t.tier.notna()].copy()
t.to_csv('tabelas/FEM-CDX-D-janelas.csv',index=False)
