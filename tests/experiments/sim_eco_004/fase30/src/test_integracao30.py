import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
import weekly,model,industrial,industria30 as i,metrics,engineering
from simulate import Team,Market
from unittest.mock import patch
class Integration(unittest.TestCase):
    def setUp(self):
        self.tmp=TemporaryDirectory()
        metrics.start(Path(self.tmp.name))
        industrial.config('EXP-AB')
        i.rules=i.Rules(d113=True,d114=True,d115=True,d116=True,d117=True,d118=True)
    def tearDown(self):
        metrics.finish()
        self.tmp.cleanup()
        i.rules=i.Rules()
    def test_levels_and_cash(self):
        for cat in 'BSG':
            on=i.rules
            for age in (0,5):
                i.rules=i.Rules()
                t=Team(530001,0,0,cat,age,5,12)
                i.rules=on
                u=Team(530001,0,0,cat,age,5,12)
                self.assertEqual((u.cash,u.balance['day1_payment']),(t.cash,t.balance['day1_payment']))
                self.assertEqual(u.f,i.centers(t.f,cat,model.FAC[7:]))
                self.assertLessEqual(model.initial_staff_counts(cat,u.f)['engenheiro_projeto'],i.hiring_limit(u.f,model.FAC[7:]))
    def test_cost(self):
        for cat in range(3):
            for mod in range(3):
                self.assertEqual(i.cost_development(120,cat,mod,i.rules)*2,i.cost_development(120,cat,mod,i.Rules()))
    def test_assignment(self):
        t=Team(530001,0,0,'B',0,5,12)
        t.market_arm='C3'
        Market(t.seed,[t])
        t.begin(1)
        t.plan(0)
        t.materials=0
        t.cap=t.cash=10**13
        t.budget=list(t.budget)
        t.budget[0]=10**12
        t.reserve=0
        before=t.audit['D_materiais']
        with patch.object(engineering,'material',side_effect=AssertionError):
            engineering.develop(t,0)
        self.assertTrue(t.jobs)
        self.assertEqual((before,0),(t.audit['D_materiais'],t.materials))
        ids=[]
        for kind,job in t.jobs.items():
            area=engineering.DATA[kind][0]
            staff={p.uid:p for p in t.staff[0]}
            skills=[i.competence(staff[uid],engineering.ATTR[0][area]) for uid in job[-1]]
            self.assertEqual(max(skills),job[6])
            self.assertEqual(job[2],i.contributions(skills,0)[0])
            ids.extend(job[-1])
        self.assertEqual(len(ids),len(set(ids)))
if __name__=='__main__':unittest.main()
