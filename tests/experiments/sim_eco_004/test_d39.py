import unittest
from fractions import Fraction
import model as m
from race import DAYS, transport
from simulate import Team, Market


class Transport(unittest.TestCase):
    def test_table(self):
        for i, c in enumerate("BSG"):
            cap = (25, 75, 200)[i] * m.M
            prices = []
            for n in range(5):
                company = f"E{n + 1}"
                prices.append(m.logistics_cost(c, company, cap, 1))
                for y in (1, 2, 100):
                    reference = Fraction(
                        cap * ((3, 4, Fraction(9, 2))[i] + n), 2400
                    ) * Fraction(103, 100) ** (y - 1)
                    self.assertEqual(
                        m.logistics_cost(c, company, cap, y), round(reference)
                    )
                self.assertEqual(
                    m.logistics_capacity(company, c),
                    dict(
                        extras=10 + n * 5,
                        engenheiros=6 + n * 2,
                        mecanicos=12 + 4 * i + n * 2,
                    ),
                )
            self.assertTrue(all(x < y for x, y in zip(prices, prices[1:])))
        self.assertEqual(m.logistics_cost("B", "E2", 25 * m.M, 1), 4166667)

    def test_thresholds(self):
        state = dict(
            category="B",
            year=1,
            normal_cap_cents=25 * m.M,
            cash=10 * m.M,
            flows=[(9, 10 * m.M), (10, m.M)],
            buffer=100,
        )
        for qty, choice in zip(
            (0, 10, 11, 15, 16, 20, 21, 25, 26, 30, 31), "11223344555"
        ):
            self.assertEqual(
                m.choose_logistics(dict(state, extras=qty), 10), "E" + choice
            )
        state.update(extras=21, cash=m.M + 100 + 3125000)
        self.assertEqual(m.choose_logistics(state, 10), "E1")
        state["cash"] += 1
        self.assertEqual(m.choose_logistics(state, 10), "E4")
        self.assertEqual(m.choose_logistics(state, 9), "E1")
        self.assertEqual(m.choose_logistics(dict(state, human=True), 9), "E4")

    def test_essential_and_optional(self):
        t = Team(530001, 0, 0, "B", 0, 5, 12)
        Market(t.seed, [t])
        t.begin(1)
        t.plan(0)
        self.assertEqual(t.gp_cost - t.fuel - 2 * t.tyre_price, 3125000)
        baseline = t.forecast(0, 0)
        t.spares.extend([None] * 30)
        self.assertEqual(t.forecast(0, 0), baseline)
        t.cash = 3125000
        self.assertTrue(transport(t, 0, DAYS[0], True))
        self.assertEqual(t.cash, 0)
        t.cash = 100 * m.M
        self.assertTrue(transport(t, 1, DAYS[1], True))
        self.assertEqual(t.logistics, 7291667)
        self.assertFalse(transport(t, 2, DAYS[2], False))
