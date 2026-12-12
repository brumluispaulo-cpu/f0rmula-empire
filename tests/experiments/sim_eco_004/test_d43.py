import unittest

import model as m
from prevention import funds, warn
from race import DAYS
from simulate import Market, Team


class Minimum(unittest.TestCase):
    def setUp(self):
        self.s = {
            "days": [10, 20],
            "next_gp": 10,
            "obligations": [
                {"tipo": "multa", "vencimento": 9, "valor": 5},
                {"tipo": "salario", "vencimento": -1, "valor": 3},
                {"tipo": "parcela", "vencimento": 10, "valor": 40},
            ],
            "e1": 11,
            "fuel": 9,
            "marketing": [4, 8],
            "level": 1,
            "delay": -1,
            "tyre_price": 12,
            "variant": "V2",
        }

    def test_cutoff(self):
        self.assertEqual(m.minimum_to_run(self.s, 2), 88)
        self.assertEqual(m.minimum_to_run(dict(self.s, variant="V1"), 2), 112)

    def test_marketing(self):
        self.assertEqual(m.gp_locks(dict(self.s, delay=30), 2), 72)
        self.assertEqual(m.gp_locks(dict(self.s, delay=29), 2), 80)
        self.assertEqual(m.gp_locks(dict(self.s, marketing_paid_until=10), 2), 72)

    def test_paid(self):
        self.assertEqual(
            m.gp_locks(dict(self.s, dispatched=10, marketing_paid_until=10), 10), 49
        )
        self.assertEqual(m.gp_locks(self.s, 11), 40)
        self.assertEqual(m.gp_locks(self.s, 21), 0)

    def test_commitment(self):
        self.assertEqual(
            m.committed_reserve(dict(self.s, flows=[(1, 10), (19, 4)]), 2), 84
        )


class Expense(unittest.TestCase):
    def setUp(self):
        t = self.t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)

    def test_strict(self):
        t = self.t
        t.id = 1
        t.cash = 110
        self.assertEqual(funds(t, 100), 9)
        t.cash += 1
        self.assertEqual(funds(t, 100), 10)
        self.assertTrue(t.spend(11, item="externa"))

    def test_warning(self):
        t = self.t
        t.cash = 110
        self.assertGreaterEqual(funds(t, 100), 10)
        warn(t, 100, 10)
        self.assertEqual(t.audit["alerta_D43"], 1)
        t.career = "fim"
        self.assertEqual(funds(t, 100), 9)

    def test_plan(self):
        t = self.t
        initial = t.forecast(0, 0)
        t.variant = "V1"
        self.assertEqual(t.forecast(0, 0) - initial, 24 * t.tyre_price)
        t.logistics *= 2
        self.assertEqual(t.forecast(0, 0) - initial, 24 * t.tyre_price)

    def test_next_month(self):
        t = self.t
        t.paid_month = 2
        t.loans = [[50000, 1, 99999]]
        t.fines = [33]
        self.assertEqual(
            t.minimum(DAYS[1], 1, True)
            - m.gp_locks(dict(t.locks(), dispatched=DAYS[1]), DAYS[1]),
            t.wage + t.maintenance + len(t.school) * t.cost(15000) + 50500 + 33,
        )
