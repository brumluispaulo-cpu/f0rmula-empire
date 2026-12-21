import sys
import tempfile
import unittest
from collections import Counter
from pathlib import Path
from types import SimpleNamespace as Obj
from unittest.mock import patch

import experiment
import correction

class TestIsolation(unittest.TestCase):
    def test_arms(self):
        race=Obj(DAYS=[10,100])
        # Um GP no horizonte, duas vagas no próximo e uma no seguinte.
        policy=Obj(curve=lambda *a:({10:{'salario':80,'pneus':999}},999),
                   risk=lambda n,f:(n-100,sum(sum(d.values()) for d in f.values()),3),
                   params=lambda t:(1.13,))
        for mechanism in ('A2','A3','A4'):
            class Team:
                def forecast(self,day,month,lower=False): return 500
                def optional(self,p): return True
                def decide(self,noise): return [100]
            streams=[]
            with patch.dict(sys.modules,race=race,policy=policy), tempfile.TemporaryDirectory() as tmp:
                with patch.object(experiment,'arm',mechanism,create=True):
                    experiment.setup_c(Team,Path(tmp),streams)
                    t=Team()
                    t.year,t.id=1,0
                    t.negative=t.fees=t.cash=0
                    t.tyre_price=10
                    t.logistics=100
                    t.audit=Counter()
                    self.assertEqual(t.forecast(0,0),110 if mechanism=='A2' else 500)
                    self.assertEqual(t.forecast(0,0,True),500)
                    self.assertEqual(t.decide(0),[0] if mechanism=='A3' else [100])
                    if mechanism=='A4':
                        t.negative=250
                        self.assertEqual(t.forecast(0,0),500)
                        self.assertFalse(t.optional(10))
                        self.assertEqual(t.audit['credito009'],0)
                for f in streams: f.close()

    def test_short_liquidity_is_not_added_to_annual(self):
        class Team:
            def forecast(self,day,month,lower=False): return 500
        def install(work,streams):
            Team.forecast=lambda t,day,month: t.short
        policy=Obj(financial=install,protection=lambda t,n:n*20)
        with patch.dict(sys.modules,policy=policy,race=Obj(DAYS=[-1]*22+[10,100]),planning=Obj(plan=None)):
            correction.configure(Team,None,[])
            t=Team()
            t.wear009c=50
            t.tyre_price=10
            t.audit=Counter()
            for t.short in (0,200,5000):
                self.assertEqual(t.forecast(0,0),510)
                self.assertEqual(t.forecast(101,0),500)
                self.assertEqual(t.forecast(0,0,True),500)

    def test_one_spare_two_cars_and_cutoff(self):
        def car(): return Obj(units={'motor':Obj(hp=4,rate=.01)},orders={})
        spare=Obj(c='motor',hp=100,rate=.01,ready=9.5)
        t=Obj(cars=[car(),car()],spares=[spare],pending=[])
        self.assertEqual(list(correction.priority(t,[10,20],{'motor'})),[(9.5,'motor',1)])
        spare.ready=9.501
        self.assertEqual(len(list(correction.priority(t,[10,20],{'motor'}))),2)

    def test_wear_budget_limits_priority_even_when_frozen(self):
        class Team:
            def spend(self,price,item):
                self.cash-=price
                return True
        t=Team()
        t.cars=[Obj(units={'motor':Obj(hp=4,rate=.01)},orders={})]
        t.spares,t.pending,t.factory=[],[],[]
        t.minimum=lambda *a: 100
        t.available=lambda: t.cash
        t.cost=int
        t.audit=Counter()
        t.freeze009=True
        t.versions={'motor':{'durabilidade':50}}
        t.materials=t.i=t.built=0
        t.skill={2:{'velocidade':50}}
        t.year,t.id,t.c=1,1,'B'
        t.observer=Obj(emit=lambda *a:None)
        t.cash,t.reserve,t.commitment=201,200,200
        with patch.dict(sys.modules,model=Obj(EXCLUDED={'motor'}),race=Obj(DAYS=[10]*24),
                        engineering=Obj(Unit=lambda *a:Obj(adapted=False),DATA={'motor':[0]*8}),
                        prevention=Obj(costs=lambda *a:(100,0,1)),
                        sourcing=Obj(occupied=lambda t:0,capacity=lambda t:1,record=lambda *a:None)):
            t.wear009c=99
            self.assertEqual(correction.essential(t,0,1,{}),1)
            t.wear009c=100
            self.assertEqual(correction.essential(t,0,1,{}),0)
            self.assertEqual((t.cash,t.reserve,t.wear009c),(101,100,0))
            self.assertEqual(t.audit['protegidas009c'],1)

if __name__=='__main__': unittest.main()
