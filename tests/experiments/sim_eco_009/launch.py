"""Execute em processo novo contra a árvore de 2513a21."""
import csv
import filecmp
from pathlib import Path
import sys
import tempfile

HERE = Path(__file__).resolve().parent
arm, index = sys.argv[2], int(sys.argv[3])
assert arm in ('A0','A','C','D','E') and 1 <= index <= 8
base = Path(sys.argv[1]).resolve() / 'tests/experiments'
sys.path.insert(0, str(base/'sim_eco_008'))
import world

def replace(path, old, new):
    text = path.read_text()
    assert text.count(old) == 1, old
    path.write_text(text.replace(old, new))

out = HERE/'dados'/arm/str(530000+index)
out.parent.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(dir=HERE) as tmp:
    work = Path(tmp)
    world.derive(work,50)
    replace(work/'model.py','50, 60, 65)[min(8, d)', '50)[min(6, d)')
    if arm != 'A0':
        replace(work/'model.py','                3,\n            ],','                4,\n            ],')
        replace(work/'people.py','role == 7 and j == 2','role == 7 and j >= 2')
        import policy
        policy.prepare(arm,work,world.src,replace)
    sys.path[:0] = [tmp,str(world.old),str(base/'sim_eco_006')]
    import pair, finance
    pair.arm,pair.stage='88','dados'
    original=finance.install
    streams=[]
    def setup():
        original()
        streams.extend(world.instrument(pair,finance,work))
        if arm in ("C","E"): policy.financial(work,streams)
    finance.install=setup
    previous=pair.Audit.after
    with (work/'vagas.csv').open('w') as f:
        rows=csv.writer(f)
        rows.writerow('ano equipe perfil gp vaga sessoes estagio motivo'.split())
        def after(self,t,gp):
            if gp==0 and t.id==0:
                print(t.year,flush=True)
            assert max(self.seats)==self.attended
            if arm in ("C","E"):
                t.history009=(getattr(t,"history009",[])+[1-sum(self.seats)/8])[-24:]
            for seat,n in enumerate(self.seats):
                stage,why='',''
                if n<4:
                    if n: stage,why='sessao','interrupcao'
                    elif seat>=self.drivers: stage,why='escalacao','piloto'
                    elif arm in ('C','E') and seat not in t.selected009: stage,why='corte',t.reason009 or 'carro'
                    elif t.block88: stage,why='transporte','limite'
                    elif getattr(t,'cap88',False): stage,why='transporte','teto'
                    elif not pair.race.complete(t,t.cars[seat]): stage,why='preparo','carro'
                    else: stage,why='compra','pneus'
                rows.writerow([t.year,t.id,t.profile,gp+1,seat+1,n,stage,why])
            previous(self,t,gp)
        pair.Audit.after=after
        pair.world(index)
    for stream in streams: stream.close()
    folder=work/'dados/88'/out.name
    for path in [work/'vagas.csv',*work.glob('*.zst')]:
        path.rename(folder/path.name)
    (folder/'unidades.csv.zst').unlink()
    if "--replay" in sys.argv:
        assert {p.name for p in folder.iterdir()} == {p.name for p in out.iterdir()}
        for p in folder.iterdir():
            assert filecmp.cmp(p,out/p.name,shallow=False),p.name
        print("BYTE OK",arm,out.name,flush=True)
    else:
        folder.rename(out)
