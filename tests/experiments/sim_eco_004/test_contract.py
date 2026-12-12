"""Oráculos locais independentes dos resultados longitudinais."""

import unittest
from collections import Counter
from copy import deepcopy
import math
import numpy as np
import model as m
from simulate import Team, initial, world
from engineering import Unit, finish
from people import Market, Person, stream


class Contract(unittest.TestCase):
    def test_D01(self):
        self.assertEqual(m.opening_cash("B", 0, 1), 700000000)
        self.assertEqual(m.first_year_cap("B", 0, 1), 2700000000)
        self.assertEqual(m.first_year_cap("B", 1, 1), 2500000000)

    def test_D02(self):
        r = np.random.default_rng(530001)
        self.assertEqual(
            Counter(m.age_distribution("B", r)),
            dict(enumerate([3, 1, 2, 1, 3, 2, 1, 2, 1])),
        )
        for c, offset, counts in [("S", 1, [3, 4, 7]), ("G", 6, [3, 4, 5])]:
            self.assertEqual(
                Counter((age - offset) // 5 for age in m.age_distribution(c, r)),
                dict(enumerate(counts)),
            )

    def test_D03(self):
        t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        self.assertEqual([len(c.units) for c in t.cars], [8, 8])
        self.assertEqual(len(t.finals), 7)
        self.assertGreater(t.investor, 0)

    def test_D04(self):
        self.assertEqual(
            [m.express_order(c, 2, 2) for c in "BSG"], [1030000, 2060000, 5150000]
        )

    def test_D05(self):
        self.assertEqual(
            [m.opening_cash(c, 3, 1) for c in "BSG"], [200000000, 600000000, 1600000000]
        )

    def test_D06(self):
        self.assertEqual(
            [
                m.reducer_pct(v, 10000, False, 700)
                for v in (2500, 2501, 5001, 10001, 15001, 20001)
            ],
            [100, 90, 75, 50, 25, 10],
        )
        self.assertEqual(m.reducer_pct(3200, 10000, True, 700), 100)

    def test_D07(self):
        self.assertEqual(m.opening_cash("B", 0, 15), 1058812807)
        self.assertEqual(m.first_year_cap("B", 0, 2), 2781000000)

    def test_D08(self):
        f = dict.fromkeys(m.FAC[:4], 1)
        self.assertEqual(
            m.opening_balance("B", 0, f, 1),
            dict(
                cash=560000000,
                day1_payment=140000000,
                facility_book_value=140000000,
                debt=0,
                stock_units=0,
            ),
        )
        f["garagem"] = 2
        b = m.opening_balance("B", 3, f, 1)
        self.assertEqual((b["cash"], b["facility_book_value"]), (200000000, 166250000))

    def test_D09(self):
        self.assertEqual(
            m.missing_components("B"),
            ["asa_dianteira", "asa_traseira", "assoalho", "sidepods", "cobertura"],
        )
        for c in "SG":
            self.assertEqual(
                m.missing_components(c), m.missing_components("B") + ["freios"]
            )

    def test_D10(self):
        for cat in "BSG":
            for j in range(100):
                car = m.opening_attributes(cat, stream(530001, 0, 20, j))
                dev = []
                for c, vals in car.items():
                    self.assertEqual(vals["condicao"], 100)
                    for k in ("confiabilidade", "complexidade", "durabilidade"):
                        self.assertEqual(vals[k], round(vals[k], 1))
                    for k in ("confiabilidade", "durabilidade"):
                        self.assertTrue(55 <= vals[k] <= 75)
                    self.assertTrue(40 <= vals["complexidade"] <= 60)
                    for a, d in m.CAT["componentes"][c].items():
                        f = d["faixas"][cat]
                        v = vals[a]
                        if d["unidade"] == "indice":
                            self.assertEqual(v, round(v, 1))
                        self.assertTrue(f["min"] <= v <= f["max"])
                        dev.append(
                            (v / f["ref"] - 1) * (1 if d["sentido"] == "+" else -1)
                        )
                self.assertLessEqual(abs(sum(dev) / len(dev)), 0.01500000000001)

    def test_D11(self):
        for c, low, age in [("B", 1, 8), ("S", 3, 15), ("G", 5, 20)]:
            for profile in m.PROFILES:
                levels = m.facility_increments(
                    profile, c, age, stream(530001, 0, 11, age)
                )
                self.assertEqual(sum(levels.values()), age)
                self.assertFalse(
                    any(
                        m.facility_increments(
                            profile, c, 0, stream(530001, 0, 11, age)
                        ).values()
                    )
                )
                for name in m.FAC[:4]:
                    levels[name] += low
                self.assertLessEqual(max(levels.values()), low + 2)
                self.assertLessEqual(levels["almoxarifado"], 5)
                if c == "B":
                    self.assertFalse(levels["centro_hibrido"])

    def test_D12(self):
        self.assertEqual([m.cancel_refund(i) for i in (1, 3, 5, 7)], [0, 2, 2, 4])

    def test_D13(self):
        p = Person(0, 0, stream(530001, 0, 30, 0))
        self.assertEqual(len(p.a), 10)
        self.assertTrue(all(0 <= p.a[k] <= p.p[k] <= 100 for k in p.a))

    def test_D14(self):
        self.assertEqual(
            m.market_top_up({"tecnico": 11, "piloto": 2}, {"tecnico": 1, "piloto": 4}),
            {"tecnico": 2, "piloto": 0},
        )
        people = [Person(i, 2, stream(530001, 1, 30, i)) for i in range(3000)]
        self.assertTrue(0.03 < sum(p.potential > 85 for p in people) / 3000 < 0.07)

    def test_D15(self):
        for role, prices in zip(
            m.ROLES,
            [
                (4, 10, 25),
                (5, 12, 30),
                (2.5, 6, 12),
                (2.5, 6, 12),
                (3, 7, 15),
                (2, 4, 8),
                (3, 8, 18),
            ],
        ):
            self.assertEqual(
                [m.salary_reference(role, x, 1) for x in (30, 60, 90)],
                [v * 100000 for v in prices],
            )
        self.assertEqual(m.salary_reference("piloto", 75, 1), 10500000)
        self.assertEqual(m.salary_reference("piloto_reserva", 90, 1), 14000000)
        self.assertEqual(m.market_value("tecnico", {"x": 50}, 23, 90), 60)

    def test_D16(self):
        self.assertAlmostEqual(
            m.offer_score(100, 100, 10, 2, 27, False, 0.05, 0.97), 0.97
        )
        self.assertAlmostEqual(m.offer_score(100, 100, 10, 2, 27, True), 0.76)
        self.assertTrue(m.accepts(0.8075, None))
        self.assertFalse(m.accepts(0.8074, None))
        self.assertTrue(m.accepts(1.1, 1))

    def test_D17(self):
        self.assertEqual(
            [
                m.retirement_prob("piloto", x, False, False)
                for x in (33, 34, 35, 40, 66)
            ][:3],
            [0, 0, 0.1],
        )
        self.assertAlmostEqual(m.retirement_prob("piloto", 40, True, True), 0.624)
        self.assertEqual(m.retirement_prob("piloto", 44, True, False), 1)
        self.assertEqual(m.retirement_prob("funcionario", 72, False, False), 1)

    def test_D18(self):
        f = dict.fromkeys(m.FAC, 5)
        self.assertEqual(
            list(m.initial_staff_counts("G", f).values()),
            [105, 2, 15, 30, 10, 10, 8, 3],
        )

    def test_D19(self):
        self.assertEqual(m.academy_transfer_fee(1500001), 2250002)

    def test_D20(self):
        self.assertEqual(m.fatigue_after_event([70, 15, 90], 50, "normal", 3), 57.5)
        self.assertEqual(m.fatigue_after_event([70, 15, 90], 20, "calor", 5), 100)

    def test_D21(self):
        self.assertAlmostEqual(m.inflation(15), 1.5125897248551118)
        self.assertEqual(m.opening_cash("G", 6, 2), 1648000000)

    def test_D22(self):
        for c in "BSG":
            for v in range(1, 1000):
                sign, slots, end = m.sponsor_schedule(c, v)
                self.assertEqual(sign + sum(slots) + end, v)
                self.assertEqual(len(slots), 48)
                self.assertEqual(slots, sorted(slots, reverse=True))
        sign, slots, end = m.sponsor_schedule("B", 270122114)
        self.assertEqual(m.sponsor_gp_payment(slots, 0, True, False), 2251018)
        self.assertEqual(m.sponsor_gp_payment(slots, 23, False, True), 2251017)
        self.assertEqual(m.sponsor_gp_payment(slots, 1, False, False), 0)
        self.assertEqual(m.sponsor_final(100, 6, 1), 125)
        self.assertEqual(m.sponsor_final(100, 1, 6), 0)

    def test_D23(self):
        self.assertEqual(m.knowledge_after_regulation(70), 64)
        self.assertEqual(
            [m.xp_needed(k) for k in (39, 40, 60, 80, 90)], [20, 40, 60, 100, 150]
        )
        a = m.CAT["componentes"]["asa_dianteira"]
        self.assertEqual(
            m.regulated_limits(a["pressao_alta_vel"], "G", 5, True), (30, 100)
        )
        self.assertAlmostEqual(m.regulated_limits(a["arrasto"], "G", 1, True)[0], 9.7)

    def test_D24(self):
        self.assertEqual(
            [m.investor_settlement(100, 1, k) for k in range(1, 11)],
            [0, -5, -10, -20, -30, -40, -50, -60, -65, -65],
        )
        self.assertEqual(m.investor_settlement(100, 12, 1), 25)

    def test_D25(self):
        self.assertAlmostEqual(m.test_margin(0.4, 100, 10, "tunel"), 0.05)
        self.assertAlmostEqual(m.test_margin(0.4, 50, 5, "pista"), 0.196)

    def test_D26_chain(self):
        t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        car = t.cars[0]
        old = deepcopy(car.units["motor"].d)
        finish(t, "motor", (0, ["potencia", "torque"], 0.7, "normal", 0.1, True, 0.45, ()))
        self.assertEqual(old, car.units["motor"].d)
        car.orders["motor"] = Unit(t, "motor", t.versions["motor"], 6, "fabrica")
        car.install(5)
        self.assertEqual(old, car.units["motor"].d)
        car.install(6)
        self.assertNotEqual(old, car.units["motor"].d)

    def test_D26_seed_guard(self):
        with self.assertRaises(ValueError):
            next(world(0, 0))
        self.assertEqual(list(initial(530001)), list(initial(530001)))

    def test_D27(self):
        self.assertEqual(
            [m.insolvency_phase(d) for d in (-1, 0, 29, 30, 119, 120)],
            ["normal", "alerta", "alerta", "restricao", "restricao", "insolvencia"],
        )
        self.assertEqual(
            [
                o["tipo"]
                for o in m.payment_order(
                    [
                        dict(tipo=k, vencimento=0, valor=100)
                        for k in ["multa", "parcela", "salario", "fornecedor"]
                    ]
                )
            ],
            ["salario", "fornecedor", "parcela", "multa"],
        )

    def test_D28(self):
        self.assertEqual(
            [m.profile_change("comercial", 0, 2, u) for u in (0.14, 0.15, 0.30)],
            ["inovadora", "agressiva", "comercial"],
        )
        self.assertEqual(m.profile_change("comercial", 2, 2, 0.1), "conservadora")

    def test_D29(self):
        self.assertAlmostEqual(m.theoretical_life(2500, 50, "B"), 2685)

    def test_D30(self):
        q = m.project_quality(0.5, 0.5, 0.5, "normal", 0.5)
        self.assertAlmostEqual(q, 0.53)
        self.assertEqual(m.project_gain(1, 50, 20, 60, "-"), 5)

    def test_D31(self):
        self.assertAlmostEqual(
            1 - math.exp(-305 * m.failure_hazard(50, 30, 110, 3)), 0.03
        )
        self.assertAlmostEqual(m.lap_delta(0, 0, 0, 0, 0, 0), 0.015)
        car = {
            c: {
                a: d["faixas"]["G"]["min"]
                if d["sentido"] == "-"
                else d["faixas"]["G"]["max"]
                for a, d in attrs.items()
            }
            for c, attrs in m.CAT["componentes"].items()
        }
        for score in m.capability_scores(car, m.CAT, "G").values():
            self.assertAlmostEqual(score, 100)

    def test_D32(self):
        wet = {"intermediario": 4, "chuva": 4}
        self.assertEqual(
            [
                m.tyre_purchase_valid(dict(macio=x, medio=2, duro=2), wet)
                for x in (2, 3, 6, 7)
            ],
            [False, True, True, False],
        )

    def test_D33(self):
        self.assertEqual(
            [m.incident_severity(x) for x in (0, 0.5, 0.8, 0.95)],
            ["leve", "moderado", "grave", "total"],
        )
