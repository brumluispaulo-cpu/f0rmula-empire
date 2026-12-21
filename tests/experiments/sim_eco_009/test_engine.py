"""Casos de fronteira no código derivado usado na matriz."""
import os
import sys
import tempfile
import unittest
from collections import Counter, deque
from pathlib import Path
from types import SimpleNamespace as Obj

import policy

base=Path(os.environ['ENGINE']).resolve()/'tests/experiments'
sys.path.insert(0,str(base/'sim_eco_008'))
import world

tmp=tempfile.TemporaryDirectory()
work=Path(tmp.name)
world.derive(work,50)
path=work/'model.py'
path.write_text(path.read_text().replace('50, 60, 65)[min(8, d)','50)[min(6, d)'))
sys.path[:0]=[str(work),str(world.old),str(base/'sim_eco_006')]
import pair,finance,model,race,simulate
finance.install()
streams=world.instrument(pair,finance,work)

class Engine(unittest.TestCase):
    def test_cents(self):
        for annual in (1,317,123456789):
            for gap in range(-8,10):
                rate=min(25,-5*gap) if gap<0 else -[0,5,10,20,30,40,50][min(gap,6)]
                self.assertEqual(model.investor_settlement(annual,9,9+gap),model.pct(annual,rate))

    def test_opening(self):
        for cat,sign in zip('BSG',(45,35,25)):
            first,slots,end=model.sponsor_schedule(cat,10000)
            self.assertEqual((first,sum(slots),end,len(slots)),(sign*100,8500-sign*100,1500,48))
        self.assertEqual(model.first_year_cap('B',0,1),2700000000)
        self.assertEqual(model.first_year_cap('B',1,1),2500000000)
        self.assertEqual(model.opening_cash('B',0,1)-model.opening_cash('B',1,1),500000000)

    def test_salary_interest_principal(self):
        t=simulate.Team.__new__(simulate.Team)
        t.id=t.spent=t.outflow=t.inflow=t.protected=t.borrowed=t.cash=0
        t.year=2
        t.last88=365
        t.negative=10000
        t.fees=20
        t.since=350
        t.origins=deque([[350,1,23,10000]])
        t.audit=Counter()
        t.loans=[]
        t.due=[dict(tipo='parcela',valor=400,vencimento=365),dict(tipo='salario',valor=500,vencimento=365)]
        t.borrow(510,24)
        self.assertEqual((t.cash,t.fees,t.negative),(500,10,10000))
        t.receive(5010,'R_tv')
        self.assertEqual((t.cash,t.fees,t.negative),(500,0,5000))
        self.assertEqual(model.payment_order(t.due)[0]['tipo'],'salario')

    def test_conditionals_and_rollover(self):
        t=Obj(year=1,bills=[],negative=0,loans=[],fines=[],due=[],wage=200,maintenance=100,
              fuel=20,marketing_paid_until=365,school=[],mult=1,cost=int,
              cars=[Obj(tyres=[0]*5) for _ in range(2)],locks=lambda:dict(e1=40,marketing=[0]))
        flows,reserve=policy.curve(t,0,0)
        t.prizes=[10**10]
        t.slots=[10**9]*48
        t.hidden_strategy='alterada'
        self.assertEqual(policy.curve(t,0,0),(flows,reserve))
        t.bills=[(375,50)]
        self.assertNotIn(375,policy.curve(t,355,12)[0])
        t.year=2
        self.assertEqual(policy.curve(t,0,0)[0][10],{'frete345':50})

if __name__=='__main__':
    try:
        unittest.main()
    finally:
        for f in streams: f.close()
        tmp.cleanup()
