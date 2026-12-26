"""Adaptação ao contrato atual das propriedades do #87, sem importar seu World."""

import copy
import unittest
from decimal import Decimal
import model as m
from simulate import Team, Market, initial, GRID
from people import stream
from race import MONTHS, DAYS, event


class Regression(unittest.TestCase):
    def setUp(self):
        self.t = t = Team(530001, 1, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        t.plan(0)

    def test_investor_table_and_exact_thresholds(self):
        self.assertIn(self.t.investor, [600000000, 900000000, 1200000000])
        for th, at, above in [
            (25, 100, 90),
            (50, 90, 75),
            (100, 75, 50),
            (150, 50, 25),
            (200, 25, 10),
        ]:
            self.assertEqual(m.reducer_pct(th * 100, 10000, False, 0), at)
            self.assertEqual(m.reducer_pct(th * 100 + 1, 10000, False, 0), above)

    def test_fixed_nominal_investor_contract_and_exclusion_from_reducer(self):
        t = self.t
        t.term = 2
        t.year = 2
        amount = t.investor
        t.contracts()
        self.assertEqual(amount, t.investor)
        self.assertEqual(t.ignored, 0)

    def test_asymmetric_sponsor_schedule_D22(self):
        for c, sign, per in zip("BSG", [2160, 1680, 1200], [40, 50, 60]):
            self.assertEqual(m.sponsor_schedule(c, 4800), (sign, [per] * 48, 720))

    def test_legacy_no_double_operation(self):
        self.assertEqual(self.t.logistics, 3125000)
        self.assertEqual(self.t.fuel, 2083333)
        self.assertEqual(
            self.t.gp_cost,
            3125000
            + 2083333
            + 2 * 100 * (2 * 2950 + 2 * 2800 + 3 * 2385 + 4 * 2800 + 4 * 2950),
        )

    def test_ledger_conserves_cash_and_debt_no_rescue_pool(self):
        t = self.t
        t.cash = 0
        t.guarantee = 0
        t.invoice("fornecedor", 300, 0)
        t.receive(200)
        t.settle(1)
        self.assertEqual((t.cash, t.due[0]["valor"], t.loans), (0, 100, []))
        t.borrow(100, 12)
        t.settle(2)
        self.assertEqual((t.cash, t.due, t.loans[0][0]), (0, [], 100))

    def test_cap_reservation_and_no_optional_negative_cash(self):
        t = self.t
        t.cap = 100
        t.protected = 40
        t.spent = 0
        t.cash = 100
        self.assertFalse(t.spend(61))
        self.assertTrue(t.spend(60))
        self.assertFalse(t.spend(41, False))
        self.assertEqual(t.spent, 60)

    def test_tyres_keep_unused_and_discard_used_D32(self):
        t = self.t
        # O carro precisa estar completo para inscrever o piloto no evento.
        from engineering import service

        service(t, 0, DAYS[0])
        for gp, weather in enumerate(["normal", "chuva"]):
            event([t], gp, 1, weather, DAYS[gp], DAYS[gp + 1])
        self.assertEqual(t.cars[0].tyres, [2, 2, 4, 5, 5])

    def test_schedule_and_transfers(self):
        self.assertEqual(len(MONTHS), 24)
        self.assertEqual(len(set(DAYS)), 24)
        for i, c in enumerate("BSG"):
            self.assertEqual(sum(x[0] == c for x in initial(530001)), GRID[i])
        t = self.t
        t.access = 50
        t.move("S")
        self.assertEqual((t.access, t.term, t.rank), (0, 0, 7))

    def test_marketing_preserves_loss_sign(self):
        for level in range(5):
            t = self.t
            t.mark = level
            t.rep = 50
            t.reputation(-3)
            self.assertLess(t.rep, 50)

    def test_recovery_does_not_sell_core_facility(self):
        t = self.t
        t.cash = 0
        t.guarantee = 0
        t.f["tunel"] = 1
        t.invoice("multa", 10000, 0)
        t.settle(119)
        self.assertEqual(t.f["tunel"], 1)
        t.settle(120)
        self.assertEqual(t.f["tunel"], 0)
        self.assertEqual([t.f[k] for k in m.FAC[:4]], [1] * 4)

    def test_inflation_in_cents_over_a_century(self):
        self.assertEqual(
            m.first_year_cap("B", 2, 100),
            round(Decimal(2500000000) * Decimal("1.03") ** 99),
        )

    def test_replay_unaffected_by_batching(self):
        def draws(ids):
            return {k: stream(530001, 3, 12, k).random(10).tolist() for k in ids}

        self.assertEqual(draws(range(42)), draws(reversed(range(42))))

    def test_player_ai_same_rules_for_matching_inputs(self):
        ai = copy.deepcopy(self.t)
        ai.id = 7
        self.assertEqual(ai.decide(0.2), self.t.decide(0.2))
        ai.month(0, None)
        self.t.month(0, None)
        for k in [
            "spent",
            "cash",
            "budget",
            "work",
            "reserve",
            "inflow",
            "outflow",
            "protected",
            "jobs",
            "f",
        ]:
            self.assertEqual(getattr(ai, k), getattr(self.t, k))

    def test_stable_category_ranking(self):
        teams = [copy.copy(self.t) for _ in range(3)]
        for i, t in enumerate(teams):
            t.id = i
            t.points = 100 if i else 0
        self.assertEqual(
            [t.id for t in sorted(reversed(teams), key=lambda t: (-t.points, t.id))],
            [1, 2, 0],
        )
