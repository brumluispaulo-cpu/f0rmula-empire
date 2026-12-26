import unittest
from types import SimpleNamespace as Obj
import pickle
from policy import coverage,lineup,travel,risk,protection

class Rules(unittest.TestCase):
    def test_cut(self):
        seats={0:(3,4,0),1:(3,5,-1)}
        def check(debt=30,locked=False,margin=30,cash=20,v=seats):
            return travel(debt,locked,10,margin,cash,10,v)
        self.assertEqual(check(),([1,0],''))
        self.assertEqual(check(29,True),check())
        self.assertEqual(check(30,True),([], 'limite'))
        self.assertEqual(check(31),([], 'limite'))
        self.assertEqual(check(v={}),([], 'sem_vaga'))
        self.assertEqual(check(margin=9),([], 'teto_frete'))
        self.assertEqual(check(margin=19),([], 'teto_pneus'))
        self.assertEqual(check(margin=20),([1], 'teto_pneus'))
        self.assertEqual(check(cash=10),([1], 'caixa'))
        self.assertEqual(check(cash=9),([], 'caixa'))

    def test_team(self):
        t=Obj(staff={7:[]},school=[])
        def driver(i,age=18):
            return Obj(age=age,uid=i,reserve=i>1,points=0,school=t)
        t.staff[7]=[driver(i) for i in range(4)]
        t.school=[driver(4,17),driver(5),driver(6)]
        t.school[-1].school=None
        for p in t.staff[7]: p.unavailable=True
        self.assertEqual([p.uid for p in lineup(t)],[5])
        t.staff[7][3].unavailable=False
        self.assertEqual([p.uid for p in lineup(t)],[3])
        t.staff[7][1].unavailable=False
        self.assertEqual([p.uid for p in lineup(pickle.loads(pickle.dumps(t)))],[1,3])

    def test_stock(self):
        installed=[(0,3,0,i) for i in range(2)]
        for n in range(3):
            self.assertEqual(coverage([1,2],installed[:n],True,2)[0],3-n)
        example=installed[:1]+[(0,3,2,2),(1,3,1,3)]
        for units in (example,example[::-1]):
            self.assertEqual(coverage([1,2],units,True,2),(0,None,True))
        self.assertEqual(coverage([1,2],[(2,3,1,1)],False,0)[1],1)

    def test_cash(self):
        self.assertEqual(risk(100,{1:{'pneus':20}}),(80,20,0))
        self.assertEqual(risk(-10,{}),(-10,0,3))
        self.assertEqual(risk(110,{1:{'a':100}})[2],1)
        self.assertEqual(risk(120,{1:{'a':100}})[2],0)
        t=Obj(cars=[Obj(tyres=[1,0,0,0,0]),Obj(tyres=[0]*5)],cost=int,mult=1)
        self.assertEqual(protection(t,1),2*(5900+5600+7155+11200+11800)-2950)
        self.assertEqual(protection(t,0),0)

if __name__=='__main__': unittest.main()
