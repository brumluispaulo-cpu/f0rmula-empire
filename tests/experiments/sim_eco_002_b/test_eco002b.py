"""Directed tests of SIM-ECO-002-B. Run from this folder: python -m unittest -v test_eco002b"""
import hashlib
import io
import unittest
from pathlib import Path

import numpy as np
import pandas as pd

import simulate_b as sb
from simulate_b import common

HERE = Path(__file__).resolve().parent
SEED = 530001
PUBLISHED = HERE.parent / "sim_eco_001" / "results" / "raw" / "receita_indexada.csv.gz"


def frames(cfg, prices, seeds, years):
    previous = sb.use_prices(prices)
    try:
        return pd.concat(common.World(list(seeds), cfg).simulate(years), ignore_index=True)
    finally:
        sb.use_prices(previous)


class PriceTables(unittest.TestCase):
    def test_assigned_levels_are_linear_between_min_and_max(self):
        pct = sb.annual_percent(sb.B_PRICES)
        np.testing.assert_allclose(pct["MARK"], [5, 8.75, 12.5, 16.25, 20])
        np.testing.assert_allclose(pct["LOGISTICS"], [3, 4, 5, 6, 7])
        np.testing.assert_allclose(pct["FUEL"], [1, 1.5, 2, 2.5, 3])
        for values in pct.values():
            self.assertTrue(np.allclose(np.diff(values), np.diff(values)[0]))
            self.assertTrue(np.all(np.diff(values) > 0))

    def test_reference_tables_untouched(self):
        pct = sb.annual_percent(sb.REFERENCE_PRICES)
        np.testing.assert_allclose(pct["MARK"], [10, 15, 20, 25, 30])
        np.testing.assert_allclose(pct["LOGISTICS"], [4.5, 5.5, 6.5, 7.5, 8.5])
        np.testing.assert_allclose(pct["FUEL"], [1.5, 2.25, 3, 4, 5])

    def test_only_three_tables_change(self):
        source = (HERE.parent / "sim_eco_001" / "simulate.py").read_bytes()
        # The common simulator is pinned: the experiment never edits it.
        self.assertEqual(hashlib.sha256(source).hexdigest(), PINNED_SIMULATOR_SHA256)
        before = {k: v.copy() for k, v in vars(common).items() if isinstance(v, np.ndarray)}
        previous = sb.use_prices(sb.B_PRICES)
        try:
            after = {k: v for k, v in vars(common).items() if isinstance(v, np.ndarray)}
            changed = {k for k in before if not np.array_equal(before[k], after[k])}
            self.assertEqual(changed, {"MARK", "LOGISTICS", "FUEL"})
        finally:
            sb.use_prices(previous)
        for k, v in before.items():
            np.testing.assert_array_equal(getattr(common, k), v)
        # Both arms share one configuration; only the protocol's indexation differs from SIM-ECO-001 principal.
        self.assertIs(sb.ARMS["controle_indexado"][0], sb.ARMS["reducao_despesas"][0])
        self.assertEqual(sb.config_differences(common.MAIN, sb.CONTROL), ["indexed_public"])
        self.assertTrue(sb.CONTROL.cut and sb.CONTROL.reducer)
        np.testing.assert_array_equal(common.BASE * 6 // 10 // common.M,
                                      [[6, 18, 48], [9, 27, 72], [12, 36, 96], [15, 45, 120], [18, 54, 144]])


class ChargesPerGP(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.b = frames(sb.CONTROL, sb.B_PRICES, [SEED, SEED + 1], 3)

    def test_annual_charge_is_level_percent_of_cap_billed_24_times(self):
        pct = sb.annual_percent(sb.B_PRICES)
        f = self.b
        for item, level_col, key in (("logistics", "logistics_company", "LOGISTICS"),
                                     ("fuel", "fuel_company", "FUEL"),
                                     ("marketing", "marketing_level", "MARK")):
            per_gp = np.floor(f.cap * pct[key][f[level_col] - 1] / 100 / 24 + .5)
            np.testing.assert_array_equal(f[item], 24 * per_gp, err_msg=item)
            self.assertTrue(np.all(np.abs(f[item] / f.cap * 100 - pct[key][f[level_col] - 1]) < 1e-6))

    def test_marketing_outside_and_operations_inside_cap(self):
        self.assertIn("marketing", common.OUT_CAP)
        self.assertIn("logistics", common.IN_CAP)
        self.assertIn("fuel", common.IN_CAP)
        f = self.b
        np.testing.assert_array_equal(f.expense_in, f[list(common.IN_CAP)].sum(axis=1))
        self.assertTrue((f.expense_in <= f.cap).all())
        self.assertEqual(len(common.FIELDS), len(set(common.FIELDS)))

    def test_conservation_and_public_revenue_indexed(self):
        f = self.b
        np.testing.assert_array_equal(f.cash, f.open_cash + f[list(common.INCOME)].sum(axis=1) + f.loan_in - f.paid)
        np.testing.assert_array_equal(f.profit, f[list(common.INCOME)].sum(axis=1) - f[list(common.IN_CAP + common.OUT_CAP)].sum(axis=1))
        tv = f.tier.map({1: 200_000_000, 2: 600_000_000, 3: 1_600_000_000})
        np.testing.assert_array_equal(f.tv, np.floor(tv * f.cpi + .5))
        self.assertTrue((f.cash >= 0).all())

    def test_same_levels_as_control(self):
        c = frames(sb.CONTROL, sb.REFERENCE_PRICES, [SEED, SEED + 1], 1)
        b = self.b[self.b.season == 1]
        for col in ("logistics_company", "fuel_company", "marketing_level", "policy", "size", "tier"):
            np.testing.assert_array_equal(c[col].to_numpy(), b[col].to_numpy(), err_msg=col)
        self.assertTrue((b.logistics.to_numpy() < c.logistics.to_numpy()).all())
        self.assertTrue((b.marketing.to_numpy() < c.marketing.to_numpy()).all())


class Determinism(unittest.TestCase):
    def test_control_reproduces_published_sim_eco_001_data(self):
        if not PUBLISHED.exists():
            self.skipTest("dados brutos da SIM-ECO-001 ausentes")
        mine = frames(sb.CONTROL, sb.REFERENCE_PRICES, [SEED, SEED + 1], 2)
        published = pd.read_csv(PUBLISHED, nrows=16 * 42 * 2, low_memory=False)
        published = published[published.seed <= SEED + 1].reset_index(drop=True)
        text = io.StringIO()
        mine.to_csv(text, index=False)
        pd.testing.assert_frame_equal(pd.read_csv(io.StringIO(text.getvalue()), low_memory=False), published)

    def test_treatment_replay_and_batching(self):
        a = frames(sb.CONTROL, sb.B_PRICES, [SEED], 3)
        b = frames(sb.CONTROL, sb.B_PRICES, [SEED], 3)
        pd.testing.assert_frame_equal(a, b)
        c = frames(sb.CONTROL, sb.B_PRICES, [SEED + 1, SEED], 3)
        pd.testing.assert_frame_equal(a, c[c.seed == SEED].reset_index(drop=True))

    def test_player_and_ai_same_rules(self):
        previous = sb.use_prices(sb.B_PRICES)
        try:
            a = common.World([SEED], sb.CONTROL)
            b = common.World([SEED], sb.CONTROL)
            b.player[:] = False
            for player, ai in zip(a.simulate(4), b.simulate(4)):
                pd.testing.assert_frame_equal(player.drop(columns=["player_proxy", "game_over_proxy"]),
                                              ai.drop(columns=["player_proxy", "game_over_proxy"]))
        finally:
            sb.use_prices(previous)


def load_common_suite():
    """The 14 SIM-ECO-001 directed tests, rerun under the treatment (B prices and indexed revenue)."""
    import test_simulate

    class CommonUnderB(test_simulate.EconomyTests):
        @classmethod
        def setUpClass(cls):
            cls._previous_prices = sb.use_prices(sb.B_PRICES)
            cls._previous_main = test_simulate.MAIN
            test_simulate.MAIN = sb.CONTROL
            super().setUpClass()

        @classmethod
        def tearDownClass(cls):
            test_simulate.MAIN = cls._previous_main
            sb.use_prices(cls._previous_prices)

    return CommonUnderB


CommonUnderB = load_common_suite()
CommonUnderB.__qualname__ = "CommonUnderB"
# SHA-256 of tests/experiments/sim_eco_001/simulate.py at commit 1a751dfc (PR #87).
PINNED_SIMULATOR_SHA256 = "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5"

if __name__ == "__main__":
    unittest.main(verbosity=2)
