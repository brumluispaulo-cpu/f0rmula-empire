import unittest
from collections import Counter
from types import SimpleNamespace as NS
import run17
import commerce, industrial, race, model, sourcing
from people import stream

class Rules(unittest.TestCase):
    def setUp(self):
        model.ARM='F123'
        self.t=NS(seed=530001,year=1,id=0,i=0,c='B',mult=1,cost=lambda p:round(p*100),
                  f={'fabrica':1,'almoxarifado':1},audit=Counter(),waiting=[],
                  versions={c:True for c in model.CAT['componentes'] if c not in ('ers','turbo')},
                  offer_month=0,materials=0,spares=[],pending=[],cars=[],cash=0)
        commerce.reset(self.t.seed)
        commerce.start(self.t)

    def test_capacity_and_no_reservation(self):
        t=self.t
        for i in range(8):
            industrial.enqueue(t,'freios',i)
        self.assertEqual((t.cash,t.materials,len(t.waiting)),(0,0,4))
        self.assertEqual(industrial.dispatch(t,8,0,0),0)
        self.assertEqual(len(t.waiting),4)

    def test_transport(self):
        t=self.t
        t.cutoff=9.5
        t.cars=[NS(units={})]
        t.spares=[NS(c='motor',ready=d,hp=80) for d in (9.5,9.51)]
        self.assertEqual(race.manifest(t,2),t.spares[:1])

    def test_seat(self):
        a,b=[NS(units={'motor':object()},quota={}) for _ in range(2)]
        b.units=a.units.copy()
        for car in (a,a,b):
            self.assertFalse(race.register_units(self.t,car))
        self.assertEqual([len(x.quota['motor']) for x in (a,b)],[1,1])

    def test_mass(self):
        t=self.t
        car=NS(units={'motor':NS(d={'peso':model.CAT['componentes']['motor']['peso']['faixas']['B']['ref']})})
        delta=industrial.mean_delta(t,car)
        car.units['motor'].d['peso']*=1+1/120
        self.assertAlmostEqual((industrial.mean_delta(t,car)-delta)*90,.03)

    def test_market(self):
        t=self.t
        offers=commerce.catalog(t)
        self.assertEqual(len(offers),10)
        self.assertEqual(set(t.new),set(commerce.ALLOWED)-{'ers','turbo'})
        for o in offers:
            self.assertIn(o['component'],t.new)
            self.assertEqual(o['days'],2)
            self.assertTrue(50<=o['condition']<=75)
            self.assertTrue(30<=o['attrs']['confiabilidade']<=45)
            self.assertEqual(o['price'],round(commerce.price(t,o['component'],o['maker'])*(.60+.01*(o['condition']-50))))

    def test_reputation(self):
        for v in commerce.ratings.values():
            self.assertEqual(sorted(v),[20,35,50,65,80])
        for i in (0,1):
            commerce.sales['B',i]=10
            commerce.quality['B',i]=10*i
        commerce.close()
        self.assertEqual([end-r for _,_,_,r,_,end in commerce.history],[-5,5]+[0]*13)

    def test_resale_floor(self):
        u=NS(c='freios',hp=60,low=40)
        v=commerce.resale(self.t,u)
        u.hp=90
        self.assertEqual(v,commerce.resale(self.t,u))
        u.hp=10
        self.assertLess(commerce.resale(self.t,u),v)

if __name__=='__main__':
    unittest.main(verbosity=2)
