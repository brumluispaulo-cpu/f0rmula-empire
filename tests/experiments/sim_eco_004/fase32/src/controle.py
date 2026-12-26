import industrial as ind
import weekly
import commerce as trade
"""Execução experimental por pares, após validação do controle T3."""
import sys,os,time,hashlib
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
from registro32 import Diario,checkpoint,carregar_local
class Instrumentado(Sessions):
    def __init__(self,f,tmp,seed):
        super().__init__(f)
        self.tmp=tmp
        self.diario=Diario(tmp/'diario.jsonl.zst',seed)
    def session(self,*args):pass
    def checkpoint(self,teams,market,y):
        p=self.tmp/f'ano-{y}.pkl.zst'
        digest=checkpoint(p,teams,market,y)
        ano,equipes,m,owners=carregar_local(p,digest)
        assert ano==y and len(equipes)==42 and m.uid==market.uid
        assert owners==mat30.owners
        for a,b in zip(teams,equipes):
            assert (a.id,a.cash,a.live,a.ai.bit_generator.state)==(b.id,b.cash,b.live,b.ai.bit_generator.state)
BASE=Path('fase32/brutos')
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
    assert mode in ("curto","instrumentado") and arm=="IND30" and n in (1,2)
    years=1
    assert arm in ('EXP-AB','IND30')
    ind.config('EXP-AB')
    rev.rules=rev.Rules(**{k:arm=='IND30' and (k!='hierarquia' or not mode.startswith('curto123')) for k in rev.Rules.__annotations__})
    floor104.enabled=True
    model.ARM="F123"
    seed=530000+n
    folder=BASE/mode/arm/str(seed)
    if folder.exists():
        assert hashes(folder)==(folder/'SHA256SUMS').read_text()
        assert (folder/'originais.csv').read_bytes()==(Path('fase30/curto/IND30')/str(seed)/'originais.csv').read_bytes()
        return
    start=time.monotonic()
    tmp=folder
    tmp.mkdir(parents=True,exist_ok=False)
    metrics.start(tmp)
    with z.open(tmp/'eventos.csv.zst','wb') as f:
        obs=Sessions(f) if mode=="curto" else Instrumentado(f,tmp,seed)
        rows=[]
        for row in world(seed,0,years,obs,"V2","C3"):
            rows.append(row)
            if len(rows)%420==0: print(mode,seed,row["year"],round(time.monotonic()-start,1),flush=True)
    if mode=="instrumentado":obs.diario.fechar()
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
    manifest=''.join(line for line in (tmp/'SHA256SUMS').read_text().splitlines(True) if 'jsonl.zst' not in line and 'pkl.zst' not in line)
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
    (tmp/'SHA256SUMS').write_text(hashes(tmp))
    ref=Path('fase30/curto/IND30')/str(seed)
    for file in ref.iterdir():
        if file.name!='SHA256SUMS':
            assert file.read_bytes()==(tmp/file.name).read_bytes(),file
    for h,k in map(str.split,manifest.splitlines()):
        print(seed,k,h,flush=True)
    print("PASS",mode,seed,flush=True)
if __name__=='__main__':
    assert __debug__
    with ProcessPoolExecutor(2) as pool:
        list(pool.map(run,[(sys.argv[1] if len(sys.argv)>1 else "curto",'IND30',i) for i in (1,2)]))
