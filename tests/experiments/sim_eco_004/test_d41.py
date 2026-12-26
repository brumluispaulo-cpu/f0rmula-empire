import unittest
from types import SimpleNamespace as NS
from unittest.mock import patch
import model as m
from simulate import Team, Market
from engineering import service
from race import DAYS, event, manifest
import prevention as pv


class Contract(unittest.TestCase):
    def setUp(self):
        self.s = dict(
            prizes=[99, 10, 20, 30],
            last_place=5,
            slots=[0, 2],
            gp=0,
            seat=1,
            used=False,
            hours=4,
            missing=["freios"],
            available=set(),
            funds=20,
            prices={"freios": 10},
        )

    def test_history(self):
        self.assertEqual(m.absence_value(self.s, 1), 22)
        self.s["prizes"] = []
        self.assertEqual(m.absence_value(self.s, 1), 7)

    def test_price(self):
        self.assertEqual(m.emergency_purchase(self.s, "Q"), ("freios", 20))
        self.assertIsNone(m.emergency_purchase(dict(self.s, seat=0), "GP"))
        for k, v in [
            ("used", True),
            ("hours", 3),
            ("available", {"freios"}),
            ("funds", 19),
        ]:
            self.assertIsNone(m.emergency_purchase(dict(self.s, **{k: v}), "TL2"))
        self.assertIsNone(m.emergency_purchase(self.s, "TL1"))

    def test_banned(self):
        self.s["missing"] = ["motor", "cambio", "ers"]
        self.assertIsNone(m.emergency_purchase(self.s, "GP"))

    def test_deadline(self):
        u = NS(hp=20, rate=0.02, c="freios")
        car = NS(units={u.c: u}, orders={})
        s = dict(cars=[car, car], days=[10, 20, 30], km_gp=500, duration={}, stock=[u])
        self.assertEqual(m.wear_forecast(s, u, 1), 10)
        self.assertEqual(m.wear_forecast(s, u, 3), 0)
        self.assertFalse(m.prevention_orders(s, 12))
        self.assertEqual(m.prevention_orders(s, 13), [(1, u.c, 7)])


class Weekend(unittest.TestCase):
    def setUp(self):
        t = self.t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        t.plan(0)
        service(t, 0, DAYS[0])
        for car in t.cars:
            car.install(DAYS[0])
        t.reserve = 10**14
        t.cars[0].units["freios"].hp = 0.01

    def test_express(self):
        self.t.factory = [
            DAYS[0]
        ] * 5  # D53: com capacidade livre o freio inicial é fabricável.
        t = self.t
        pv.prepare(t, 0, DAYS, DAYS[0] - 4)
        self.assertEqual(
            t.actions[0][3:6],
            ["expresso", 4, pv.normal(t, "freios") + m.express_order("B", 1, 1)],
        )
        self.assertEqual(manifest(t, 1)[0].ready, DAYS[0])

    def test_due(self):
        t = self.t
        t.due = [dict(valor=t.cash)]
        pv.prepare(t, 0, DAYS, DAYS[0] - 7)
        self.assertEqual(t.actions[0][-1], "recursos")
        self.assertFalse(t.spares)

    def test_prevent(self):
        t = self.t
        with patch.object(m, "failure_hazard", return_value=0):
            event([t], 0, 1, "normal", DAYS[0], DAYS[1])
        self.assertTrue(t.cars[0].started)
        self.assertEqual(t.cars[0].saved, "prevencao")
        self.assertFalse(t.emergency_used)

    def test_shared(self):
        t = self.t
        pv.prepare(t, 0, DAYS, DAYS[0] - 2)
        t.cargo = []
        before = t.cash
        for i, car in enumerate(t.cars):
            car.units["freios"].hp = 0
            pv.rescue(t, car, "Q", i, DAYS[0])
        self.assertEqual(t.cars[0].units["freios"].hp, 100)
        self.assertEqual(t.cars[1].units["freios"].hp, 0)
        self.assertEqual(before - t.cash, 2 * pv.normal(t, "freios"))
