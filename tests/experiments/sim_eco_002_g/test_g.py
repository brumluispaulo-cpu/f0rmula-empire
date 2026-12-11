import unittest

import numpy as np
import pandas as pd

from run_g import CAPITAL, FUEL, LOGISTICS, MARKETING, TV, World, sim


class TreatmentTest(unittest.TestCase):
    def test_four_arms(self):
        for name in ("controle_indexado", "G1", "G2", "G3"):
            with self.subTest(name=name):
                world = World([530001], name)
                generator = world.simulate(2)
                first = next(generator)
                second = next(generator)
                capital = sim.ratio(sim.CAP[first.tier.to_numpy()-1], CAPITAL[first["size"].to_numpy()])
                expected = capital if name in {"G1", "G3"} else capital * 0
                np.testing.assert_array_equal(first.open_cash, expected)
                np.testing.assert_array_equal(first.opening_endowment, expected)
                np.testing.assert_array_equal(first.experimental_opening_equity, expected)
                np.testing.assert_array_equal(second.open_cash, first.cash)
                self.assertTrue(second.opening_endowment.eq(0).all())
                np.testing.assert_array_equal(
                    first.income, first[list(sim.INCOME)].sum(axis=1))
                np.testing.assert_array_equal(first.investor_reducer_pct,
                                              sim.reducer(expected, first.cap.to_numpy()))
                tv = TV if name in {"G2", "G3"} else sim.ECON["tv"]
                for data in (first, second):
                    np.testing.assert_array_equal(data.tv, sim.bankround(tv[data.tier-1]*data.cpi))
                    self.assertTrue((data.expense_in <= data.cap).all())
        self.assertIn("marketing", sim.OUT_CAP)
        self.assertIn("logistics", sim.IN_CAP)
        self.assertIn("fuel", sim.IN_CAP)

    def test_gp_prices(self):
        for name in ("G2", "G3"):
            world = World([530001], name)
            world.initialize_season(1)
            for rates, levels, actual in (
                (MARKETING, world.mark, world.gp_market),
                (LOGISTICS, world.log, world.gp_log),
                (FUEL, world.fuel, world.gp_fuel),
            ):
                np.testing.assert_array_equal(actual, sim.bankround(
                    sim.CAP[world.tier] * rates[world.tier, levels] / 2400))

    def test_control_identical(self):
        reference = sim.World([530001], sim.SCENARIOS["receita_indexada"])
        candidate = World([530001], "controle_indexado")
        for actual, expected in zip(candidate.simulate(3), reference.simulate(3), strict=True):
            pd.testing.assert_frame_equal(actual[expected.columns], expected, check_exact=True)

    def test_player_proxy_uses_same_rules(self):
        for name in ("G1", "G2", "G3"):
            world = World([530001], name)
            alternate = World([530001], name)
            alternate.player[:] = False
            first = next(world.simulate(1))
            other = next(alternate.simulate(1))
            ignored = ["player_proxy", "game_over_proxy"]
            pd.testing.assert_frame_equal(first.drop(columns=ignored), other.drop(columns=ignored),
                                          check_exact=True)


if __name__ == "__main__":
    unittest.main()
