import unittest
from copy import deepcopy

import numpy as np

import model as m
import sourcing as src
from engineering import service
from race import DAYS
from simulate import Market, Team


class MarketRules(unittest.TestCase):
    def test_capacity(self):
        self.assertEqual(
            [m.warehouse_capacity(k) for k in range(1, 6)], [200, 290, 435, 580, 725]
        )

    def test_values(self):
        self.assertEqual(
            [m.used_price(1000, hp) for hp in [50, 62.5, 75]], [600, 675, 750]
        )
        self.assertEqual([m.used_freight(y) for y in (1, 2)], [500000, 515000])
        self.assertEqual(m.resale_value(1000, 75), 450)

    def test_offers(self):
        state = {
            "category": "G",
            "year": 1,
            "prices": dict.fromkeys(m.CAT["componentes"], 10000000),
        }
        offers = m.used_offer(state, 4, np.random.default_rng(60))
        self.assertEqual(offers, m.used_offer(state, 4, np.random.default_rng(60)))
        self.assertEqual(len(offers), 8)
        for o in offers:
            self.assertNotIn(o["component"], m.EXCLUDED)
            self.assertTrue(50 <= o["condition"] <= 75 and 40 <= o["reliability"] <= 70)
            self.assertEqual((o["days"], o["freight"], o["month"]), (2, 500000, 4))

    def choice(self, days, **changes):
        new = {
            "component": "freios",
            "kind": "normal",
            "days": 7,
            "price": 10000,
            "reliability": 65,
            "condition": 100,
        }
        used = dict(
            new, kind="usada", days=2, price=6000, condition=70, freight=500, month=2
        )
        used.update(changes)
        return m.sourcing_choice(
            {"options": [new, used], "month": 2},
            {"component": "freios", "deadline": 10},
            10 - days,
        )

    def test_utility(self):
        self.assertEqual(self.choice(7)["kind"], "usada")
        self.assertEqual(self.choice(7, reliability=45)["kind"], "normal")
        self.assertEqual(self.choice(7, freight=3000)["kind"], "normal")

    def test_tie(self):
        self.assertEqual(self.choice(7, price=6550)["kind"], "usada")
        self.assertEqual(self.choice(7, price=6570)["kind"], "normal")

    def test_deadline(self):
        self.assertIsNone(self.choice(1))
        self.assertIsNone(self.choice(2, month=1))
        self.assertIsNone(self.choice(2, limit=6499))
        self.assertEqual(self.choice(2)["kind"], "usada")


class Warehouse(unittest.TestCase):
    def setUp(self):
        t = self.t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.market_arm = "C2"
        t.begin(1)
        src.month(t, 0)

    def test_reserve(self):
        t = self.t
        t.materials = 199
        self.assertEqual(src.occupied(t), 199)
        t.spares.append(deepcopy(t.cars[0].units["motor"]))
        service(t, 0, DAYS[0])
        self.assertEqual(src.occupied(t), 200)
        self.assertFalse(any(c.orders for c in t.cars))
        t.spares.clear()
        service(t, 0, DAYS[0])
        self.assertEqual(sum(len(c.orders) for c in t.cars), 1)
        self.assertEqual(src.occupied(t), 200)
        t.cars[0].install(DAYS[0])
        self.assertEqual(src.occupied(t), 199)

    def test_expiry(self):
        t = self.t
        offer = t.offers[0]
        u = src.take(t, offer, 2, 0)
        self.assertEqual(u.hp, offer["condition"])
        self.assertEqual(u.d["confiabilidade"], offer["reliability"])
        self.assertEqual(len(t.offers), 7)
        src.month(t, 1)
        self.assertEqual(
            (t.audit["ofertadas"], t.audit["compradas"], t.audit["expiradas"]),
            (16, 1, 7),
        )
        self.assertTrue(all(o["month"] == 1 for o in t.offers))

    def test_dry_run(self):
        t = self.t
        before = deepcopy(t.offers)
        service(t, 0, DAYS[0], quote=True)
        self.assertEqual(t.offers, before)
        self.assertEqual(t.audit["compradas"], 0)
