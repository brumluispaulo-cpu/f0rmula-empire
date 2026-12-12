import unittest
from math import exp
from types import SimpleNamespace

from model import failure_hazard
from session_a0 import quote


class SessionTests(unittest.TestCase):
    def test_reference(self):
        hazard = failure_hazard(50, 30, 110, 3)
        self.assertAlmostEqual(1 - exp(-305 * hazard), 0.03)
        self.assertAlmostEqual(1 - exp(-190 * hazard), 1 - 0.97 ** (190 / 305))
        self.assertAlmostEqual(failure_hazard(50, 15, 110, 3), 2 * hazard)

    def test_external_bundle(self):
        t = SimpleNamespace(i=0, mult=1, cost=lambda usd: round(100 * usd))
        self.assertEqual(
            quote(t, ["motor", "chassi"]), 100 * (120000 + 90000 + 150000 + 120000)
        )
