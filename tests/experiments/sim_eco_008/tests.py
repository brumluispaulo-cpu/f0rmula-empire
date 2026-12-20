import unittest, tempfile, sys
from types import SimpleNamespace as Obj
from collections import Counter,deque
from world import derive, instrument, root, old, Path
tmp=tempfile.TemporaryDirectory()
work=Path(tmp.name)
derive(work,25)
sys.path[:0]=[str(work),str(old),str(old.parent/'sim_eco_006')]
import pair,finance,model,race,simulate
finance.install()
streams=instrument(pair,finance,work)
class Tests(unittest.TestCase):
    def test_corte(self):
        u=Obj(c='chassi',hp=1,rate=.01)
        stock=Obj(c='chassi',hp=100,rate=.01,ready=178.5)
        state=dict(stock=[stock],cars=[Obj(units={'chassi':u},orders={})],days=[179],km_gp=495,duration={'chassi':6.772})
        self.assertFalse(model.prevention_orders(state,172))
        stock.ready=178.501
        self.assertEqual(model.prevention_orders(state,172),[(0,'chassi',6.5)])
    def team(self):
        t=simulate.Team.__new__(simulate.Team)
        t.year=1
        t.id=t.i=t.spent=t.outflow=t.inflow=t.fees=t.protected=t.borrowed=t.cash=0
        t.tyre_price=50
        t.last88=70
        t.negative=10000
        t.since=60
        t.bills=[(72,300),(73,400)]
        t.origins=deque([[60,1,1,10000]])
        t.audit=Counter()
        t.due=[]
        t.loans=[]
        t.fines=[]
        t.paid_month=11
        t.locks=lambda *args:dict(days=race.DAYS,variant='V2',tyre_price=50,delay=10,level=0,marketing=[0],fuel=0,e1=0)
        return t
    def test_vencimento(self):
        t=self.team()
        self.assertEqual(t.minimum(70,0),24*50+50+10000+20+300)
        self.assertEqual(t.minimum(70,0,True),23*50+50+10000+180+700)
    def test_baixa(self):
        t=self.team()
        t.fees=20
        t.receive(5020)
        self.assertEqual((t.fees,t.negative,t.origins[0][3]),(0,5000,5000))
    def test_receitas(self):
        for i,cat in enumerate('BSG'):
            t=self.team()
            t.c=cat
            t.i=i
            t.negative=0
            t.term=1
            t.investor=100
            t.target=1
            t.normal=t.gp_cost=t.wage=t.capital=0
            t.rep=10
            t.first=False
            t.seed=530001
            t.skill=[{}]*4+[dict(negociacao=50)]
            t.grid=16-2*i
            t.rank=2
            t.sponsors=[None]*7
            t.contracts()
            self.assertEqual(t.audit['R_tv'],[437500000,810000000,1600000000][i])
            self.assertEqual(t.sponsors[0][1],[300000000,720000000,2000000000][i])
            self.assertEqual(t.audit['R_investidor'],100)
if __name__=='__main__':
    try:unittest.main(verbosity=2)
    finally:
        for f in streams:f.close()
        tmp.cleanup()
