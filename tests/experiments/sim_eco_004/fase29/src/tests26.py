from check21 import fixture,spare,m,metrics,Path,TemporaryDirectory,np,pickle,unittest
import commerce as c
import weekly as w
from types import SimpleNamespace
from people import stream

def team():
    t=fixture()
    t.observer=SimpleNamespace(test=lambda *a:None)
    t.cash=t.cap=10**15
    t.reserve=0
    t.f['supercomputador']=1
    return t

def buy(t,i):
    typ=t.eligible[t.types[t.week][i]]
    opt=next(o for o in w.options(t,typ,t.week*7,100,500,500,()) if o['pos']==i)
    return w.take(t,typ,opt)

class Offers(unittest.TestCase):
    def test_E7_E15(self):
        a=team()
        b=team()
        stream(530001,1,14,0).random(200)
        x=buy(a,7)
        y=buy(a,5)
        self.assertEqual(pickle.dumps(y),pickle.dumps(buy(b,5)))
        self.assertEqual(pickle.dumps(x),pickle.dumps(buy(b,7)))
        for t,i in [(a,1),(b,0)]:
            typ=t.eligible[t.types[0][i]]
            self.assertTrue(w.start_test(t,typ,i,0))
        self.assertEqual(a.real_grid.tobytes(),b.real_grid.tobytes())
        self.assertEqual(a.error_grid.tobytes(),b.error_grid.tobytes())
        self.assertEqual(buy(a,4),buy(b,4))
    def test_E8(self):
        t=team()
        u=spare(t)
        u.hp=62
        before=pickle.dumps(t.listed)
        c.sell(t,u,0)
        self.assertEqual(before,pickle.dumps(t.listed))
        self.assertNotIn(u.identity,t.live)
        c.account(t)
        self.assertEqual(c.sale_destination(50,True),'terceiros')
        self.assertEqual(c.sale_destination(99,False),'reciclagem')
        self.assertEqual(c.sale_destination(0,False),'sucata')
        self.assertEqual(c.sale_destination(49.999,True),'reciclagem')
    def test_E9(self):
        t=team()
        a=w.actual(t,2)
        self.assertNotEqual(a["confiabilidade"]%1,0)
        self.assertEqual(pickle.loads(pickle.dumps(a)),a)
        self.assertEqual(pickle.loads(pickle.dumps(t.error_grid)).tobytes(),t.error_grid.tobytes())
    def test_E11(self):
        t=team()
        self.assertEqual(sum(map(len,t.listed.values())),10)
        self.assertFalse(set(t.listed)&m.EXCLUDED)
        buy(t,1)
        w.refresh(t,6)
        self.assertEqual(sum(map(len,t.listed.values())),9)
        w.refresh(t,7)
        self.assertEqual(sum(map(len,t.listed.values())),10)
        self.assertEqual(t.audit['novas_expiradas'],9)
    def test_E12_E13(self):
        t=team()
        typ=t.eligible[t.types[0][0]]
        est=w.display(t,0,0)
        real=w.actual(t,0)
        for k in real:
            self.assertLessEqual(abs(est[k]-real[k]),abs(real[k])*.2+1e-9)
        self.assertNotEqual(real,est)
        options=list(w.options(t,typ,0,100,500,500,()))
        self.assertEqual(options[0]['reliability'],est['confiabilidade'])
        self.assertTrue(all('attrs' not in o for o in options))
        self.assertEqual(w.display(t,0,6),est)
        self.assertTrue(w.start_test(t,typ,0,0))
        self.assertEqual(w.display(t,0,2),est)
        self.assertEqual(w.display(t,0,3),real)
        self.assertEqual(w.display(t,0,6),real)
        self.assertEqual(w.take(t,typ,next(o for o in w.options(t,typ,3,100,500,500,()) if o['pos']==0)),real)
        self.assertEqual(buy(t,1),w.actual(t,1))
    def test_A13(self):
        t=team()
        typ=t.eligible[t.types[0][0]]
        bal=t.cash
        xp=pickle.dumps(t.knowledge)
        self.assertFalse(w.start_test(t,typ,0,5))
        self.assertTrue(w.start_test(t,typ,0,0))
        self.assertEqual(t.cash,bal-m.test_cost("sc","projeto","proprio",t.c,t.year))
        self.assertEqual(t.tests['sc'],1)
        other=t.eligible[t.types[0][1]]
        self.assertFalse(w.start_test(t,other,1,2))
        t.tests['sc']=7
        bal=t.cash
        self.assertTrue(w.start_test(t,other,1,3))
        self.assertEqual(t.cash,bal-m.test_cost("sc","projeto","externo",t.c,t.year))
        self.assertEqual(xp,pickle.dumps(t.knowledge))
        w.refresh(t,7)
        t.tests['sc']=50
        self.assertFalse(w.start_test(t,t.eligible[t.types[1][0]],0,7))
    def test_E14(self):
        for cat in "BSG":
            for typ in m.CAT['componentes']:
                if cat=='B' and typ in ('ers','turbo'): continue
                a=w.attributes(cat,0,typ,w.draw(np.random.default_rng(1),16))
                b=w.attributes(cat,0,typ,w.draw(np.random.default_rng(1),16),(5,15,55))
                self.assertEqual(a['complexidade'],b['complexidade'])
                self.assertEqual(a['confiabilidade']-5,b['confiabilidade'])
                self.assertEqual(a['durabilidade']-15,b['durabilidade'])
                for k,f in w.limits(cat,0,typ).items():
                    lo=f['min'] if f['sentido']=='+' else f['max']
                    self.assertAlmostEqual(b[k]-lo,.95*(a[k]-lo),9)
if __name__=='__main__':
    m.ARM='F123'
    with TemporaryDirectory() as d:
        metrics.start(Path(d))
        result=unittest.main(verbosity=2,exit=False)
        metrics.finish()
        if not result.result.wasSuccessful():raise SystemExit(1)
