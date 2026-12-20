"""Da raiz de sim_eco_004, executar com python -B fase17/src/run17.py gate ou final."""
import sys,os,time,hashlib,shutil
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
sys.path[:0]=[str(Path(__file__).resolve().parent),str(Path.cwd())]
import metrics,model
from fase13_run import Observer,world,validate
import pandas as pd
import zstandard as z

BASE=Path('../sim_eco_005')
ARMS=['R4','F1','F2','F3','F123']
def hashes(path):
    return ''.join(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.name+'\n' for f in sorted(path.glob('*.zst')))

def run(task):
    mode,arm,n=task
    model.ARM='F123'
    seed=530000+n
    import commerce
    model.COMPLETE=arm in ('Completo','Completo86')
    model.OPENING86=arm=='Completo86'
    if model.COMPLETE:
        model.EXCLUDED=commerce.EXCLUDED
        commerce.reset(seed)
    folder=BASE/mode/arm/str(seed)
    if folder.exists():
        assert hashes(folder)==(folder/'SHA256SUMS').read_text()
        return
    start=time.monotonic()
    tmp=folder.with_name('tmp'+str(seed))
    tmp.mkdir(parents=True,exist_ok=True)
    metrics.start(tmp)
    with z.open(tmp/'eventos.csv.zst','wb') as f:
        obs=Observer(f)
        rows=list(world(seed,0,100,obs,'V2','C3'))
    if model.COMPLETE:
        commerce.close()
        pd.DataFrame(commerce.history,columns='ano divisao fabricante inicio vendas fim'.split()).to_csv(tmp/'reputacao.csv.zst',index=False)
    metrics.flush()
    metrics.finish()
    df=pd.DataFrame(obs.rows).fillna(0)
    assert df.fila_entradas.sum()==df.fila_inicios.sum()+df.fila_cancelada.sum()+df.loc[df.year==100,"fila_final"].sum()
    assert df.espera_posto.sum()<=df.fila_dias.sum()
    if model.COMPLETE:
        assert df.revenda_testes.sum()==sum(row[4] for row in commerce.history)
    assert len(rows)==len(df)==4200
    df.to_csv(tmp/'anual.csv.zst',index=False,compression={'method':'zstd','level':6})
    df=pd.read_csv(tmp/'anual.csv.zst',low_memory=False)
    validate(df)
    assert df.seed.eq(seed).all() and df.arm.eq('A0').all()
    ev=pd.read_csv(tmp/'eventos.csv.zst',usecols=['etapa','origem','centavos','adaptada'])
    assert ev.adaptada.sum()==df.adaptadas_fabricadas.sum()
    test=ev.etapa.eq('teste')
    assert ev.loc[test,'centavos'].sum()==df.D_testes.sum()
    own=ev.origem.eq('fabrica')
    assert ev.loc[own,'centavos'].sum()==df.D_fabricacao.sum()
    assert ev.loc[~own&~test,'centavos'].sum()==df.D_externa.sum()
    factory=pd.read_csv(tmp/'fabrica.csv.zst')
    assert factory.dias.sum()==365*4200 and (factory.ocupada<=factory.capacidade).all()
    (tmp/'SHA256SUMS').write_text(hashes(tmp))
    if mode=='replay':
        src=BASE/'dados'/arm/str(seed)
        assert hashes(src)==hashes(tmp)
        for f in tmp.iterdir():
            assert f.read_bytes()==(src/f.name).read_bytes()
        shutil.rmtree(tmp)
    else:tmp.rename(folder)
    print(mode,arm,seed,round(time.monotonic()-start,2),flush=True)
