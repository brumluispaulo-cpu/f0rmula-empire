import industrial as ind, tempfile
import weekly
import commerce as trade
"""Execução experimental por pares, após validação do controle T3."""
import sys,os,time,hashlib,shutil
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
sys.path[:0]=[str(Path(__file__).resolve().parent),str(Path.cwd())]
import metrics,model
from fase13_run import Observer,world,validate
import pandas as pd
import zstandard as z

class Sessions(Observer):
    def writerow(self,r):
        if r[0]!='seed' and len(r)!=18:
            car=self.team.cars[r[6]-1]
            self.team.session_causes[r[6]-1]=r[7] if r[7]!='sessao' else 'quebra' if car.mech_failed else 'desgaste'
        super().writerow(r)
BASE=Path('fase30')
import industria30 as rev,materiais30 as mat30
import floor104

def hashes(path):
    return ''.join(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+f.name+'\n' for f in sorted(f for f in path.iterdir() if f.suffix in ('.zst','.csv')))

def run(task):
    try:return simulate(task)
    except Exception:
        import traceback
        traceback.print_exc()
        raise

def simulate(task):
    mode,arm,n=task
    years=1 if mode.startswith('curto') else 100
    assert arm in ('EXP-AB','IND30')
    ind.config('EXP-AB')
    rev.rules=rev.Rules(**{k:arm=='IND30' and (k!='hierarquia' or not mode.startswith('curto123')) for k in rev.Rules.__annotations__})
    floor104.enabled=True
    model.ARM="F123"
    seed=530000+n
    folder=BASE/mode/arm/str(seed)
    if folder.exists():
        assert hashes(folder)==(folder/'SHA256SUMS').read_text()
        return
    start=time.monotonic()
    temp=tempfile.TemporaryDirectory(dir=BASE)
    tmp=Path(temp.name)
    metrics.start(tmp)
    with z.open(tmp/'eventos.csv.zst','wb') as f:
        obs=Sessions(f)
        rows=[]
        for row in world(seed,0,years,obs,"V2","C3"):
            rows.append(row)
            if len(rows)%420==0: print(mode,seed,row["year"],round(time.monotonic()-start,1),flush=True)
    metrics.flush()
    metrics.finish()
    if floor104.enabled:floor104.flush(tmp)
    df=pd.DataFrame(obs.rows).fillna(0)
    assert len(rows)==len(df)==42*years
    df.to_csv(tmp/'anual.csv.zst',index=False,compression={'method':'zstd','level':6})
    df=pd.read_csv(tmp/'anual.csv.zst',low_memory=False).fillna(0)
    for k in ('D_externa','D_testes','adaptadas_fabricadas','D_fabricacao','R_vendas'):
        if k not in df:df[k]=0
    validate(df,years)
    assert df.seed.eq(seed).all() and df.arm.eq('A0').all()
    ev=pd.read_csv(tmp/'eventos.csv.zst',usecols=["div","componente",'etapa','origem','centavos','adaptada'])
    assert ev.adaptada.sum()==df.adaptadas_fabricadas.sum()
    test=ev.etapa.eq('teste')
    assert ev.loc[test,'centavos'].sum()==df.D_testes.sum()
    own=ev.origem.eq('fabrica')
    assert ev.loc[own,'centavos'].sum()==df.D_fabricacao.sum()
    assert ev.loc[~own&~test,'centavos'].sum()==df.D_externa.sum()
    factory=pd.read_csv(tmp/'fabrica.csv.zst')
    assert factory.dias.sum()==365*42*years and (factory.ocupada<=factory.capacidade).all()
    (tmp/'SHA256SUMS').write_text(hashes(tmp))
    manifest=(tmp/'SHA256SUMS').read_text()
    if arm=='T3':
        prior=Path('fase27/dados/T3')/str(seed)
        for f in tmp.iterdir():
            assert f.read_bytes()==(prior/f.name).read_bytes(), (arm,seed,f)
    assert df.sessoes.add(df.filter(regex='^ausencia_m1_').sum(axis=1)).eq(96).all()
    def total(pattern):return df.filter(regex=pattern).sum(axis=1)
    assert df.fisicas_inicio.add(df.nascidas).eq(df.fisicas_fim+total('^estudos$|^vendidas_(sucata|terceiros|reciclagem)$')).all()
    assert df.R_vendas.eq(total('^receita_')).all()
    if ind.A:
        assert not (~own&~test).any()
        assert total('^(D_externa|ofertadas|novas_ofertadas|compradas|novas_compradas|(?:normal|usada|expresso|emergencia)_unidades)$').eq(0).all()
    if arm!='T3':
        from installed import summarize
        summarize(tmp/'unidades.csv.zst').to_csv(tmp/'primeira.csv',index=False)
    ind.save(tmp/'industria.csv')
    if arm=='IND30':
        mat30.save(tmp)
        if getattr(rev.rules,"hierarquia",False):
            import prioridade
            prioridade.save(tmp,years)
        a=pd.read_csv(tmp/'industria.csv')
        materials=pd.read_csv(tmp/'materiais.csv.zst')
        develop=pd.read_csv(tmp/'desenvolvimento.csv.zst')
        assert materials.pecas.sum()==df.fabrica_unidades.sum()
        assert materials.desembolso.sum()==df.D_fabricacao.sum()
        assert materials.unidades.sum()==a.consumo_fabrica.sum()
        assert 'consumo_dev' not in a and develop.iniciados.sum()==a.inicios.sum()
        assert a.compras_lote.sum()+a.compras_avulsas.sum()-a.consumo_fabrica.sum()-total('^vendidas_materiais$').sum()==df[df.year==years].materials.sum()
        assert pd.read_csv(tmp/'projetos_tipo.csv.zst').concluidos.sum()==df.projects.sum()

    ev[own].groupby(['div','componente']).size().rename('quantidade').to_csv(tmp/'tipos.csv')
    (tmp/'originais.csv').write_text('arquivo,sha256\n'+''.join(k+','+h+'\n' for h,k in map(str.split,manifest.splitlines())))
    for name in ['eventos','unidades','med02','projetos','estoque']:
        (tmp/(name+'.csv.zst')).unlink()
    (tmp/'SHA256SUMS').write_text(hashes(tmp))
    if mode in ('replay','curto_replay') or arm=='EXP-AB':
        src=BASE/'curto'/arm/str(seed) if mode=='curto_replay' else (BASE if arm=='IND30' else Path('fase29'))/'dados'/arm/str(seed)
        for f in tmp.iterdir():assert f.read_bytes()==(src/f.name).read_bytes(),(f,arm,seed)
    folder.parent.mkdir(exist_ok=True,parents=True)
    tmp.rename(folder)
    print("PASS",mode,arm,seed,round(time.monotonic()-start,1),flush=True)
if __name__=='__main__':
    assert __debug__
    if sys.argv[1].startswith('curto'):
        with ProcessPoolExecutor(2) as pool:
            list(pool.map(run,[(sys.argv[1],'IND30',i) for i in (1,2)]))
        sys.exit()
    for arm in sys.argv[1:]:
        if arm=='IND30':
            for seed in (530001,530002):
                p=BASE/'dados/EXP-AB'/str(seed)
                assert hashes(p)==(Path('fase29/dados/EXP-AB')/str(seed)/'SHA256SUMS').read_text()
        for mode in (['dados','replay'] if arm=='IND30' else ['dados']):
            with ProcessPoolExecutor(2) as pool:
                list(pool.map(run,[(mode,arm,i) for i in (1,2)]))
