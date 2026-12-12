"""Testes negativos dos verificadores, usando somente fixtures locais."""

import unittest
import tempfile
from pathlib import Path
from financial import project
from verify import verify


class Evidence(unittest.TestCase):
    def test_opening_and_credit(self):
        row = dict(
            seed="530001",
            arm="A0",
            year="1",
            id="0",
            profile="equilibrada",
            opening="700000000",
            income="120",
            loans="20",
            expenses="140000000",
            cash="560000120",
        )
        first = project(row)
        self.assertEqual(first["caixa_inicial"], 0)
        self.assertEqual(first["receitas_operacionais"], 100)
        self.assertEqual(first["aportes_capital"], 700000020)
        self.assertEqual(first["despesas"], 140000000)
        second = project(dict(row, year="2", opening="560000120", cash="420000240"))
        self.assertEqual(second["caixa_inicial"], first["caixa_final"])
        self.assertEqual(second["aportes_capital"], 20)

    def test_empty_replay_rejected(self):
        with tempfile.TemporaryDirectory() as tmp, self.assertRaises(AssertionError):
            verify(Path(tmp), Path(tmp))
