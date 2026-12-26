import unittest,tempfile
import numpy as np
from run29 import metrics,model as m
from pathlib import Path
from simulate import Team,Market
from engineering import finish,service
from projects import limits, external_design
from race import DAYS
from copy import deepcopy
from test_d53 import Projects
# Team() uses C1 in historical tests. The T2 experiment explicitly sets C3.
_init=Team.__init__
def prepare_team(self,*args,**kwargs):
    _init(self,*args,**kwargs)
    self.market_arm="C3"
Team.__init__=prepare_team

class Contract(unittest.TestCase):
    def test_supply(self):
        for arm in ('R4','F1','F2','F3','F123'):
            m.ARM=arm
            for level in range(1,11):
                self.assertEqual(m.slots(level),2*level+2 if arm in ('F1','F123') else (1,1,1,3,3,3,4,4,4,5)[level-1])
    def legacy_used(self):
        rng=np.random.default_rng(7)
        for cat in 'BSG':
            for c in limits_for(cat):
                d=limits(cat,7,c)
                v={k:(a['min']+a['max'])/2 for k,a in d.items()}
                u=m.used_attributes_from_new(rng,dict(v,_limits=d))
                self.assertAlmostEqual(m.performance(u,d),.475)
                for k in ['confiabilidade','durabilidade']:self.assertTrue(35<=u[k]<=45)
                self.assertTrue(50<=u['condicao']<=75)
    def test_choice(self):
        self.assertAlmostEqual(m.unit_utility(100,65,65),1)
        a=dict(kind='normal',price=100,days=7,reliability=50,durability=50,condition=100,component='freios')
        b=dict(a,kind='fabrica',durability=10,price=90)
        self.assertEqual(m.sourcing_choice(dict(options=[a,b]),dict(component='freios',deadline=7),0),a)
    def test_project(self):
        t=Team(530001,0,0,"B",0,5,12)
        Market(t.seed,[t])
        t.begin(1)
        t.plan(0)
        c='motor'
        v=t.versions[c]
        old=deepcopy(t.cars[0].units[c].d)
        v.update(confiabilidade=1,durabilidade=50,complexidade=50)
        attr=list(t.catalog['componentes'][c])[:2]
        finish(t,c,(0,attr,.8, 'normal',.4,0,1,[]))
        self.assertGreater(t.versions[c]['confiabilidade'],1)
        self.assertEqual(old,t.cars[0].units[c].d)
        self.assertEqual(external_design(t,c)['confiabilidade'],50)
        self.assertLessEqual(abs(t.versions[c]['complexidade']-50),1)

def limits_for(cat):
    return [c for c in m.CAT['componentes'] if cat!='B' or c not in ('ers','turbo')]

if __name__=='__main__':
    with tempfile.TemporaryDirectory() as d:
        metrics.start(Path(d))
        cases=unittest.defaultTestLoader.loadTestsFromTestCase(Contract)
        for name in ('test_scopes','test_D55','test_D56','test_D54'):
            cases.addTest(Projects(name))
        result=unittest.TextTestRunner(verbosity=2).run(cases)
        metrics.finish()
        if not result.wasSuccessful():raise SystemExit(1)
