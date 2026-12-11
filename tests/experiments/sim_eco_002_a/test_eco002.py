"""Testes dirigidos de SIM-ECO-002-A sobre o simulador comum de SIM-ECO-001."""
import unittest

import numpy as np
import pandas as pd

import eco002 as e

sim = e.sim
SEED = 530001

def run(scenario, years, seeds=(SEED,), player=True):
    w = e.world(scenario, seeds)
    if not player:
        w.player[:] = False
    return list(w.simulate(years))

class Eco002Tests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.a = pd.concat(run("eco_002_a", 7), ignore_index=True)
        cls.p = pd.concat(run("protocolo", 7), ignore_index=True)

    def tearDown(self):
        e.apply("sim_eco_001")

    def test_investor_table_80_pct(self):
        e.apply("eco_002_a")
        np.testing.assert_array_equal(sim.BASE // sim.M,
            [[8, 24, 64], [12, 36, 96], [16, 48, 128], [20, 60, 160], [24, 72, 192]])
        np.testing.assert_array_equal(sim.BASE[:, 1], sim.BASE[:, 0] * 3)
        np.testing.assert_array_equal(sim.BASE[:, 2], sim.BASE[:, 0] * 8)
        self.assertFalse(e.SCENARIOS["eco_002_a"].cut)
        self.assertTrue(e.SCENARIOS["eco_002_a"].reducer)

    def test_linear_price_levels(self):
        e.apply("eco_002_a")
        np.testing.assert_allclose(sim.FUEL, [15, 23.75, 32.5, 41.25, 50])
        np.testing.assert_array_equal(sim.MARK, [10, 15, 20, 25, 30])
        np.testing.assert_array_equal(sim.LOGISTICS, [45, 55, 65, 75, 85])
        for arr in (sim.FUEL, sim.MARK, sim.LOGISTICS):
            self.assertEqual(len(set(np.round(np.diff(arr), 9))), 1)

    def test_annual_cost_shares_of_cap(self):
        # Shares of the annual cap actually charged over a season (24 GPs).
        frame = self.a[self.a.blocked_gps == 0]
        for col, lo, hi in (("logistics", .045, .085), ("fuel", .015, .05), ("marketing", .10, .30)):
            share = frame[col] / frame.cap
            self.assertTrue((share[frame[col] > 0] >= lo - 1e-6).all(), col)
            self.assertTrue((share <= hi + 1e-6).all(), col)

    def test_reference_untouched_after_patching(self):
        e.apply("eco_002_a")
        ref = run("sim_eco_001", 3)
        orig = list(sim.World([SEED], sim.MAIN).simulate(3))
        for x, y in zip(ref, orig):
            pd.testing.assert_frame_equal(x, y)

    def test_year_one_investor_exactly_four_thirds_of_control(self):
        a, p = self.a[self.a.season == 1], self.p[self.p.season == 1]
        self.assertTrue((a.investor_reducer_pct == 100).all())
        np.testing.assert_array_equal(a.investor.to_numpy() * 3, p.investor.to_numpy() * 4)

    def test_indexed_public_revenue(self):
        tv = self.a.tier.map({1: 200_000_000, 2: 600_000_000, 3: 1_600_000_000})
        np.testing.assert_array_equal(self.a.tv, np.floor(tv * self.a.cpi + .5))

    def test_conservation_cap_and_no_duplicates(self):
        f = self.a
        np.testing.assert_array_equal(f.cash, f.open_cash + f[list(sim.INCOME)].sum(axis=1) + f.loan_in - f.paid)
        debt_before = f.groupby("team").debt.shift().fillna(0).astype(int)
        np.testing.assert_array_equal(f.debt, debt_before + f.loan_in - f.principal_paid)
        np.testing.assert_array_equal(f.profit, f[list(sim.INCOME)].sum(axis=1) - f[list(sim.IN_CAP + sim.OUT_CAP)].sum(axis=1))
        np.testing.assert_array_equal(f.wealth, f.cash + f.assets - f.debt - f.nonprincipal_arrears)
        self.assertTrue((f.expense_in <= f.cap).all())
        self.assertTrue((f.cash >= 0).all())
        self.assertEqual(len(sim.FIELDS), len(set(sim.FIELDS)))
        self.assertFalse(f.duplicated(["seed", "team", "season"]).any())
        self.assertEqual(f.promoted.sum(), f.demoted.sum())
        self.assertEqual(f.used_bought.sum(), f.used_sold.sum())

    def test_determinism_and_batching(self):
        x = run("eco_002_a", 3)
        y = run("eco_002_a", 3, seeds=(SEED + 1, SEED))
        for a, b, c in zip(x, run("eco_002_a", 3), y):
            pd.testing.assert_frame_equal(a, b)
            pd.testing.assert_frame_equal(a, c.query("seed == @SEED").reset_index(drop=True))

    def test_player_ai_same_rules(self):
        for pl, ai in zip(run("eco_002_a", 4), run("eco_002_a", 4, player=False)):
            pd.testing.assert_frame_equal(pl.drop(columns=["player_proxy", "game_over_proxy"]),
                                          ai.drop(columns=["player_proxy", "game_over_proxy"]))

if __name__ == "__main__":
    unittest.main(verbosity=2)
