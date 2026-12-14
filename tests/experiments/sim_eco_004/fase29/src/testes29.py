from check21 import fixture, m, unittest
from unittest.mock import patch
import industrial as ind, weekly, prevention, sourcing
class Experimento(unittest.TestCase):
    def tearDown(self):ind.config('T3')
    def test_combinacoes(self):
        for arm,a,b in [('T3',0,0),('EXP-A',1,0),('EXP-B',0,1),('EXP-AB',1,1)]:
            ind.config(arm)
            self.assertEqual((ind.A,ind.B),(a,b))
            t=fixture()
            sourcing.month(t,0)
            weekly.refresh(t,0)
            self.assertEqual((len(t.offers),sum(map(len,t.listed.values()))),(0,0) if a else (8,10))
            self.assertEqual(m.logistics_capacity('E1','G')['extras'],28 if b else 10)
    def test_sem_geracao(self):
        ind.config('EXP-A')
        with patch.object(weekly,'draw',side_effect=AssertionError),patch.object(weekly,'used_offer',side_effect=AssertionError):
            t=fixture()
            for i in range(12):sourcing.month(t,i)
            for i in range(365):
                weekly.refresh(t,i)
                weekly.test_needed(t,i)
            weekly.close(t)
    def test_fabrica_ou_nada(self):
        ind.config('EXP-AB')
        t=fixture()
        t.cap=t.cash=10**14
        for c in t.versions:
            self.assertIsNone(sourcing.choose(t,c,0,100,False,1,0,10**14))
            if not t.versions[c]:continue
            self.assertEqual(sourcing.choose(t,c,0,100,True,1,0,10**14)['kind'],'fabrica')
    def test_sem_resgate(self):
        ind.config('EXP-A')
        with patch.object(m,'emergency_purchase',side_effect=AssertionError):
            self.assertIsNone(prevention.rescue(None,None,'Q',0,1))
    def test_limites(self):
        t=fixture()
        for c in 'BSG':
            for i,k in enumerate(m.COMPANIES):
                ind.config('T3')
                before=m.logistics_capacity(k,c)
                fee=m.logistics_cost(c,k,10**10,1)
                ind.config('EXP-B')
                cap=2*(14+5*i)
                self.assertEqual(m.logistics_capacity(k,c),dict(before,extras=cap))
                self.assertEqual(m.logistics_cost(c,k,10**10,1),fee)
                ind.load(t,k,[object() for j in range(cap)])
                for j in (1,2):self.assertEqual(ind.row(t)[f'pico_{k}_{j}'],cap//2)
                with self.assertRaises(AssertionError):ind.load(t,k,[object() for j in range(cap+1)])
                with self.assertRaises(AssertionError):ind.load(t,k,[next(iter(t.cars[0].units.values()))])
    def test_escolha(self):
        ind.config('EXP-B')
        for n in range(80):
            k=m.choose_logistics(dict(extras=n,category='B',year=1,normal_cap_cents=10**10,human=True),1)
            self.assertEqual(k,m.COMPANIES[min(4,max(0,(n-19)//10))])
from check21 import metrics, TemporaryDirectory, Path
if __name__=='__main__':
    m.ARM='F123'
    with TemporaryDirectory() as d:
        metrics.start(Path(d))
        result=unittest.main(verbosity=2,exit=False)
        metrics.finish()
        if not result.result.wasSuccessful():raise SystemExit(1)
