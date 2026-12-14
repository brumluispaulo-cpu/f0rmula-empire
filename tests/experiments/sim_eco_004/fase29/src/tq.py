from check21 import fixture,m,metrics,Path,TemporaryDirectory,pickle,unittest,Unit,deepcopy
import floor104 as f,engineering as eng,projects
from types import SimpleNamespace
f.enabled=True
def low(t,mode='desenvolvido'):
    v=t.versions['motor'].copy()
    t.design['motor']=mode
    v.update(confiabilidade=8,durabilidade=7,complexidade=9)
    for k,b in projects.limits(t.c,(t.year-1)//5,'motor').items():
        v[k]=b['min'] if b['sentido']=='+' else b['max']
    t.versions['motor']=v
    return v
def build(t):
    return Unit(t,'motor',t.versions['motor'],4,'fabrica')
class Quality(unittest.TestCase):
    def setUp(self):self.t=fixture()
    def test_TQ01(self):
        low(self.t)
        u=build(self.t)
        self.assertTrue(min(u.perf.values())>=.4-1e-12)
        self.assertEqual((u.d['confiabilidade'],u.d['durabilidade']),(40,40))
    def test_TQ02(self):
        t=self.t
        low(t)
        t.year=6
        eng.opening(t)
        u=build(t)
        self.assertEqual(u.flags['excecao'],'d54')
        self.assertLess(u.d['confiabilidade'],40)
    def test_TQ03(self):
        low(self.t)
        self.assertEqual(build(self.t).d['complexidade'],9)
    def test_TQ04(self):
        for mode in ('desenvolvido','adaptado','abertura','adquirido'):
            low(self.t,mode)
            u=build(self.t)
            self.assertEqual((u.hp,u.commercial),(100,100))
    def test_TQ05(self):
        for mod in ('rapido','normal','prolongado'):
            t=fixture()
            low(t,'adaptado')
            eng.finish(t,'motor',(1,['potencia'],.5,mod,.1,2,.6,()))
            self.assertEqual(t.design['motor'],'desenvolvido')
            self.assertEqual(t.versions['motor']['confiabilidade'],40)
            self.assertLessEqual(abs(t.estimates['motor']['confiabilidade']-40),4.00001)
            self.assertEqual(build(t).flags['excecao'],'')
    def test_TQ06(self):
        t=self.t
        t.versions['motor']=f.apply(t,'motor',low(t))[0]
        t.skill[2]['precisao']=0
        series=[build(t) for i in range(100)]
        self.assertGreater(max(max(u.perf.values()) for u in series),.4)
        self.assertTrue(any(u.flags['piso_aplicado'] for u in series))
        for u in series:self.assertTrue(all(.4-1e-12<=x<=1 for x in u.perf.values()))
    def test_TQ07(self):
        directions=set()
        for cat in 'BSG':
            for cycle in range(20):
                t=SimpleNamespace(c=cat,year=cycle*5+1)
                for c in m._opening_layout(cat)[0]:
                    lim=projects.limits(cat,cycle,c)
                    v={a:(r['min'] if r['sentido']=='+' else r['max']) for a,r in lim.items()}
                    v.update(confiabilidade=60,durabilidade=90,complexidade=10)
                    out,_=f.apply(t,c,v)
                    for k,r in lim.items():
                        directions.add(r['sentido'])
                        self.assertTrue(r['min']<=out[k]<=r['max'])
                        self.assertAlmostEqual(metrics.scores(t,c,out)[k],.4)
        self.assertEqual(directions,{'+','-'})
    def test_TQ08(self):
        t=self.t
        v=low(t)
        car=t.cars[0].units['motor']
        old=deepcopy((v,car.d))
        build(t)
        self.assertEqual((v,car.d),old)
    def test_TQ09(self):
        vals=[]
        for player in (True,False):
            t=fixture()
            t.player=player
            low(t)
            vals.append(build(t).d)
        self.assertEqual(*vals)
    def test_TQ10(self):
        for name in ('model','sourcing','planning','weekly','commerce','prevention','projects','race','simulate'):
            self.assertEqual(*[Path('fase%d/src/%s.py'%(phase,name)).read_bytes() for phase in (26,27)])
        self.assertAlmostEqual(m.project_quality(.8,.6,.5,'rapido',.1),.4*.8+.25*.6+.15*.5+.1*.6+.1*.1)
    def test_TQ11(self):
        def seq(t):
            low(t)
            return pickle.dumps([build(t).d for _ in range(10)])
        self.assertEqual(seq(fixture()),seq(fixture()))
    def test_TQ12(self):
        raw=low(self.t)
        a,_=f.apply(self.t,'motor',raw)
        b,info=f.apply(self.t,'motor',a)
        self.assertEqual(a,b)
        self.assertFalse(info[0]['piso_aplicado'])
    def test_TQ13(self):
        t=self.t
        low(t,'abertura')
        u=build(t)
        self.assertEqual(u.flags['excecao'],'d10')
        self.assertEqual(u.d['confiabilidade'],8)
        eng.finish(t,'motor',(1,['potencia'],.5,'normal',.1,0,.6,()))
        self.assertGreaterEqual(build(t).d['confiabilidade'],40)
if __name__=='__main__':
    m.ARM='F123'
    with TemporaryDirectory() as d:
        metrics.start(Path(d))
        result=unittest.main(verbosity=2,exit=False)
        metrics.finish()
        if not result.result.wasSuccessful():raise SystemExit(1)
