import unittest
from copy import deepcopy
import numpy as np
import model as m
from engineering import opening, finish, service
from simulate import Team, Market
from projects import test_effect as apply_test, test_plan as schedule, limits
from race import DAYS
import prevention as pv


class Projects(unittest.TestCase):
    def setUp(self):
        t = self.t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        t.plan(0)

    def test_D53(self):
        t = self.t
        self.assertTrue(m.current_version(vars(t), "motor"))
        self.assertFalse(m.current_version(vars(t), "asa_dianteira"))
        service(t, 0, DAYS[0])
        for car in t.cars:
            car.install(DAYS[0])
        self.assertTrue(m.current_version(vars(t), "asa_dianteira"))
        t.cars[0].units["freios"].hp = 0.01
        pv.prepare(t, 0, DAYS, DAYS[0] - 4)
        self.assertEqual(t.actions[0][3], "fabrica")

    def test_D54(self):
        t = self.t
        old = deepcopy(t.versions)
        t.year = 6
        opening(t)
        for c, v in old.items():
            if not v:
                continue
            new = t.versions[c]
            self.assertEqual(t.design[c], "adaptado")
            self.assertEqual(new, t.estimates[c])
            self.assertAlmostEqual(
                m.performance(new, limits("B", 1, c)),
                m.performance(v, limits("B", 0, c)) / 2,
            )
            self.assertEqual(new["confiabilidade"], round(0.6 * v["confiabilidade"], 1))
            for k in ["durabilidade", "complexidade"]:
                self.assertEqual(new[k], v[k])
        self.assertFalse(t.cars[0].units)

    def test_both_directions(self):
        d = {
            "a": {"min": 10, "max": 110, "sentido": "+"},
            "b": {"min": 10, "max": 110, "sentido": "-"},
        }
        r = m.adapted_version(dict(a=110, b=10, confiabilidade=100), d, d)
        self.assertEqual((r["a"], r["b"], r["confiabilidade"]), (60, 60, 60))

    def test_D55(self):
        for cat, mult in zip("BSG", [1, 3, 8]):
            for kind, scope, owner, usd in [
                ("sc", "projeto", "proprio", 10000),
                ("sc", "carro", "externo", 25000),
                ("tunel", "carro", "proprio", 20000),
                ("tunel", "carro", "externo", 50000),
                ("pista", "carro", "proprio", 40000),
            ]:
                self.assertEqual(
                    m.test_cost(kind, scope, owner, cat, 2), usd * 103 * mult
                )
        with self.assertRaises(ValueError):
            m.test_cost("tunel", "projeto", "externo", "B", 1)

    def test_scopes(self):
        t = self.t
        before = deepcopy(t.versions)
        apply_test(t, "motor", "sc", "projeto", 50, 1)
        self.assertEqual(t.audit["testado_freios"], 0)
        apply_test(t, "motor", "sc", "carro", 50, 1)
        self.assertEqual(t.audit["testado_freios"], 1)
        apply_test(t, "asa_dianteira", "tunel", "carro", 50, 1)
        self.assertEqual(t.audit["testado_freios"], 1)
        apply_test(t, "asa_dianteira", "pista", "carro", 50, 0)
        self.assertEqual(before, t.versions)
        t.cash = t.cap = 10**12
        _, fee = schedule(t, "asa_dianteira", 1, 5, 50, 10**10)
        self.assertEqual(fee, t.audit["D_testes"])
        self.assertGreater(fee, 0)

    def test_D56(self):
        t = self.t
        n = len(t.versions)
        old = deepcopy(t.cars[0].units["motor"].d)
        finish(t, "motor", (25, ["potencia"], 0.8, "normal", 0.1, 2, 0.45, ()))
        self.assertEqual(t.projects, 1)
        self.assertEqual(len(t.versions), n)
        self.assertEqual(t.audit["revisoes"], 2)
        self.assertGreaterEqual(t.audit["ganho_revisao"], 0)
        self.assertEqual(old, t.cars[0].units["motor"].d)

    def test_offer_rng(self):
        for cat in "BSG":
            a, b = np.random.default_rng(94), np.random.default_rng(94)
            for _ in range(10):
                for c in m._opening_layout(cat)[0]:
                    self.assertEqual(
                        m.opening_attributes(cat, a)[c], m.offer_attributes(cat, c, b)
                    )
            self.assertEqual(a.random(), b.random())
