"""Testes dirigidos da SIM-ECO-002-E. Executar desta pasta: python -m unittest -v test_eco002e"""
from fractions import Fraction
import difflib
import hashlib
import importlib
import io
import sys
import unittest
from pathlib import Path

import numpy as np
import pandas as pd

import simulate_e as se
from simulate_e import common, core

HERE = Path(__file__).resolve().parent
SEED = 530001
PUBLISHED = HERE.parent / "sim_eco_001" / "results" / "raw" / "receita_indexada.csv.gz"
PINNED_SIMULATOR_SHA256 = "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5"


def run(module, cfg, seeds, years):
    return pd.concat(module.World(list(seeds), cfg).simulate(years), ignore_index=True)


class SponsorSplit(unittest.TestCase):
    """Verificação matemática da divisão contratual antes das reduções por desempenho."""

    def test_split_fractions_are_exact(self):
        self.assertEqual(sum(se.E_SPLIT.values()), 100)
        self.assertEqual(se.E_SPLIT, {"sign": 40, "gp": 45, "end": 15})
        gp_full = Fraction(se.GPS * se.GP_WEIGHT, se.gp_divisor(45))  # 24 GPs, fator SP_GP[0] = 100%
        self.assertEqual(gp_full, Fraction(45, 100))
        self.assertEqual(Fraction(se.GPS * se.GP_WEIGHT, 24_000), Fraction(60, 100))  # original
        end_full = Fraction(int(core.SP_END[5]) * 15, 10_000)  # posição = meta: fator 100%
        self.assertEqual(end_full, Fraction(15, 100))
        np.testing.assert_array_equal(core.SP_GP, common.SP_GP)
        np.testing.assert_array_equal(core.SP_END, common.SP_END)

    def test_full_performance_pays_the_whole_contract(self):
        rng = np.random.default_rng(1)
        v = rng.integers(1, 5_000_000_000, 100_000)
        sign = core.ratio(v, 40)
        gp = core.ratio(v, se.GPS * se.GP_WEIGHT, se.gp_divisor(45))
        end = core.ratio(v, int(core.SP_END[5]) * 15, 10_000)
        self.assertTrue((np.abs(sign - v * 0.40) <= .5).all())
        self.assertTrue((np.abs(gp - v * 0.45) <= .5).all())
        self.assertTrue((np.abs(end - v * 0.15) <= .5).all())
        self.assertTrue((np.abs(sign + gp + end - v) <= 1).all())

    def test_split_inside_the_simulation(self):
        world = core.World([SEED, SEED + 1], se.TREATED)
        frame = next(world.simulate(1))
        base = world.season_sponsor_base
        np.testing.assert_array_equal(frame.sponsor_sign, core.ratio(base, 40).sum(axis=1))
        gp_cap = core.ratio(base, 45).sum(axis=1) + 7
        self.assertTrue((frame.sponsor_gp <= gp_cap).all())
        end_cap = core.ratio(base, 15 * 125, 10_000).sum(axis=1) + 7
        self.assertTrue((frame.sponsor_end <= end_cap).all())
        self.assertTrue((frame.sponsor_gp > 0).any() and (frame.sponsor_end > 0).any())

    def test_contract_totals_unchanged(self):
        a = common.World([SEED, SEED + 1], se.CONTROL)
        b = core.World([SEED, SEED + 1], se.TREATED)
        next(a.simulate(1))
        next(b.simulate(1))
        np.testing.assert_array_equal(a.season_sponsor_base, b.season_sponsor_base)
        np.testing.assert_array_equal(a.sp_target, b.sp_target)
        np.testing.assert_array_equal(a.sp_years, b.sp_years)


class PublicRevenueAndPrices(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.e = run(core, se.TREATED, [SEED, SEED + 1], 3)
        cls.k = run(common, se.CONTROL, [SEED, SEED + 1], 3)

    def test_tables(self):
        np.testing.assert_array_equal(core.ECON["tv"], [300_000_000, 900_000_000, 2_400_000_000])
        np.testing.assert_array_equal(core.ECON["champion"] * 4, common.ECON["champion"] * 5)
        np.testing.assert_array_equal(core.ECON["last"] * 4, common.ECON["last"] * 5)
        np.testing.assert_array_equal(core.ECON["race"], common.ECON["race"])
        np.testing.assert_array_equal(core.MARK, [5, 10, 15, 20, 25])
        np.testing.assert_array_equal(core.LOGISTICS, common.LOGISTICS)
        np.testing.assert_array_equal(core.FUEL, common.FUEL)
        np.testing.assert_array_equal(core.BASE, common.BASE)
        np.testing.assert_array_equal(common.ECON["tv"], [200_000_000, 600_000_000, 1_600_000_000])
        np.testing.assert_array_equal(common.MARK, [10, 15, 20, 25, 30])

    def test_tv_indexed_and_fifty_percent_higher(self):
        f = self.e
        tv = f.tier.map({1: 300_000_000, 2: 900_000_000, 3: 2_400_000_000})
        np.testing.assert_array_equal(f.tv, np.floor(tv * f.cpi + .5))

    def test_constructor_prize_formula(self):
        f = self.e
        g = {1: 16, 2: 14, 3: 12}
        champ, last = core.ECON["champion"], core.ECON["last"]
        t = f.tier - 1
        n = f.tier.map(g)
        base = last[t] + (((champ[t] - last[t]) * (n - f.position)) + (n - 1) // 2) // (n - 1)
        np.testing.assert_array_equal(f.constructor, np.floor(base * f.cpi + .5))

    def test_marketing_charge_and_unchanged_operations(self):
        f = self.e
        pct = np.array([5, 10, 15, 20, 25])[f.marketing_level - 1]
        np.testing.assert_array_equal(f.marketing, 24 * np.floor(f.cap * pct / 100 / 24 + .5))
        for item, level, table in (("logistics", "logistics_company", common.LOGISTICS),
                                   ("fuel", "fuel_company", common.FUEL)):
            np.testing.assert_array_equal(f[item], 24 * np.floor(f.cap * table[f[level] - 1] / 24000 + .5))

    def test_investors_and_initial_conditions_unchanged(self):
        e, k = self.e[self.e.season == 1], self.k[self.k.season == 1]
        for col in ("seed", "team", "tier", "size", "policy", "starting_tier", "open_cash", "investor",
                    "investor_reducer_pct", "logistics_company", "fuel_company", "marketing_level"):
            np.testing.assert_array_equal(e[col].to_numpy(), k[col].to_numpy(), err_msg=col)

    def test_conservation_cap_and_cash(self):
        f = self.e
        np.testing.assert_array_equal(f.cash, f.open_cash + f[list(core.INCOME)].sum(axis=1) + f.loan_in - f.paid)
        np.testing.assert_array_equal(f.profit, f[list(core.INCOME)].sum(axis=1)
                                      - f[list(core.IN_CAP + core.OUT_CAP)].sum(axis=1))
        np.testing.assert_array_equal(f.expense_in, f[list(core.IN_CAP)].sum(axis=1))
        self.assertTrue((f.expense_in <= f.cap).all())
        self.assertTrue((f.cash >= 0).all())
        self.assertIn("marketing", core.OUT_CAP)


class Isolation(unittest.TestCase):
    def test_common_file_untouched_and_only_four_lines_edited(self):
        source = (HERE.parent / "sim_eco_001" / "simulate.py").read_bytes()
        self.assertEqual(hashlib.sha256(source).hexdigest(), PINNED_SIMULATOR_SHA256)
        original = source.decode().splitlines()
        edited = se.transformed_source(se.SPONSOR_EDITS).splitlines()
        changed = [l for l in difflib.unified_diff(original, edited, lineterm="", n=0)
                   if l[:1] in "+-" and not l.startswith(("+++", "---"))]
        self.assertEqual(len(changed), 8)  # 4 linhas removidas e 4 inseridas

    def test_identity_core_reproduces_original(self):
        ident = se.load_core([], "simulate_identity")
        a = run(common, se.CONTROL, [SEED], 3)
        b = run(ident, ident.Config(**se.CONTROL.__dict__), [SEED], 3)
        pd.testing.assert_frame_equal(a, b)

    def test_control_module_untouched(self):
        np.testing.assert_array_equal(common.ECON["tv"], se.REFERENCE["tv"])
        np.testing.assert_array_equal(common.MARK, se.REFERENCE["MARK"])
        self.assertIsNot(core, common)


class Determinism(unittest.TestCase):
    def test_control_reproduces_published_sim_eco_001_data(self):
        if not PUBLISHED.exists():
            self.skipTest("dados brutos da SIM-ECO-001 ausentes")
        mine = run(common, se.CONTROL, [SEED, SEED + 1], 2)
        published = pd.read_csv(PUBLISHED, nrows=16 * 42 * 2, low_memory=False)
        published = published[published.seed <= SEED + 1].reset_index(drop=True)
        text = io.StringIO()
        mine.to_csv(text, index=False)
        pd.testing.assert_frame_equal(pd.read_csv(io.StringIO(text.getvalue()), low_memory=False), published)

    def test_treatment_replay_and_batching(self):
        a = run(core, se.TREATED, [SEED], 3)
        pd.testing.assert_frame_equal(a, run(core, se.TREATED, [SEED], 3))
        c = run(core, se.TREATED, [SEED + 1, SEED], 3)
        pd.testing.assert_frame_equal(a, c[c.seed == SEED].reset_index(drop=True))

    def test_player_and_ai_same_rules(self):
        a = core.World([SEED], se.TREATED)
        b = core.World([SEED], se.TREATED)
        b.player[:] = False
        for player, ai in zip(a.simulate(4), b.simulate(4)):
            pd.testing.assert_frame_equal(player.drop(columns=["player_proxy", "game_over_proxy"]),
                                          ai.drop(columns=["player_proxy", "game_over_proxy"]))


def load_common_suite():
    """Os 14 testes da SIM-ECO-001, reexecutados contra o núcleo da 002-E com a configuração tratada."""
    saved = sys.modules.get("simulate")
    sys.modules["simulate"] = core
    try:
        module = importlib.import_module("test_simulate")
        module = importlib.reload(module) if module.World is not core.World else module
    finally:
        sys.modules["simulate"] = saved
    module.MAIN = se.TREATED
    module.OLD = core.Config(**{f: getattr(common.OLD, f) for f in common.OLD.__dataclass_fields__})

    class CommonUnderE(module.EconomyTests):
        pass

    return CommonUnderE


CommonUnderE = load_common_suite()
CommonUnderE.__qualname__ = "CommonUnderE"

if __name__ == "__main__":
    unittest.main(verbosity=2)
