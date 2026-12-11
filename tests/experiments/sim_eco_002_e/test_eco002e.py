"""Testes dirigidos de SIM-ECO-002-E sobre o simulador comum de SIM-ECO-001."""
import hashlib
import unittest

import numpy as np
import pandas as pd

import eco002e as e

sim, simE = e.sim, e.simE
SEED = 530001

def run(arm, years, seeds=(SEED,), player=True):
    w = e.world(arm, seeds)
    if not player:
        w.player[:] = False
    return list(w.simulate(years))

class Eco002ETests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.e = pd.concat(run("eco_002_e", 7), ignore_index=True)
        cls.p = pd.concat(run("protocolo", 7), ignore_index=True)

    def tearDown(self):
        e._reset(sim)
        e._reset(simE)

    def test_common_simulator_unchanged(self):
        digest = hashlib.sha256((e.COMMON / "simulate.py").read_bytes()).hexdigest()
        self.assertEqual(digest, e.COMMON_SHA256)

    def test_derived_module_is_pure_parameterisation(self):
        e._reset(sim)
        e._reset(simE)  # tabelas e parâmetros comuns nos dois módulos
        for cfg in (sim.MAIN, e.PROTOCOL):
            a = list(sim.World([SEED, SEED + 7], cfg).simulate(4))
            b = list(simE.World([SEED, SEED + 7], cfg).simulate(4))
            for x, y in zip(a, b):
                pd.testing.assert_frame_equal(x, y)
        self.assertEqual(len(e.SUBSTITUTIONS), 5)

    def test_tables_of_strategy(self):
        module, cfg = e.apply("eco_002_e")
        self.assertIs(module, simE)
        self.assertTrue(cfg.cut and cfg.reducer and cfg.indexed_public and cfg.sponsor)
        self.assertEqual(cfg.inflation, .03)
        np.testing.assert_array_equal(simE.MARK, [5, 10, 15, 20, 25])
        np.testing.assert_allclose(simE.FUEL, [15, 23.75, 32.5, 41.25, 50])
        self.assertEqual(len(set(np.round(np.diff(simE.FUEL), 9))), 1)
        np.testing.assert_array_equal(simE.LOGISTICS, e.ORIGINAL["LOGISTICS"])   # logística mantida
        np.testing.assert_array_equal(simE.TYRE, e.ORIGINAL["TYRE"])             # pneus mantidos
        np.testing.assert_array_equal(simE.BASE, e.ORIGINAL["BASE"])             # 60% via cut
        np.testing.assert_array_equal(simE.ECON["race"], e.ORIGINAL_ECON["race"])  # prêmio individual mantido
        np.testing.assert_array_equal(simE.ECON["tv"], [300_000_000, 900_000_000, 2_400_000_000])
        np.testing.assert_array_equal(simE.ECON["champion"], [500_000_000, 1_500_000_000, 4_000_000_000])
        np.testing.assert_array_equal(simE.ECON["last"], [62_500_000, 187_500_000, 500_000_000])
        for k in ("sponsor_main", "sponsor_other", "gp"):
            np.testing.assert_array_equal(simE.ECON[k], e.ORIGINAL_ECON[k])
        # 40% + 45% + 15% com desempenho na meta em todos os GPs e no fim do ano
        gp_share = simE.SP_GP[0] * simE.SP_GP_WEIGHT * 24 / simE.SP_GP_DIV
        end_share = simE.SP_END[5] * 15 / 10_000
        self.assertAlmostEqual(simE.SP_OPEN / 100, .40)
        self.assertAlmostEqual(gp_share, .45)
        self.assertAlmostEqual(end_share, .15)
        # o módulo comum segue com as tabelas comuns
        np.testing.assert_array_equal(sim.ECON["tv"], e.ORIGINAL_ECON["tv"])
        self.assertEqual((sim.SP_OPEN, sim.SP_GP_WEIGHT, sim.SP_GP_DIV), (25, 6, 24_000))

    def test_sponsor_split_in_season(self):
        w = e.world("eco_002_e", [SEED])
        for year, frame in enumerate(w.simulate(4), 1):
            base = w.season_sponsor_base
            np.testing.assert_array_equal(frame.sponsor_sign, sim.ratio(base, 40).sum(axis=1))
            self.assertTrue((frame.sponsor_gp <= sim.ratio(base, 45).sum(axis=1) + 7).all())
            self.assertTrue((frame.sponsor_end <= (base * 1875 // 10_000).sum(axis=1) + 7).all())
        self.assertGreater(self.e.sponsor_gp.sum(), 0)

    def test_public_revenue_tv_and_constructors(self):
        f = self.e
        tv = f.tier.map({1: 300_000_000, 2: 900_000_000, 3: 2_400_000_000})
        np.testing.assert_array_equal(f.tv, np.floor(tv * f.cpi + .5))
        t = f.tier.to_numpy() - 1
        e.apply("eco_002_e")
        champ, last = simE.ECON["champion"], simE.ECON["last"]
        g = sim.GRID[t]
        nominal = last[t] + sim.ratio(champ[t] - last[t], g - f.position.to_numpy(), g - 1)
        np.testing.assert_array_equal(f.constructor, np.floor(nominal * f.cpi.to_numpy() + .5))

    def test_marketing_and_fuel_shares_of_cap(self):
        frame = self.e[self.e.blocked_gps == 0]
        for col, lo, hi in (("marketing", .05, .25), ("fuel", .015, .05), ("logistics", .045, .085)):
            share = frame[col] / frame.cap
            self.assertTrue((share[frame[col] > 0] >= lo - 1e-6).all(), col)
            self.assertTrue((share <= hi + 1e-6).all(), col)

    def test_year_one_investor_unchanged(self):
        a, p = self.e[self.e.season == 1], self.p[self.p.season == 1]
        self.assertTrue((a.investor_reducer_pct == 100).all())
        np.testing.assert_array_equal(a.investor.to_numpy(), p.investor.to_numpy())

    def test_reference_untouched_after_patching(self):
        e._reset(sim)
        orig = list(sim.World([SEED], sim.MAIN).simulate(3))
        list(e.world("eco_002_e", [SEED]).simulate(2))
        e.apply("protocolo")
        e._reset(sim)
        ref = list(sim.World([SEED], sim.MAIN).simulate(3))
        for x, y in zip(ref, orig):
            pd.testing.assert_frame_equal(x, y)

    def test_conservation_cap_and_no_duplicates(self):
        f = self.e
        np.testing.assert_array_equal(f.cash, f.open_cash + f[list(sim.INCOME)].sum(axis=1) + f.loan_in - f.paid)
        debt_before = f.groupby("team").debt.shift().fillna(0).astype(int)
        np.testing.assert_array_equal(f.debt, debt_before + f.loan_in - f.principal_paid)
        np.testing.assert_array_equal(f.profit, f[list(sim.INCOME)].sum(axis=1) - f[list(sim.IN_CAP + sim.OUT_CAP)].sum(axis=1))
        np.testing.assert_array_equal(f.wealth, f.cash + f.assets - f.debt - f.nonprincipal_arrears)
        self.assertTrue((f.expense_in <= f.cap).all())
        self.assertTrue((f.cash >= 0).all())
        self.assertFalse(f.duplicated(["seed", "team", "season"]).any())
        self.assertEqual(f.promoted.sum(), f.demoted.sum())
        self.assertEqual(f.used_bought.sum(), f.used_sold.sum())

    def test_determinism_and_batching(self):
        x = run("eco_002_e", 3)
        y = run("eco_002_e", 3, seeds=(SEED + 1, SEED))
        for a, b, c in zip(x, run("eco_002_e", 3), y):
            pd.testing.assert_frame_equal(a, b)
            pd.testing.assert_frame_equal(a, c.query("seed == @SEED").reset_index(drop=True))

    def test_player_ai_same_rules(self):
        for pl, ai in zip(run("eco_002_e", 4), run("eco_002_e", 4, player=False)):
            pd.testing.assert_frame_equal(pl.drop(columns=["player_proxy", "game_over_proxy"]),
                                          ai.drop(columns=["player_proxy", "game_over_proxy"]))

if __name__ == "__main__":
    unittest.main(verbosity=2)
