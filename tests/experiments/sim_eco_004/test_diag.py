"""Casos A0 da revisão de diagnóstico."""

import unittest
from simulate import Team, Market
from engineering import service
from race import event, DAYS


class Diagnostic(unittest.TestCase):
    def setUp(self):
        t = self.t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.observer = None
        t.begin(1)
        t.plan(0)

    def test_absent_before_practice(self):
        t = self.t
        event([t], 0, 1, "normal", DAYS[0], DAYS[1])
        self.assertEqual(t.starts, 0)
        self.assertEqual(t.audit["D_pneus"], 0)
        self.assertEqual(t.cars[0].tyres, [0] * 5)

    def test_reserve_matches_essential_orders(self):
        t = self.t
        base = t.policy[0] * (t.wage + t.maintenance) + t.forecast(0,0)
        before = t.cash
        service(t, 0, DAYS[0])
        self.assertGreater(before, t.cash)
        self.assertEqual(t.reserve - base, before - t.cash)
        t.plan(0)
        self.assertEqual(t.reserve, base)

    def test_essential_in_restriction(self):
        t = self.t
        t.delay = 35
        service(t, 0, DAYS[0])
        self.assertEqual(t.audit["essencial_restricao"], 10)
