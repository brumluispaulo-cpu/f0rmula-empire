"""Testes dirigidos da SIM-ECO-002-D. Executar desta pasta: python -m unittest -v test_eco002d"""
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

import simulate_d as sd
from simulate_d import common, core

HERE = Path(__file__).resolve().parent
SEED = 530001
PUBLISHED = HERE.parent / "sim_eco_001" / "results" / "raw" / "receita_indexada.csv.gz"
PINNED_SIMULATOR_SHA256 = "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5"


def run(module, cfg, seeds, years):
    return pd.concat(module.World(list(seeds), cfg).simulate(years), ignore_index=True)


class CategoryTables(unittest.TestCase):
    """Validação das tabelas econômicas por categoria (unidades humanas → unidades do simulador)."""

    def test_human_tables(self):
        np.testing.assert_array_equal(sd.REDUCTION_PCT, [20, 30, 40])
        np.testing.assert_array_equal(sd.INVESTORS_MUSD, [[8, 12, 16, 20, 24], [21, 31.5, 42, 52.5, 63],
                                                          [48, 72, 96, 120, 144]])
        np.testing.assert_array_equal(sd.MARKETING_PCT[:, [0, 4]], [[5, 30], [7.5, 30], [10, 30]])
        np.testing.assert_array_equal(sd.LOGISTICS_PCT[:, [0, 4]], [[3, 7], [4, 8], [4.5, 8.5]])
        np.testing.assert_array_equal(sd.FUEL_PCT[:, [0, 4]], [[1, 3], [1.25, 4], [1.5, 5]])
        for table in (sd.MARKETING_PCT, sd.LOGISTICS_PCT, sd.FUEL_PCT):  # degraus iguais por categoria
            steps = np.diff(table, axis=1)
            np.testing.assert_allclose(steps, steps[:, :1].repeat(4, axis=1))

    def test_investor_values_are_base_times_reduction(self):
        expected = (sd.INVESTORS_MUSD * 100_000_000).round().astype(np.int64).T
        np.testing.assert_array_equal(core.ratio(common.BASE, sd.INVESTOR_KEEP[None, :]), expected)
        # Gold coincide com o corte comum de 60%.
        np.testing.assert_array_equal(core.ratio(common.BASE[:, 2], 60), expected[:, 2])

    def test_simulator_units(self):
        np.testing.assert_array_equal(core.INVESTOR_KEEP, [80, 70, 60])
        np.testing.assert_array_equal(core.LOGISTICS, sd.LOGISTICS_PCT * 10)
        np.testing.assert_array_equal(core.FUEL, sd.FUEL_PCT * 10)
        np.testing.assert_array_equal(core.MARK, sd.MARKETING_PCT)
        np.testing.assert_array_equal(core.LOGISTICS[2], common.LOGISTICS)   # Gold = logística original
        np.testing.assert_array_equal(core.MARK[2], common.MARK)             # Gold = marketing original
        for name in ("ECON", "BASE", "SP_GP", "SP_END", "TYRE", "CAP"):        # demais tabelas idênticas
            a, b = getattr(core, name), getattr(common, name)
            if isinstance(a, dict):
                for k in a:
                    np.testing.assert_array_equal(a[k], b[k])
            else:
                np.testing.assert_array_equal(a, b)


class CategoryCharges(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.d = run(core, sd.TREATED, [SEED, SEED + 1], 4)
        cls.k = run(common, sd.CONTROL, [SEED, SEED + 1], 4)

    def test_charges_follow_category_tables(self):
        f = self.d
        t = f.tier.to_numpy() - 1
        for item, level, table, div in (("logistics", "logistics_company", core.LOGISTICS, 24000),
                                        ("fuel", "fuel_company", core.FUEL, 24000),
                                        ("marketing", "marketing_level", core.MARK, 2400)):
            unit = np.floor(f.cap * table[t, f[level].to_numpy() - 1] / div + .5)
            np.testing.assert_array_equal(f[item], 24 * unit, err_msg=item)

    def test_investors_first_season(self):
        d, k = self.d[self.d.season == 1], self.k[self.k.season == 1]
        keep = sd.INVESTOR_KEEP[d.tier.to_numpy() - 1]
        # Mesmo perfil, mesmo redutor: o valor só muda pela porcentagem mantida da basd.
        np.testing.assert_array_equal(d.investor_reducer_pct.to_numpy(), k.investor_reducer_pct.to_numpy())
        gold = d.tier.to_numpy() == 3
        np.testing.assert_array_equal(d.investor.to_numpy()[gold], k.investor.to_numpy()[gold])
        lower = ~gold & (k.investor.to_numpy() > 0)
        self.assertTrue((d.investor.to_numpy()[lower] > k.investor.to_numpy()[lower]).all())
        ratio_ = d.investor.to_numpy()[lower] / k.investor.to_numpy()[lower]
        np.testing.assert_allclose(ratio_, keep[lower] / 60, rtol=2e-3)

    def test_initial_conditions_unchanged(self):
        d, k = self.d[self.d.season == 1], self.k[self.k.season == 1]
        for col in ("seed", "team", "tier", "size", "policy", "starting_tier", "open_cash",
                    "logistics_company", "fuel_company", "marketing_level", "cap"):
            np.testing.assert_array_equal(d[col].to_numpy(), k[col].to_numpy(), err_msg=col)

    def test_conservation_cap_and_cash(self):
        f = self.d
        np.testing.assert_array_equal(f.cash, f.open_cash + f[list(core.INCOME)].sum(axis=1) + f.loan_in - f.paid)
        np.testing.assert_array_equal(f.profit, f[list(core.INCOME)].sum(axis=1)
                                      - f[list(core.IN_CAP + core.OUT_CAP)].sum(axis=1))
        np.testing.assert_array_equal(f.expense_in, f[list(core.IN_CAP)].sum(axis=1))
        self.assertTrue((f.expense_in <= f.cap).all())
        self.assertTrue((f.cash >= 0).all())
        self.assertIn("marketing", core.OUT_CAP)
        self.assertIn("logistics", core.IN_CAP)
        self.assertIn("fuel", core.IN_CAP)

    def test_public_revenue_unchanged_rules(self):
        f = self.d
        tv = f.tier.map({1: 200_000_000, 2: 600_000_000, 3: 1_600_000_000})
        np.testing.assert_array_equal(f.tv, np.floor(tv * f.cpi + .5))


class Isolation(unittest.TestCase):
    def test_common_file_untouched_and_only_four_lines_edited(self):
        source = (HERE.parent / "sim_eco_001" / "simulate.py").read_bytes()
        self.assertEqual(hashlib.sha256(source).hexdigest(), PINNED_SIMULATOR_SHA256)
        original = source.decode().splitlines()
        edited = sd.transformed_source(sd.D_EDITS).splitlines()
        changed = [l for l in difflib.unified_diff(original, edited, lineterm="", n=0)
                   if l[:1] in "+-" and not l.startswith(("+++", "---"))]
        self.assertEqual(len(changed), 8)  # 4 linhas removidas e 4 inseridas

    def test_identity_core_reproduces_original(self):
        ident = sd.identity_tables(sd.load_core(sd.D_EDITS, "simulate_identity", tables=False))
        a = run(common, sd.CONTROL, [SEED], 3)
        b = run(ident, ident.Config(**sd.CONTROL.__dict__), [SEED], 3)
        pd.testing.assert_frame_equal(a, b)

    def test_control_module_untouched(self):
        np.testing.assert_array_equal(common.LOGISTICS, [45, 55, 65, 75, 85])
        np.testing.assert_array_equal(common.FUEL, [15, 22.5, 30, 40, 50])
        np.testing.assert_array_equal(common.MARK, [10, 15, 20, 25, 30])
        self.assertFalse(hasattr(common, "INVESTOR_KEEP"))
        self.assertIsNot(core, common)


class Determinism(unittest.TestCase):
    def test_control_reproduces_published_sim_eco_001_data(self):
        if not PUBLISHED.exists():
            self.skipTest("dados brutos da SIM-ECO-001 ausentes")
        mine = run(common, sd.CONTROL, [SEED, SEED + 1], 2)
        published = pd.read_csv(PUBLISHED, nrows=16 * 42 * 2, low_memory=False)
        published = published[published.seed <= SEED + 1].reset_index(drop=True)
        text = io.StringIO()
        mine.to_csv(text, index=False)
        pd.testing.assert_frame_equal(pd.read_csv(io.StringIO(text.getvalue()), low_memory=False), published)

    def test_treatment_replay_and_batching(self):
        a = run(core, sd.TREATED, [SEED], 3)
        pd.testing.assert_frame_equal(a, run(core, sd.TREATED, [SEED], 3))
        c = run(core, sd.TREATED, [SEED + 1, SEED], 3)
        pd.testing.assert_frame_equal(a, c[c.seed == SEED].reset_index(drop=True))

    def test_player_and_ai_same_rules(self):
        a = core.World([SEED], sd.TREATED)
        b = core.World([SEED], sd.TREATED)
        b.player[:] = False
        for player, ai in zip(a.simulate(4), b.simulate(4)):
            pd.testing.assert_frame_equal(player.drop(columns=["player_proxy", "game_over_proxy"]),
                                          ai.drop(columns=["player_proxy", "game_over_proxy"]))


def load_common_suite():
    """Os 14 testes da SIM-ECO-001, reexecutados contra o núcleo da 002-D com a configuração tratada."""
    saved = sys.modules.get("simulate")
    sys.modules["simulate"] = core
    try:
        module = importlib.import_module("test_simulate")
        module = importlib.reload(module) if module.World is not core.World else module
    finally:
        sys.modules["simulate"] = saved
    module.MAIN = sd.TREATED
    module.OLD = core.Config(**{f: getattr(common.OLD, f) for f in common.OLD.__dataclass_fields__})

    class CommonUnderD(module.EconomyTests):
        pass

    return CommonUnderD


CommonUnderD = load_common_suite()
CommonUnderD.__qualname__ = "CommonUnderD"

if __name__ == "__main__":
    unittest.main(verbosity=2)
