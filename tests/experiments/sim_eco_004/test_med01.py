import unittest

from med01 import reason


class Measurement(unittest.TestCase):
    def test_codes(self):
        criteria = {
            "kind": "normal",
            "valid": True,
            "days": 7,
            "duration": 6,
            "free": 1,
            "space": 1,
            "within": True,
            "materials": True,
            "cheapest": True,
        }
        for expected, overrides in [
            ("a", {"duration": 7.1}),
            ("b", {"free": 0}),
            ("c", {"within": False}),
            ("d", {"space": 0}),
            ("e", {"materials": False}),
            ("f", {"duration": 7}),
            ("g", {"cheapest": False}),
            ("g", {"valid": False}),
            ("g", {"kind": "emergencia"}),
            ("-", {"kind": "usada"}),
            ("-", {"kind": "fabrica"}),
        ]:
            with self.subTest(expected=expected, overrides=overrides):
                self.assertEqual(reason(**(criteria | overrides))[0], expected)

    def test_priority(self):
        self.assertEqual(
            reason("expresso", False, 3, 8, 0, 1, True, True, True),
            ("g", "sem_projeto"),
        )
        self.assertEqual(reason("expresso", True, 3, 8, 0, 1, True, True, True)[0], "a")
