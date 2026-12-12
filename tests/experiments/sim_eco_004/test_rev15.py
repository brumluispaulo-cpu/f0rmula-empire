import unittest
from copy import deepcopy
import model as m
from engineering import material, capacity, service, develop
from simulate import recovery_outcome, Team, Market, allocation
from race import DAYS, event


class Rev15(unittest.TestCase):
    def setUp(self):
        t = self.t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        t.plan(0)

    def test_D34(self):
        t = self.t
        t.cash = t.guarantee = 0
        t.fines = m.fine_schedule(605)
        for day in range(6):
            t.pay_fine(day)
        self.assertEqual([x["valor"] for x in t.due], [100] * 5 + [105])

    def test_D35(self):
        self.assertEqual(
            [
                m.conservative_exit("comercial", n, u)
                for n, u in [(1, 0), (2, 0.3), (2, 0.299)]
            ],
            ["conservadora", "conservadora", "comercial"],
        )

    def test_D36(self):
        t = self.t
        self.assertEqual([capacity(n) for n in (0, 1, 4, 7, 10)], [0, 1, 3, 4, 5])
        t.materials = 1
        self.assertEqual(material(t, 2, t.cost(40000)), (t.cost(40000), 0.65, 1))
        t.cash = 0
        t.prevent()
        self.assertTrue(0 < t.borrowed <= m.pct(t.guarantee, 30))
        t.prevent()
        self.assertLessEqual(t.borrowed, m.pct(t.guarantee, 30))

    def test_parallel(self):
        t = self.t
        t.f["centro_aero"] = 4
        t.staff[0] = [deepcopy(t.staff[0][0]) for _ in range(15)]
        for i, p in enumerate(t.staff[0]):
            p.uid = i
        t.budget[0] = t.cash = t.cap = 10**11
        develop(t, 0)
        self.assertEqual(len(t.jobs), 3)
        self.assertEqual(len({uid for job in t.jobs.values() for uid in job[-1]}), 15)

    def test_D37(self):
        t = self.t
        self.assertEqual(m.committed_reserve([(1, 2), (2, 4), (365, 7)], 2), 4)
        t.cash = t.reserve + 10
        self.assertFalse(t.optional(10))
        self.assertTrue(t.optional(9))
        self.assertLessEqual(sum(allocation(t.policy, t.cash, t.reserve, 0, 1)), 10)
        t.cash = t.commitment
        self.assertFalse(t.optional(1))
        self.assertGreater(t.audit["proxy_alertas"], 0)
        self.assertTrue(t.spend(1))

    def test_D38(self):
        self.assertEqual(
            [
                recovery_outcome(c, 10, e)
                for c, e in [(9, True), (10, False), (10, True)]
            ],
            ["fim", "recuperacao", "rebaixamento"],
        )

    def test_order(self):
        t = self.t
        other = deepcopy(t)
        other.cars.reverse()
        other.versions = dict(reversed(other.versions.items()))
        for team in (t, other):
            service(team, 0, DAYS[0])
        self.assertEqual(
            {(car.uid, c): u.d for car in t.cars for c, u in car.orders.items()},
            {(car.uid, c): u.d for car in other.cars for c, u in car.orders.items()},
        )

    def test_travel(self):
        t = self.t
        event([t], 0, 1, "normal", DAYS[0], DAYS[1])
        self.assertEqual(t.audit["viagens"], 0)

    def test_delinquent_pilot_only(self):
        from unittest.mock import Mock

        t = self.t
        t.market_rng = Mock()
        t.market_rng.random.return_value = 0
        pilot = t.staff[7][0]
        paid = [p for group in t.staff for p in group if p is not pilot]
        t.cash = t.guarantee = 0
        t.fines = m.fine_schedule(605)
        for day in range(6):
            t.pay_fine(day)
        self.assertEqual([x["valor"] for x in t.due], [100] * 5 + [105])

    def test_D35(self):
        self.assertEqual(
            [
                m.conservative_exit("comercial", n, u)
                for n, u in [(1, 0), (2, 0.3), (2, 0.299)]
            ],
            ["conservadora", "conservadora", "comercial"],
        )

    def test_D36(self):
        t = self.t
        self.assertEqual([capacity(n) for n in (0, 1, 4, 7, 10)], [0, 1, 3, 4, 5])
        t.materials = 1
        self.assertEqual(material(t, 2, t.cost(40000)), (t.cost(40000), 0.65, 1))
        t.cash = 0
        t.prevent()
        self.assertTrue(0 < t.borrowed <= m.pct(t.guarantee, 30))
        t.prevent()
        self.assertLessEqual(t.borrowed, m.pct(t.guarantee, 30))

    def test_parallel(self):
        t = self.t
        t.f["centro_aero"] = 4
        t.staff[0] = [deepcopy(t.staff[0][0]) for _ in range(15)]
        for i, p in enumerate(t.staff[0]):
            p.uid = i
        t.budget[0] = t.cash = t.cap = 10**11
        develop(t, 0)
        self.assertEqual(len(t.jobs), 3)
        self.assertEqual(len({uid for job in t.jobs.values() for uid in job[-1]}), 15)

    def test_D37(self):
        t = self.t
        self.assertEqual(m.committed_reserve([(1, 2), (2, 4), (365, 7)], 2), 4)
        t.cash = t.reserve + 10
        self.assertFalse(t.optional(10))
        self.assertTrue(t.optional(9))
        self.assertLessEqual(sum(allocation(t.policy, t.cash, t.reserve, 0, 1)), 10)
        t.cash = t.commitment
        self.assertFalse(t.optional(1))
        self.assertGreater(t.audit["proxy_alertas"], 0)
        self.assertTrue(t.spend(1))

    def test_D38(self):
        self.assertEqual(
            [
                recovery_outcome(c, 10, e)
                for c, e in [(9, True), (10, False), (10, True)]
            ],
            ["fim", "recuperacao", "rebaixamento"],
        )

    def test_order(self):
        t = self.t
        other = deepcopy(t)
        other.cars.reverse()
        other.versions = dict(reversed(other.versions.items()))
        for team in (t, other):
            service(team, 0, DAYS[0])
        self.assertEqual(
            {(car.uid, c): u.d for car in t.cars for c, u in car.orders.items()},
            {(car.uid, c): u.d for car in other.cars for c, u in car.orders.items()},
        )

    def test_travel(self):
        t = self.t
        event([t], 0, 1, "normal", DAYS[0], DAYS[1])
        self.assertEqual(t.audit["viagens"], 0)

    def test_delinquent_pilot_only(self):
        from unittest.mock import Mock

        t = self.t
        t.market_rng = Mock()
        t.market_rng.random.return_value = 0
        pilot = t.staff[7][0]
        paid = [p for group in t.staff for p in group if p is not pilot]
        t.invoice("salario", 100, 0, creditor=pilot)
        t.cash = t.guarantee = 0
        from types import SimpleNamespace

        market = SimpleNamespace(free=[[] for _ in range(8)])
        # Manutenção antiga ativa Restrição. O último piloto fica a um centavo da quitação.
        t.invoice("manutencao", 1, 0)
        t.staff[7].remove(pilot)
        t.staff[7].append(pilot)
        t.cash = sum(t.pay) - 1
        t.month(1, market)
        self.assertEqual(market.free[7], [pilot])
        self.assertTrue(all(p in t.staff[p.role] for p in paid))

    def test_market_exclusive_and_competing_bids(self):
        teams = [Team(530001, 0, i, "B", 0, 5, 12) for i in range(42)]
        market = Market(530001, teams)
        market.open(teams, 1)
        for t in teams:
            t.begin(1)
            t.plan(0)
            t.month_day = 0
            t.staff[7] = []
        p = market.free[7][0]
        market.free[7] = [p]
        p.school = teams[0]
        for t in teams:
            t.budget[3] = 0
        offers, _ = market.bids(teams, 0)
        self.assertTrue(offers[p])
        self.assertEqual({offer[4] for offer in offers[p]}, {0})
        offers, _ = market.bids(teams, 1)
        self.assertGreater(len(offers[p]), 1)
        winner = max(offers[p])[4]
        market.resolve(teams, 1, {p: offers[p]}, {})
        self.assertEqual([t.id for t in teams if p in t.staff[7]], [winner])

    def test_observation_retained(self):
        from engineering import finish

        t = self.t
        task = (1, ["potencia", "torque"], 0.7, "normal", 0.1, False, 0.65, ())
        copy = deepcopy(t)
        finish(t, "motor", task)
        finish(copy, "motor", task[:4] + (0.2,) + task[5:])
        self.assertEqual(t.versions["motor"], copy.versions["motor"])
        self.assertNotEqual(t.estimates["motor"], copy.estimates["motor"])
