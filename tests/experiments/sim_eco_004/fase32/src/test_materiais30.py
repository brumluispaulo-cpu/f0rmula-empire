import unittest
from pathlib import Path
import numpy as np
import industria30 as rev,materiais30 as mat
class Teste(unittest.TestCase):
    def setUp(self):
        rev.rules=rev.Rules(*([True]*11))
    def tearDown(self):
        rev.rules=rev.Rules()
    def test_medias(self):
        rng=np.random.default_rng(530001)
        for p in (0,25,50,75,100):
            a=np.asarray([mat.draws(rng,p,((0,1),)*4,1) for _ in range(30000)])
            self.assertTrue(((a>=0)&(a<=1)).all())
            for k,x in enumerate(a.mean(axis=0)):
                self.assertAlmostEqual(x,rev.target(p,k==2),delta=.01)
    def test_menu(self):
        for u in range(1,13):
            for stock in range(u+1):
                mixes,prices,lo,w=mat.menu(u,stock)
                self.assertTrue(all(sum(m)==u and m[1]>=stock for m in mixes))
                self.assertEqual(prices[0],stock*15000+(u-stock)*8000)
                self.assertTrue((w>=0).all())
    def test_identidade(self):
        from types import SimpleNamespace
        obj=SimpleNamespace(year=1,id=3)
        eng=SimpleNamespace(uid=-42)
        mat.assign(obj,'chassi',[eng])
        with self.assertRaises(AssertionError):mat.assign(obj,'motor',[eng])
        mat.release(obj,'chassi',[eng.uid])
    def test_sorteio(self):
        a,b=(np.random.default_rng(530002) for _ in (1,2))
        bounds=rev.intervals((2,0,0,0,2))
        x=mat.draws(a,90,bounds,4)
        self.assertEqual(x,mat.draws(b,90,bounds,4))
        self.assertNotEqual(x,mat.draws(a,90,bounds,4))
if __name__=='__main__':unittest.main()
