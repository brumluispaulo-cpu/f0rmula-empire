import unittest
from copy import deepcopy
from unittest.mock import patch
import model as m
from engineering import service
from race import event, DAYS, swap, manifest
from simulate import Team, Market


class D40(unittest.TestCase):
    def setUp(self):
        t = self.t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        t.plan(0)
        service(t, 0, DAYS[0])
        for car in t.cars:
            car.install(DAYS[0])
            car.swaps = []
        t.cargo = []

    def test_stock(self):
        t = self.t
        car = t.cars[0]
        for c in ("chassi", "motor"):
            spare = deepcopy(car.units[c])
            spare.hp = 42
            t.spares.append(spare)
            car.units[c].hp = 0
        t.cash = 0
        t.reserve = 10**12
        self.assertFalse(swap(t, car, "Q"))
        self.assertTrue(swap(t, car, "TL1"))
        self.assertEqual([s[2] for s in car.swaps], ["motor", "chassi"])
        self.assertEqual(car.units["motor"].hp, 42)
        self.assertEqual(t.cash, 0)
        self.assertFalse(t.spares)

    def test_priority(self):
        t = self.t
        for c in ("motor", "chassi", "freios"):
            t.spares.append(deepcopy(t.cars[0].units[c]))
        t.cars[1].units["freios"].hp = 2
        self.assertEqual([u.c for u in manifest(t, 2)], ["freios", "chassi"])

    def test_unique(self):
        t = self.t
        u = deepcopy(t.cars[0].units["motor"])
        t.spares.append(u)
        t.cargo.append(u)
        for car in t.cars:
            car.units["motor"].broken = True
        self.assertTrue(swap(t, t.cars[0], "GP"))
        self.assertFalse(swap(t, t.cars[1], "GP"))
        self.assertFalse(t.spares)

    def test_recover(self):
        t = self.t
        car = t.cars[0]
        t.spares.append(deepcopy(car.units["motor"]))
        car.units["motor"].hp = 0.01
        with patch.object(m, "failure_hazard", return_value=0):
            event([t], 0, 1, "normal", DAYS[0], DAYS[1])
        self.assertTrue(car.started)
        self.assertEqual(car.swaps[0][:3], ("TL2", "transportada", "motor"))
        self.assertFalse(t.spares)
