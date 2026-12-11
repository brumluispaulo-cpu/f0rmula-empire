import hashlib
from fractions import Fraction
from pathlib import Path
import unittest

import numpy as np
import pandas as pd

from run import LOGISTICS, MARK, FUEL, SIGN, PERFORMANCE, TV, ORIGINAL, engine


class StrategyFTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.control = engine()
        cls.strategy = engine(True)

    def test_isolation(self):
        expected = (Path(__file__).with_name("original.sha256").read_text().strip())
        self.assertEqual(hashlib.sha256((ORIGINAL / "simulate.py").read_bytes()).hexdigest(), expected)
        self.assertEqual(self.control.SCENARIOS["receita_indexada"].__dict__,
                         self.strategy.SCENARIOS["estrategia_f"].__dict__)
        np.testing.assert_array_equal(self.control.ECON["tv"], [200_000_000, 600_000_000, 1_600_000_000])
        for key in self.control.ECON.keys() - {"tv"}:
            np.testing.assert_array_equal(self.control.ECON[key], self.strategy.ECON[key])
        self.assertFalse(np.shares_memory(self.control.BASE, self.strategy.BASE))
        np.testing.assert_array_equal(self.strategy.BASE, self.control.BASE)

    def test_annual_expenses_and_tv(self):
        w = self.strategy.World([530001], self.strategy.SCENARIOS["estrategia_f"])
        for _ in w.simulate(4):
            pass
        w.initialize_season(5)
        for annual, level, actual, denominator in (
            (LOGISTICS, w.log, w.gp_log, 2_400_000), (FUEL, w.fuel, w.gp_fuel, 24_000_000),
            (MARK, w.mark, w.gp_market, 240_000)
        ):
            expected = [int(Fraction(int(cap * rate), denominator) + Fraction(1, 2))
                        for cap, rate in zip(w.book.cap, annual[w.tier, level])]
            np.testing.assert_array_equal(actual, expected)
        np.testing.assert_array_equal(w.book.flows["tv"], w.money(TV[w.tier]))
        self.assertIn("marketing", self.strategy.OUT_CAP)
        self.assertIn("logistics", self.strategy.IN_CAP)
        self.assertIn("fuel", self.strategy.IN_CAP)

    def test_sponsorship_integer_math_all_categories(self):
        w = self.strategy.World([530001], self.strategy.SCENARIOS["estrategia_f"])
        w.initialize_season(1)
        contracts = w.sp_value.copy()
        opening = w.sponsor_paid.copy()
        performance_percent = [40, 50, 60]
        self.assertEqual(list(SIGN), [45, 35, 25])
        self.assertEqual(list(PERFORMANCE), performance_percent)
        np.testing.assert_array_equal(SIGN + PERFORMANCE + 15, [100] * 3)
        np.testing.assert_array_equal(opening, (contracts * SIGN[w.tier, None] + 50) // 100)
        paid_before = w.sponsor_paid.copy()
        for gp, month in enumerate(self.strategy.EVENT_MONTH):
            w.gp(gp, month, 32 + gp * 13)
            weights = w.sponsor_target_payout
            expected = (contracts * weights + 120_000) // 240_000
            np.testing.assert_array_equal(w.sponsor_paid - opening, expected)
            self.assertTrue((w.sponsor_paid >= paid_before).all())
            paid_before = w.sponsor_paid.copy()
        self.assertTrue(((w.sponsor_paid - opening) <=
                         (contracts * PERFORMANCE[w.tier, None] + 50) // 100).all())
        result = w.close(364)
        gaps = np.clip(result.position.to_numpy()[:, None] - w.sp_target, -5, 6) + 5
        end = (contracts * self.strategy.SP_END[gaps] * 15 + 5000) // 10000
        np.testing.assert_array_equal(result.sponsor_end, end.sum(axis=1))
        for opening_pct, gp_pct in zip(SIGN.tolist(), performance_percent):
            for contract in (1, 9999, 380_500_001):
                opening_exact = Fraction(contract * opening_pct, 100)
                gp_exact = Fraction(contract * gp_pct, 24 * 100)
                end_exact = Fraction(contract * 15, 100)
                self.assertEqual(opening_exact + 24 * gp_exact + end_exact, contract)

    def test_full_season_conservation_determinism_and_player_equality(self):
        cfg = self.strategy.SCENARIOS["estrategia_f"]
        baseline = self.strategy.World([530001], cfg)
        alternate = self.strategy.World([530001, 530002], cfg)
        for left, right in zip(baseline.simulate(2), alternate.simulate(2)):
            pd.testing.assert_frame_equal(left, right.query("seed == 530001").reset_index(drop=True))
            self.assertTrue(left.expense_in.le(left.cap).all())
            pd.testing.assert_series_equal(left.cash, left.open_cash + left.income + left.loan_in - left.paid,
                                           check_names=False)
        a = self.strategy.World([530001], cfg)
        b = self.strategy.World([530001], cfg)
        b.player[:] = False
        left, right = next(a.simulate(1)), next(b.simulate(1))
        cols = [*self.strategy.INCOME, *self.strategy.IN_CAP, *self.strategy.OUT_CAP,
                "cash", "debt", "cap", "points"]
        pd.testing.assert_frame_equal(left[cols], right[cols])


if __name__ == "__main__":
    unittest.main()
