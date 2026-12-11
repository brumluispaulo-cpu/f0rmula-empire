"""Testes dirigidos da SIM-ECO-002-C. Executar desta pasta: python -m unittest -v test_eco002c"""
import hashlib
import io
import unittest
from pathlib import Path

import numpy as np
import pandas as pd

import simulate_c as sc
from simulate_c import common

HERE = Path(__file__).resolve().parent
SEED = 530001
PUBLISHED = HERE.parent / "sim_eco_001" / "results" / "raw" / "receita_indexada.csv.gz"
# SHA-256 de tests/experiments/sim_eco_001/simulate.py no commit 1a751dfc (PR #87).
PINNED_SIMULATOR_SHA256 = "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5"


def frames(cfg, tables, seeds, years):
    previous = sc.use_tables(tables)
    try:
        return pd.concat(common.World(list(seeds), cfg).simulate(years), ignore_index=True)
    finally:
        sc.use_tables(previous)


def treated(seeds, years):
    return frames(sc.TREATED, sc.C_TABLES, seeds, years)


def control(seeds, years):
    return frames(sc.CONTROL, sc.REFERENCE, seeds, years)


class Tables(unittest.TestCase):
    def test_assigned_levels(self):
        pct = sc.annual_percent(sc.C_TABLES)
        np.testing.assert_allclose(pct["MARK"], [7.5, 11.875, 16.25, 20.625, 25])
        np.testing.assert_allclose(pct["FUEL"], [1.5, 2.375, 3.25, 4.125, 5])
        np.testing.assert_allclose(pct["LOGISTICS"], [4.5, 5.5, 6.5, 7.5, 8.5])
        for values in pct.values():
            self.assertTrue(np.allclose(np.diff(values), np.diff(values)[0]))
            self.assertTrue(np.all(np.diff(values) > 0))

    def test_investor_base_is_70_percent_of_catalogue(self):
        base = sc.C_TABLES["BASE"] / common.M
        np.testing.assert_array_equal(base[:, 0], [7, 10.5, 14, 17.5, 21])   # Bronze, US$ mi
        np.testing.assert_array_equal(base[:, 1], base[:, 0] * 3)            # Silver ×3
        np.testing.assert_array_equal(base[:, 2], base[:, 0] * 8)            # Gold ×8
        np.testing.assert_array_equal(sc.C_TABLES["BASE"] * 10, sc.REFERENCE["BASE"] * 7)
        # Controle: corte de 40% sobre a mesma base (60%), como na SIM-ECO-001 e na 002-B.
        np.testing.assert_array_equal(common.BASE * 6 // 10 // common.M,
                                      [[6, 18, 48], [9, 27, 72], [12, 36, 96], [15, 45, 120], [18, 54, 144]])

    def test_reference_tables_untouched(self):
        pct = sc.annual_percent(sc.REFERENCE)
        np.testing.assert_allclose(pct["MARK"], [10, 15, 20, 25, 30])
        np.testing.assert_allclose(pct["LOGISTICS"], [4.5, 5.5, 6.5, 7.5, 8.5])
        np.testing.assert_allclose(pct["FUEL"], [1.5, 2.25, 3, 4, 5])
        np.testing.assert_array_equal(sc.REFERENCE["BASE"] // common.M,
                                      [[10, 30, 80], [15, 45, 120], [20, 60, 160], [25, 75, 200], [30, 90, 240]])

    def test_only_assigned_tables_and_cut_change(self):
        source = (HERE.parent / "sim_eco_001" / "simulate.py").read_bytes()
        self.assertEqual(hashlib.sha256(source).hexdigest(), PINNED_SIMULATOR_SHA256)
        self.assertEqual(sc.COMMON_SHA256, PINNED_SIMULATOR_SHA256)
        before = {k: v.copy() for k, v in vars(common).items() if isinstance(v, np.ndarray)}
        previous = sc.use_tables(sc.C_TABLES)
        try:
            after = {k: v for k, v in vars(common).items() if isinstance(v, np.ndarray)}
            changed = {k for k in before if not np.array_equal(before[k], after[k])}
            self.assertEqual(changed, {"BASE", "MARK", "FUEL"})  # logística mantém os níveis originais
        finally:
            sc.use_tables(previous)
        for k, v in before.items():
            np.testing.assert_array_equal(getattr(common, k), v)
        self.assertEqual(sc.CONTROL, common.SCENARIOS["receita_indexada"])
        self.assertTrue(sc.CONTROL.indexed_public and sc.TREATED.indexed_public)
        self.assertTrue(sc.CONTROL.reducer and sc.TREATED.reducer)
        self.assertTrue(sc.CONTROL.cut and not sc.TREATED.cut)


class Charges(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.c = treated([SEED, SEED + 1], 3)
        cls.k = control([SEED, SEED + 1], 3)

    def test_annual_charge_is_level_percent_of_cap_billed_24_times(self):
        pct = sc.annual_percent(sc.C_TABLES)
        f = self.c
        for item, level_col, key in (("logistics", "logistics_company", "LOGISTICS"),
                                     ("fuel", "fuel_company", "FUEL"),
                                     ("marketing", "marketing_level", "MARK")):
            per_gp = np.floor(f.cap * pct[key][f[level_col] - 1] / 100 / 24 + .5)
            np.testing.assert_array_equal(f[item], 24 * per_gp, err_msg=item)

    def test_first_season_investor_is_seven_sixths_of_control(self):
        c, k = self.c[self.c.season == 1], self.k[self.k.season == 1]
        np.testing.assert_array_equal(c.investor_reducer_pct.to_numpy(), k.investor_reducer_pct.to_numpy())
        mask = k.investor.to_numpy() > 0
        self.assertTrue(mask.all())
        ratio = c.investor.to_numpy() / k.investor.to_numpy()
        np.testing.assert_allclose(ratio, 7 / 6, rtol=1e-6)

    def test_marketing_outside_and_operations_inside_cap(self):
        self.assertIn("marketing", common.OUT_CAP)
        self.assertIn("logistics", common.IN_CAP)
        self.assertIn("fuel", common.IN_CAP)
        f = self.c
        np.testing.assert_array_equal(f.expense_in, f[list(common.IN_CAP)].sum(axis=1))
        self.assertTrue((f.expense_in <= f.cap).all())

    def test_conservation_and_public_revenue_indexed(self):
        f = self.c
        np.testing.assert_array_equal(f.cash, f.open_cash + f[list(common.INCOME)].sum(axis=1) + f.loan_in - f.paid)
        np.testing.assert_array_equal(f.profit, f[list(common.INCOME)].sum(axis=1)
                                      - f[list(common.IN_CAP + common.OUT_CAP)].sum(axis=1))
        tv = f.tier.map({1: 200_000_000, 2: 600_000_000, 3: 1_600_000_000})
        np.testing.assert_array_equal(f.tv, np.floor(tv * f.cpi + .5))
        self.assertTrue((f.cash >= 0).all())

    def test_same_initial_conditions_and_levels_as_control(self):
        c, k = self.c[self.c.season == 1], self.k[self.k.season == 1]
        for col in ("seed", "team", "logistics_company", "fuel_company", "marketing_level", "policy", "size",
                    "tier", "starting_tier", "open_cash"):
            np.testing.assert_array_equal(k[col].to_numpy(), c[col].to_numpy(), err_msg=col)
        np.testing.assert_array_equal(c.logistics.to_numpy(), k.logistics.to_numpy())
        self.assertTrue((c.marketing.to_numpy() < k.marketing.to_numpy()).all())
        self.assertTrue((c.fuel.to_numpy() >= k.fuel.to_numpy()).all())


class Determinism(unittest.TestCase):
    def test_control_reproduces_published_sim_eco_001_data(self):
        if not PUBLISHED.exists():
            self.skipTest("dados brutos da SIM-ECO-001 ausentes")
        mine = control([SEED, SEED + 1], 2)
        published = pd.read_csv(PUBLISHED, nrows=16 * 42 * 2, low_memory=False)
        published = published[published.seed <= SEED + 1].reset_index(drop=True)
        text = io.StringIO()
        mine.to_csv(text, index=False)
        pd.testing.assert_frame_equal(pd.read_csv(io.StringIO(text.getvalue()), low_memory=False), published)

    def test_treatment_replay_and_batching(self):
        a = treated([SEED], 3)
        pd.testing.assert_frame_equal(a, treated([SEED], 3))
        c = treated([SEED + 1, SEED], 3)
        pd.testing.assert_frame_equal(a, c[c.seed == SEED].reset_index(drop=True))

    def test_player_and_ai_same_rules(self):
        previous = sc.use_tables(sc.C_TABLES)
        try:
            a = common.World([SEED], sc.TREATED)
            b = common.World([SEED], sc.TREATED)
            b.player[:] = False
            for player, ai in zip(a.simulate(4), b.simulate(4)):
                pd.testing.assert_frame_equal(player.drop(columns=["player_proxy", "game_over_proxy"]),
                                              ai.drop(columns=["player_proxy", "game_over_proxy"]))
        finally:
            sc.use_tables(previous)


def load_common_suite():
    """Os 14 testes dirigidos da SIM-ECO-001, reexecutados sob o tratamento 002-C."""
    import test_simulate

    class CommonUnderC(test_simulate.EconomyTests):
        @classmethod
        def setUpClass(cls):
            cls._previous_tables = sc.use_tables(sc.C_TABLES)
            cls._previous_main = test_simulate.MAIN
            test_simulate.MAIN = sc.TREATED
            super().setUpClass()

        @classmethod
        def tearDownClass(cls):
            test_simulate.MAIN = cls._previous_main
            sc.use_tables(cls._previous_tables)

    return CommonUnderC


CommonUnderC = load_common_suite()
CommonUnderC.__qualname__ = "CommonUnderC"

if __name__ == "__main__":
    unittest.main(verbosity=2)
