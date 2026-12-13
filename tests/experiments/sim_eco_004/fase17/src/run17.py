"""Da raiz de sim_eco_004, executar com python -B fase17/src/run17.py gate ou final."""
import sys,os,time,hashlib,shutil
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
sys.path[:0]=[str(Path(__file__).resolve().parent),str(Path.cwd())]
import metrics,model
from fase13_run import Observer,world,validate
import pandas as pd
import zstandard as z

BASE=Path('fase17')
ARMS=['R4','F1','F2','F3','F123']
def hashes(path):
    return ''.join(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.name+'\n' for f in sorted(path.glob('*.zst')))

def run(task):
    mode,arm,n=task
    model.ARM=arm
    seed=530000+n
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
    metrics.flush()
    metrics.finish()
    df=pd.DataFrame(obs.rows).fillna(0)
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

if __name__=='__main__':
    mode=sys.argv[1]
    assert __debug__ and mode in ('gate','final')
    if mode=='final':assert (BASE/'PORTAO').read_text().startswith('PASSOU')
    with ProcessPoolExecutor(2) as pool:
        for arm in (ARMS if mode=='gate' else ARMS[1:]):
            for stage in (['dados','replay'] if mode=='gate' else ['dados']):
                for i in ([1] if mode=='gate' else [3,5,7]):
                    list(pool.map(run,[(stage,arm,n) for n in (i,i+1)]))
