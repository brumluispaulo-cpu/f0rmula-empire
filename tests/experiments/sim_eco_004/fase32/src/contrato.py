from pathlib import Path
import csv,sys,hashlib
import pandas as pd
from financial import project
from verify import validate
base=Path('fase32/brutos')
for mode in ['dados','replay']:
    dest=base/'financeiro'/mode
    dest.mkdir(exist_ok=True,parents=True)
    with (dest/'registros_financeiros.csv').open('w') as f:
        w=None
        for arm in sys.argv[1:]:
            for seed in ['530001','530002']:
                p=base/mode/arm/seed
                if arm=='T3' and mode=='replay':p=Path('fase27/dados/T3')/seed
                for line in (p/'SHA256SUMS').read_text().splitlines():
                    h,k=line.split()
                    assert hashlib.sha256((p/k).read_bytes()).hexdigest()==h
                path=p/'anual.csv.zst'
                validate(pd.read_csv(path,low_memory=False))
                for row in pd.read_csv(path,dtype=str).to_dict('records'):
                    data=project(row)
                    data['braco']=arm
                    if w is None:
                        w=csv.DictWriter(f,data,lineterminator='\n')
                        w.writeheader()
                    w.writerow(data)
