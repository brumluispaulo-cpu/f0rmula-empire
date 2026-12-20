"""Executar em sim_eco_004 com python3 -B ../sim_eco_005/src/test86.py."""
from pathlib import Path
from tempfile import TemporaryDirectory
from run17 import metrics, model as m
from simulate import Team, Market, initial
import commerce

expected={'asa_dianteira','asa_traseira','assoalho','sidepods','cobertura','chassi','motor'}
assert commerce.EXCLUDED==expected
m.ARM='F123'
m.COMPLETE=True
m.EXCLUDED=commerce.EXCLUDED

def opening(seed,corrected):
    commerce.reset(seed)
    m.OPENING86=corrected
    teams=[Team(seed,0,i,*d) for i,d in enumerate(initial(seed))]
    for t in teams:
        t.market_arm='C3'
    Market(seed,teams)
    for t in teams:
        t.begin(1)
    return teams

with TemporaryDirectory() as p:
    metrics.start(Path(p))
    for seed in range(530001,530009):
        old=opening(seed,False)
        new=opening(seed,True)
        assert len(new)==42
        for a,b in zip(old,new):
            assert a.balance==b.balance
            assert a.estimates==b.estimates
            for c in expected:
                assert b.versions[c]==a.estimates[c] and b.design[c]=='abertura'
            for c in set(b.versions)-expected:
                assert a.versions[c]==b.versions[c]
            for u,v in zip(a.cars,b.cars):
                assert {c:x.d for c,x in u.units.items()}=={c:x.d for c,x in v.units.items()}
        print(seed,'42 equipes · 294 projetos exclusivos · patrimônio e kits físicos conferidos')
    metrics.finish()
