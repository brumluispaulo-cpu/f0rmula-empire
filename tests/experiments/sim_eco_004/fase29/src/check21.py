"""Testes T1–T11, executados da raiz do experimento."""
from run29 import metrics,model as m
import commerce as c
from simulate import cost, Team, Market
from engineering import DATA, Unit
from pathlib import Path
from tempfile import TemporaryDirectory
import numpy as np
import pickle
import unittest
from copy import deepcopy

def fixture():
    t=Team(530001,0,0,"B",0,5,12)
    t.market_arm="C3"
    Market(t.seed,[t])
    t.begin(1)
    t.plan(0)
    t.variant="V2"
    return t

def spare(t):
    u=t.cars[0].units.pop("motor")
    t.spares.append(u)
    return u

class Commercial(unittest.TestCase):
    def test_01_conservation(self):
        t=fixture()
        u=spare(t)
        c.account(t)
        before=t.cash,t.spent,t.materials,len(t.live)
        value=c.sell(t,u,0)
        c.account(t)
        self.assertEqual(before,(t.cash-value,t.spent,t.materials,len(t.live)+1))
        with self.assertRaises(AssertionError): c.sell(t,u,0)
        t.spares.append(u)
        with self.assertRaises(AssertionError): c.account(t)

    def test_02_bounds(self):
        rows=[]
        for year in range(1,101):
            self.assertLess(cost(10500,year),cost(15000,year))
            for i,cat in enumerate("BSG"):
                for part,data in DATA.items():
                    if not i and part in ("ers","turbo"): continue
                    fab=data[2]*1000*(1,3,8)[i]
                    mat=15000*(data[5]+i*(2 if part in ("chassi","motor") else 1))
                    f=cost(fab+mat,year)
                    self.assertEqual(c.reference(cat,part,year),f)
                    new=cost(1.5*fab+mat,year)
                    maximum=c.sale_value(f,100)
                    self.assertEqual(maximum,round(f*3/5))
                    self.assertLess(maximum,f)
                    self.assertLess(maximum,new)
                    self.assertEqual(c.sale_value(f,75),round(f*19/40))
                    if part not in m.EXCLUDED:
                        buy=m.used_price(new,50)+m.used_freight(year)
                        self.assertGreater(buy,maximum)
                    rows.append(f-maximum)
        print("T2",len(rows),"combinações, menor perda fabricar/vender em centavos",min(rows))
        self.assertEqual(len(rows),4300)

    def test_03_repair(self):
        t=fixture()
        u=spare(t)
        for hp,expected in [(100,100),(50,50),(60,50),(55,50),(49,49),(0,0)]:
            u.hp=hp
            self.assertEqual(u.commercial,expected)
        vals=[c.sale_value(10**7,k/10) for k in range(1001)]
        self.assertEqual(vals,sorted(vals))

    def test_04_permissions(self):
        for s in 'novo usado danificado zero obsoleto retornado retirado'.split():
            self.assertTrue(c.sale_allowed(s))
        for s in 'fabricacao entrega reparo estudo'.split():
            self.assertFalse(c.sale_allowed(s))
        t=fixture()
        u=spare(t)
        t.cargo=[u]
        with self.assertRaises(AssertionError): c.sell(t,u,0)
        t.cargo=[]
        u.ready=1
        with self.assertRaises(AssertionError): c.sell(t,u,0)

    def test_05_destinations(self):
        for compatible in (True,False):
            for part in m.EXCLUDED|{'freios'}:
                self.assertEqual(c.sale_destination(0,compatible,part),'sucata')
        for hp in (1,49,50,75,76,100):
            self.assertEqual(c.sale_destination(hp,False),'reciclagem')
            self.assertEqual(c.sale_destination(hp,True),'terceiros' if hp>=50 else 'reciclagem')
            self.assertEqual(c.sale_destination(hp,True,'ers'),'terceiros' if hp>=50 else 'reciclagem')
        for part in m.EXCLUDED:
            for kind in ('normal','expresso','usada','emergencia'):
                opt=dict(component=part,kind=kind,days=0,price=1,condition=100,reliability=50)
                self.assertIsNone(m.sourcing_choice(dict(options=[opt]),dict(component=part,deadline=8),0))

    def test_06_same_rules(self):
        t=fixture()
        u=spare(t)
        b=deepcopy(t)
        b.id=12
        self.assertEqual(c.sell(t,u,0),c.sell(b,b.spares[0],0))

    def test_07_determinism(self):
        self.assertEqual(sum(c.sale_value(15,10) for _ in range(3)),6)
        self.assertEqual(c.sale_value(25,0),2)
        def offers():
            return c.used_market_offer(dict(category="B",prices=dict(motor=100,cambio=100,radiador=100),year=1),1,np.random.default_rng(31))
        self.assertEqual(offers(),offers())
        self.assertEqual([o["component"] for o in offers()],["radiador"]*8)

    def test_08_inflation(self):
        t=fixture()
        u=spare(t)
        initial=c.price(t,u)
        t.year=2
        self.assertEqual(c.price(t,u),round(initial*1.03))

    def test_09_category(self):
        t=fixture()
        u=spare(t)
        initial=c.price(t,u)
        for cat in "SGB":
            t.c=cat
            self.assertEqual(c.price(t,u),initial)
        self.assertLess(initial,c.reference("B","motor",1))

    def test_10_save(self):
        u=spare(fixture())
        u.hp=27
        u.hp=48
        v=pickle.loads(pickle.dumps(u))
        self.assertEqual((v.identity,v.hp,v.commercial,v.created,v.category,v.transfers),(u.identity,48,27,1,"B",0))
        self.assertEqual([c.study_xp(i) for i in range(5)],[8,5.6,4.8,4,4])

    def test_11_firewall(self):
        t=fixture()
        u=spare(t)
        u.hp=0
        old=c.sell_candidates(t,1)
        t.ai=None
        t.engine=None
        t.offer_rng=None
        t.jobs={'motor':object()}
        self.assertEqual(old,c.sell_candidates(t,1))
        self.assertEqual(c.recovery_sales(t,1,t.cash+1),[c.price(t,u)])

if __name__=='__main__':
    m.ARM="F123"
    with TemporaryDirectory() as d:
        metrics.start(Path(d))
        result=unittest.main(verbosity=2,exit=False)
        metrics.finish()
        if not result.result.wasSuccessful(): raise SystemExit(1)
