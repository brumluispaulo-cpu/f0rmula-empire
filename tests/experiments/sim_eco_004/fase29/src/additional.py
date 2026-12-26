"""Cobertura adicional dos casos que podem não ocorrer em uma semente."""
from check21 import *
import sourcing,planning
from race import DAYS
from unittest.mock import patch

class Additional(unittest.TestCase):
    def test_material_surplus_and_no_cap_refund(self):
        t=fixture()
        t.materials=180
        stock=t.materials
        t.cash=10**15
        cap=t.spent
        self.assertGreater(c.material_surplus(t,0),2)
        goal=t.cash+t.cost(10500)+1
        sold=c.recovery_sales(t,0,goal)
        self.assertEqual((len(sold),t.materials,t.spent),(2,stock-2,cap))
        self.assertEqual(sum(sold),2*t.cost(10500))
        self.assertGreaterEqual(t.cash,goal)
        t.materials=1
        self.assertEqual(c.material_surplus(t,0),0)

    def test_study_consumes_used_without_project(self):
        t=fixture()
        t.market_arm="C3"
        sourcing.month(t,0)
        offer=t.offers[0]
        u=sourcing.take(t,offer,2,0)
        t.spares.append(u)
        before=deepcopy(t.versions)
        old=deepcopy(t.knowledge)
        c.study(t,u,2)
        self.assertEqual(t.versions,before)
        self.assertEqual(old,t.knowledge)
        c.daily(t,30,0)
        self.assertNotEqual(old,t.knowledge)
        self.assertEqual(t.versions,before)
        self.assertNotIn(u.identity,t.live)
        c.account(t)

    def test_storage(self):
        t=fixture()
        u=spare(t)
        u.hp=0
        t.materials=sourcing.capacity(t)-1
        self.assertEqual(sourcing.occupied(t),sourcing.capacity(t))
        self.assertTrue(c.make_room(t,1))
        self.assertEqual(t.audit['vendidas_sucata'],1)
        self.assertEqual(t.audit['liberar_vaga'],1)
        c.account(t)

    def test_last_six_no_strategic_orders(self):
        t=fixture()
        t.year=5
        t.cash=10**15
        t.materials=50
        t.cap=10**15
        t.reserve=0
        with patch.object(c,'projected',return_value=c.Counter()) as projection, patch.object(sourcing,'choose') as choose:
            planning.plan(t,DAYS[17],True,4,c.Counter())
            projection.assert_called_once_with(t,6)
            choose.assert_not_called()
        with patch.object(sourcing,'choose',return_value=None) as choose:
            planning.plan(t,DAYS[16],True,4,c.Counter())
            self.assertGreater(choose.call_count,0)

if __name__=="__main__":
    m.ARM='F123'
    with TemporaryDirectory() as d:
        metrics.start(Path(d))
        result=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(Additional))
        metrics.finish()
        if not result.wasSuccessful(): raise SystemExit(1)
