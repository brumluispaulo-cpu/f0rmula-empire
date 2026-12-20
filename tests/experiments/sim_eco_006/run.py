"""Motor 005 imutável. Um processo novo por mundo, diagnóstico externo aos CSVs."""
from pathlib import Path
from collections import Counter
import os,sys,tempfile
from reputation import controls,update

ROOT=Path(__file__).resolve().parent
OLD=ROOT.parent/'sim_eco_005'
os.chdir(ROOT.parent/'sim_eco_004')
sys.path[:0]=[str(OLD/'src'),str(Path.cwd())]
import run17 as engine
import commerce as market
import race
import pandas as pd

CAUSES=['crise financeira','insolvência','falta de peça ou carro','falta de piloto',
        'regra de inscrição','outra']
SESSIONS=('TL1','TL2','Q','GP')

def classify(t,obs,attended):
    if attended:
        return 2,'interrupcao_sem_reposicao'
    if not obs.drivers:
        return 3,'sem_piloto'
    if not obs.eligible:
        return 2,'sem_carro_apto_com_piloto'
    traveled=t.audit['viagens']>obs.travel
    price=t.tyre_price if traveled else t.logistics
    item='pneus' if traveled else 'logistica'
    if t.cash<price:
        return (1 if t.insolvent else 0),'caixa_'+item
    if t.available()<price:
        return 5,'teto_'+item
    return 5,'nao_identificada'

class Audit(engine.Observer):
    def before(self,t,drivers,gp):
        super().before(t,drivers,gp)
        self.attended=0
        self.eligible=any(race.complete(t,c) for c in t.cars[:len(drivers)])

    def session(self,t,car,gp,seat,j,initial,exposure,km,hazard,temp,ag,broken,failure):
        self.attended=max(self.attended,j+1)
        if broken is not None:
            key=getattr(car.units[broken],'supplier006',None)
            if key is not None:
                failures[key]+=1

    def after(self,t,gp):
        n=self.attended
        assert (n==4)==any(c.started for c in t.cars)
        idx=((t.year-1)*42+t.id)*24+gp
        assert presence[idx]==255
        presence[idx]=n
        if n<4:
            code,detail=classify(t,self,n)
            for s in SESSIONS[n:]:
                missing.append((t.year,t.id,t.c,gp+1,s,CAUSES[code],detail,
                                int(t.crisis),int(t.insolvent),t.delay))
        super().after(t,gp)

original_record=market.record
def record(t,u,paid):
    offer=getattr(u,'offer',None) or t.new[u.c]
    key=t.c,offer['maker']
    u.supplier006=key
    q=(offer['attrs']['confiabilidade']-30-5*t.i)*100/15
    assert -1e-9<=q<=100+1e-9
    qualities[key]+=q
    original_record(t,u,paid)

def close():
    for cat,ratings in market.ratings.items():
        rates=[100*failures[cat,j]/market.sales[cat,j] if market.sales[cat,j] else 0
               for j in range(5)]
        mean=sum(rates)/5
        for j,r in enumerate(ratings):
            key=cat,j
            n=market.sales[key]
            q=qualities[key]/n if n else None
            ratings[j]=update(r,q,rates[j]-mean)
            market.history.append((market.year,cat,market.NAMES[j],r,n,ratings[j]))
            inputs.append((market.year,cat,market.NAMES[j],q,failures[key],rates[j],mean))
    market.sales.clear()
    market.quality.clear()
    failures.clear()
    qualities.clear()
    market.year+=1

def world(i):
    global presence,missing,failures,qualities,inputs
    presence=bytearray([255])*100800
    missing,inputs=[],[]
    failures,qualities=Counter(),Counter()
    engine.Observer=Audit
    seed=530000+i
    if arm=='87':
        market.record,market.close=record,close
    with tempfile.TemporaryDirectory(dir=ROOT) as tmp:
        work=Path(tmp)
        engine.BASE=work
        engine.run(('dados','Completo86',i))
        result=work/'dados/Completo86'/str(seed)
        assert 255 not in presence and len(missing)==403200-sum(presence)
        if arm=='86':
            orig=OLD/'dados/Completo86'/str(seed)
            assert (OLD/'observacao/Completo86'/f'{seed}.bin').read_bytes()==presence
            for f in orig.iterdir():
                assert f.read_bytes()==(result/f.name).read_bytes(),f.name
            result=work/'trace'
            result.mkdir()
        else:
            assert len(inputs)==1500
            pd.DataFrame(inputs,columns='ano divisao fabricante qualidade quebras taxa media'.split()).to_csv(result/'insumos.csv.zst',index=False)
        (result/'presenca.bin').write_bytes(presence)
        pd.DataFrame(missing,columns='ano equipe divisao gp sessao causa motivo crise insolvencia atraso'.split()).to_csv(result/'ausencias.csv.zst',index=False)
        dest=ROOT/'dados'/arm/str(seed)
        if stage=='replay':
            assert sorted(p.name for p in result.iterdir())==sorted(p.name for p in dest.iterdir())
            for f in result.iterdir():
                assert f.read_bytes()==(dest/f.name).read_bytes(),f.name
        else:
            dest.parent.mkdir(parents=True,exist_ok=True)
            result.rename(dest)
        print('OK',arm,stage,seed,len(missing),flush=True)

if __name__=='__main__':
    controls()
    arm,stage,start=sys.argv[1:]
    assert arm in ('86','87') and start in ('1','3','5','7')
    assert stage=='dados' or (stage=='replay' and arm=='87' and start=='1')
    if arm=='87' and start!='1':
        assert (ROOT/'logs/PORTAO').read_text().startswith('PASSOU')
    with engine.ProcessPoolExecutor(2) as pool:
        list(pool.map(world,[int(start),int(start)+1]))
