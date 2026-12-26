from collections import Counter
from types import SimpleNamespace as O
import unittest
import prioridade as h, industria30 as rev, materiais30 as mat, engineering as e, model, industrial, metrics
from simulate import Team,Market
from pathlib import Path
from tempfile import TemporaryDirectory
class Priority(unittest.TestCase):
    def setUp(self):
        rev.rules=rev.Rules(**dict.fromkeys(rev.Rules.__annotations__,True))
        self.t=O(year=1,c='B',i=0,jobs={},first_start={},last_block={},cost=lambda x:x,
                 available=lambda:1e8,optional=lambda x:True)
        self.choices=[(1,'assoalho',[]),(900,'motor',[])]
    def tearDown(self):
        rev.rules=rev.Rules()
        mat.owners.clear()
    def test_floor_first(self):
        for rank in range(2,8):
            self.assertEqual(h.choose(self.t,self.choices,{'assoalho':1,'motor':rank},1,1e8,0)[0],'assoalho')
    def test_levels(self):
        def rate(v=True,source='',risk=False,r=60,d=60,p=80):
            return h.priority(v,source,risk,dict(confiabilidade=r,durabilidade=d),(50,50),p)
        self.assertEqual([rate(False),rate(source='adaptado'),rate(risk=True),rate(r=30),rate(d=30),rate(),rate(p=100)],list(range(1,8)))
    def test_block(self):
        for cause in ('orcamento','teto','reserva'):
            self.t.available=lambda:0 if cause=='teto' else 1e9
            self.t.optional=lambda x:cause!='reserva'
            self.assertIsNone(h.choose(self.t,[(1,'assoalho',[]),(5,'radiador',[])],{'assoalho':1,'radiador':4},1,50000 if cause=='orcamento' else 1e8,0))
            self.assertEqual(self.t.last_block['assoalho'],cause)
    def test_protect(self):
        self.assertIsNone(h.choose(self.t,[(1,'radiador',[])],{'assoalho':1,'radiador':4},1,100000,0))
    def test_stock(self):
        c=O(units={},orders={})
        self.t.cars=[c,O(units={},orders={'motor':1})]
        self.t.versions={'motor':1,'assoalho':None}
        self.t.spares=self.t.pending=[]
        self.assertEqual(h.unmet(self.t),Counter(motor=1,assoalho=2))
        self.assertEqual(h.optional_queue(Counter(motor=2),Counter(motor=1),True,['assoalho','motor']),['motor','assoalho','assoalho'])
        self.assertEqual(h.optional_queue(Counter(motor=2),Counter(motor=2),False,['motor']),[])
    def test_parallel(self):
        industrial.config('EXP-AB')
        with TemporaryDirectory() as path:
            metrics.start(Path(path))
            try:
                for cat in 'BSG':
                    t=Team(530001,0,0,cat,0,5,12)
                    t.market_arm='C3'
                    Market(t.seed,[t])
                    t.begin(1)
                    t.plan(0)
                    t.cap=t.cash=10**13
                    t.budget=list(t.budget)
                    t.budget[0]=10**12
                    t.reserve=0
                    e.develop(t,0)
                    self.assertEqual(set(t.versions),t.evaluated)
                    self.assertGreaterEqual(len(set(e.DATA[k][0] for k in t.jobs)),2)
                    self.assertEqual(len(t.versions),13 if cat=='B' else 15)
                    mat.owners.clear()
            finally:metrics.finish()
    def test_utilidade_zero(self):
        from unittest.mock import patch
        for ex in ['d54','d10','nenhuma']:
            t=O(audit=Counter())
            u=O(hp=100,d={'confiabilidade':0,'durabilidade':20},flags={'excecao':ex})
            with patch.object(metrics,'sample'):
                if ex=='nenhuma':
                    with self.assertRaises(AssertionError):metrics.acquire(t,u,'fabrica',123,3)
                else:
                    metrics.acquire(t,u,'fabrica',123,3)
                    self.assertEqual(t.audit['custo_utilidade_zero_'+ex],123)
                    self.assertNotIn('efetivo_fabrica',t.audit)
                    self.assertEqual(u.price,123)
