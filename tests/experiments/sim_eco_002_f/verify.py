"""Run the original verifier with F's TV schedule as its sole rule adaptation."""
import argparse
import sys

from run import ORIGINAL, TV, engine

parser = argparse.ArgumentParser(add_help=False)
parser.add_argument("--scenario", required=True, choices=("controle_indexado", "estrategia_f"))
scenario = parser.parse_known_args()[0].scenario
sys.modules["simulate"] = engine(scenario == "estrategia_f")
path = ORIGINAL / "verify_results.py"
code = path.read_text()
if scenario == "estrategia_f":
    original = "{1:200_000_000,2:600_000_000,3:1_600_000_000}"
    if code.count(original) != 1:
        raise ValueError("Tabela original de TV ausente ou ambígua")
    code = code.replace(original, repr(dict(enumerate(TV.tolist(), 1))))
exec(compile(code, str(path), "exec"), {"__name__": "__main__"})
