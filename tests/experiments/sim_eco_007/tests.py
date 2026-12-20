"""Testes isolados das fronteiras financeiras da rodada 88."""
import pair,finance
from simulate import Team
from collections import Counter
import unittest

finance.install()
class Terms(unittest.TestCase):
    def setUp(self):
        t=self.t=Team.__new__(Team)
        t.year=1
        t.id=9
        t.audit=Counter()
        t.due=[]
        t.cash=t.spent=t.outflow=t.inflow=t.negative=t.fees=t.protected=t.last88=0
        t.bills=[]
        t.gp_day88=0
        t.cap=1000000
        t.locked88=t.insolvent=t.crisis=False
        t.since=None
        t.f={}
        t.materials=0
        t.rep=10
        t.loans=[]
        t.borrowed=0
        t.i=0
        t.guarantee=0
        self.assertTrue(t.spend(100000,item='logistica'))
    def test_due_and_interest(self):
        t=self.t
        self.assertEqual((t.spent,t.outflow),(100000,0))
        finance.advance(t,29)
        self.assertEqual(t.negative,0)
        finance.advance(t,30)
        self.assertEqual((t.negative,t.fees),(100000,0))
        finance.advance(t,60)
        self.assertEqual(t.fees,3000)
        t.receive(103000)
        self.assertEqual((t.spent,t.cash,t.negative,t.fees,t.since),(100000,0,0,0,None))
    def test_partial(self):
        t=self.t
        finance.advance(t,119)
        t.receive(50000)
        self.assertFalse(t.crisis)
        self.assertEqual(t.since,30)
        finance.advance(t,120)
        self.assertTrue(t.crisis)
        t.receive(100000)
        self.assertIsNone(t.since)
    def test_salary(self):
        t=self.t
        finance.advance(t,30)
        t.invoice('salario',1000,30)
        t.receive(5000)
        self.assertEqual((t.cash,t.negative),(1000,96000))
        t.settle(30)
        self.assertEqual((t.cash,t.due),(0,[]))
    def test_threshold(self):
        t=self.t
        t.negative=300
        self.assertFalse(finance.threshold(t,100))
        self.assertEqual(t.audit['atingiu88'],1)
        t.negative=301
        self.assertTrue(finance.threshold(t,100))
        t.negative=300
        self.assertTrue(finance.threshold(t,100))
        t.negative=299
        self.assertFalse(finance.threshold(t,100))
    def test_loan(self):
        t=self.t
        finance.advance(t,30)
        t.borrow(150000,24)
        self.assertEqual((t.cash,t.negative,t.loans[0][0]),(50000,0,150000))
    def test_insolvency(self):
        t=self.t
        finance.advance(t,149)
        self.assertFalse(t.insolvent)
        finance.advance(t,150)
        self.assertTrue(t.insolvent)
        self.assertEqual(t.negative+t.fees,0)
    def test_rollover(self):
        t=self.t
        t.bills=[(380,100000)]
        finance.advance(t,364)
        t.year=2
        finance.advance(t,15)
        self.assertEqual(t.since,380)

if __name__=='__main__':unittest.main(verbosity=2)
