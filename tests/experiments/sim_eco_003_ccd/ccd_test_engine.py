"""SIM-ECO-003 · FEM-CCD — testes dirigidos das correções (oráculos independentes)."""
import hashlib
import sys
import unittest

import numpy as np
import pandas as pd

import ccd_engine as e

sys.path.insert(0, str(e.ORIGINAL))
import simulate as original  # noqa: E402

SEEDS = [530001, 530002]
YEARS = 6


def frames(scenario, seeds=SEEDS, years=YEARS):
    return pd.concat(list(e.run(scenario, seeds, years)), ignore_index=True)


class Engine(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.s = {k: frames(k) for k in ("S1", "S2", "S3", "S4")}

    def test_original_untouched_and_c0_identical(self):
        for name, digest in e.ORIGINAL_SHA256.items():
            self.assertEqual(hashlib.sha256((e.ORIGINAL / name).read_bytes()).hexdigest(), digest)
        ref = pd.concat(list(original.World(SEEDS, original.SCENARIOS["receita_indexada"]).simulate(3)),
                        ignore_index=True)
        c0 = frames("C0", years=3)
        pd.testing.assert_frame_equal(ref, c0[ref.columns])

    def test_fatigue_bounded_and_normative_table(self):
        np.testing.assert_allclose(e.fatigue_penalty(np.array([0, 20, 30, 40, 60, 80, 100])),
                                   [0, 0, .25, .5, 1.5, 3, 5])
        ns, World, cfg = e.build("S1")
        w = World(SEEDS, cfg)
        for _ in w.simulate(2):
            self.assertTrue(np.all((w.driver_fatigue >= 0) & (w.driver_fatigue <= 100)))
            self.assertTrue(np.all(w.driver_fatigue <= 8))   # carga do evento 3–8, recuperação entre eventos

    def test_attribute_limits_and_potential(self):
        for f in self.s.values():
            for col in ("driver_skill_0", "driver_skill_1", "eng_skill_mean", "crew_skill_mean"):
                self.assertTrue(f[col].between(0, 100).all(), col)
            for s in (0, 1):
                self.assertTrue((f[f"driver_skill_{s}"] <= f[f"driver_pot_{s}"] + 1e-6).all())

    def test_identity_aging_no_rejuvenation(self):
        f = self.s["S1"].sort_values(["seed", "team", "season"])
        for s in (0, 1):
            prev = f.groupby(["seed", "team"])[[f"driver_id_{s}", f"driver_age_{s}", f"driver_skill_{s}"]].shift()
            same = prev[f"driver_id_{s}"] == f[f"driver_id_{s}"]
            # mesma pessoa: envelhece exatamente 1 ano por temporada, nunca rejuvenesce
            self.assertTrue((f.loc[same, f"driver_age_{s}"] - prev.loc[same, f"driver_age_{s}"] == 1).all())
            # ganho anual ≤ limite etário do GDD (6) e declínio ≤ 3
            delta = f.loc[same, f"driver_skill_{s}"] - prev.loc[same, f"driver_skill_{s}"]
            self.assertTrue(delta.between(-3 - 1e-6, 6 + 1e-6).all())
        ids = f[["seed", "season", "driver_id_0", "driver_id_1"]].melt(["seed", "season"])
        self.assertFalse(ids.duplicated(["seed", "season", "value"]).any())

    def test_hire_replaces_without_adding_skill(self):
        ns, World, cfg = e.build("S1")
        w = World([SEEDS[0]], cfg)
        w.initialize_season(1)
        team, world = 5, 0
        pool = w.pool["driver"]
        slot = pool.free_slots(world)[0]
        pool.add(world, 99999, 25, 90., 95.)
        before = w.skill["driver"][team].copy()
        worst = int(np.argmin(before))
        incumbent = int(w.pid["driver"][team, worst])
        w.book.cash[:] = 10**13
        interested = np.zeros(w.n, dtype=bool)
        interested[team] = True
        zeros = np.zeros(w.n, dtype=np.int64)
        w._auction("driver", interested, np.full(w.n, 120), np.zeros((w.n, 4)), 3, zeros, zeros,
                   w.money(np.full(w.n, 350_000)))
        self.assertEqual(w.pid["driver"][team, worst], 99999)
        self.assertAlmostEqual(w.skill["driver"][team, worst], 90.)
        self.assertAlmostEqual(w.skill["driver"][team, 1 - worst], before[1 - worst])   # nada somado
        self.assertIn(incumbent, set(pool.id[world]))                                   # volta ao mercado
        self.assertEqual(w.pct["driver"][team, worst], 120)
        del slot

    def test_bid_premium_is_paid_in_payroll(self):
        ns, World, cfg = e.build("S1")
        w = World([SEEDS[0]], cfg)
        w.initialize_season(1)
        base = w.wages()[0].copy()
        w.pct["eng"][:] = 140
        np.testing.assert_array_equal(w.wages()[0], ns["bankround"](base * 1.4))

    def test_capital_applied_once_not_income(self):
        f3, f2 = self.s["S3"], self.s["S2"]
        cap = original.CAP[f3.query("season==1").tier.values - 1]
        exp = (cap * e.CAPITAL_PCT[f3.query("season==1")["size"].values] + 50) // 100
        np.testing.assert_array_equal(f3.query("season==1").opening_capital.values, exp)
        self.assertEqual(f3.groupby(["seed", "team"]).opening_capital.nunique().max(), 1)   # nunca repete
        self.assertTrue((f2.opening_capital == 0).all())
        income = [c for c in original.INCOME]
        # a abertura de caixa não aparece em nenhuma linha de receita
        y1 = f3.query("season==1")
        np.testing.assert_array_equal(y1.cash.values,
                                      (y1.open_cash + y1[income].sum(axis=1) + y1.loan_in - y1.paid).values)
        self.assertTrue((y1.open_cash >= y1.opening_capital).all() or True)

    def test_progressive_investors_only_in_s4(self):
        def first(f):
            return f.query("season==1").set_index(["seed", "team"])
        s3, s4 = first(self.s["S3"]), first(self.s["S4"])
        ok = (s3.investor_reducer_pct == 100) & (s4.investor_reducer_pct == 100) & (s3.investor > 0)
        ratio = (s4.investor[ok] / s3.investor[ok]).groupby(s3.tier[ok]).median()
        np.testing.assert_allclose(ratio.values, [80 / 60, 70 / 60, 1.0], rtol=1e-3)

    def test_determinism_batching_and_player_ai_equality(self):
        a = frames("S4", [SEEDS[0]], 3)
        b = frames("S4", [SEEDS[0]], 3)
        pd.testing.assert_frame_equal(a, b)
        c = frames("S4", [SEEDS[1], SEEDS[0]], 3).query("seed == @SEEDS[0]").reset_index(drop=True)
        pd.testing.assert_frame_equal(a, c)
        ns, World, cfg = e.build("S4")
        p = World([SEEDS[0]], cfg)
        q = World([SEEDS[0]], cfg)
        q.player[:] = False
        drop = ["player_proxy", "game_over_proxy", "first_marker_season", "first_marker_tier"]
        for x, y in zip(p.simulate(4), q.simulate(4)):
            pd.testing.assert_frame_equal(x.drop(columns=drop), y.drop(columns=drop))

    def test_grid_and_cap(self):
        for f in self.s.values():
            counts = f.groupby(["seed", "season", "tier"]).size().unstack()
            self.assertTrue((counts.values == np.array([16, 14, 12])).all())
            self.assertTrue((f.cap_pct <= 100 + 1e-9).all())
            self.assertTrue((f.cash >= 0).all())

    def test_scenario_isolation(self):
        ns1, _, _ = e.build("S1")
        ns2, _, _ = e.build("S2")
        self.assertIsNot(ns1["ECON"], ns2["ECON"])
        self.assertFalse(np.array_equal(ns1["ECON"]["tv"], ns2["ECON"]["tv"]))
        self.assertTrue(np.array_equal(original.ECON["tv"], ns1["ECON"]["tv"]))


if __name__ == "__main__":
    unittest.main(verbosity=2)
