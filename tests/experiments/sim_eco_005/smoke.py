import sys,os,tempfile
from pathlib import Path
root=Path(__file__).resolve().parent
os.chdir(root.parent/'sim_eco_004')
sys.path[:0]=[str(root/'src'),str(Path.cwd())]
import run17 as r
r.model.ARM='F123'
r.model.COMPLETE=sys.argv[1]=='Completo'
if r.model.COMPLETE:
    import commerce
    commerce.reset(530001)
    r.model.EXCLUDED=commerce.EXCLUDED
with tempfile.TemporaryDirectory() as path:
    path=Path(path)
    r.metrics.start(path)
    with r.z.open(path/'ev.zst','wb') as stream:
        obs=r.Observer(stream)
        rows=list(r.world(530001,0,int(sys.argv[2]),obs,'V2','C3'))
    r.metrics.finish()
    d=r.pd.DataFrame(obs.rows).fillna(0)
    print(d[['gps','fila_entradas','fila_inicios','sem_posto']].sum())
