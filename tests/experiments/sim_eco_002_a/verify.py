"""Executa sem alterações o verificador independente de SIM-ECO-001 sobre os CSVs de SIM-ECO-002-A."""
import runpy
import sys

import eco002

eco002.sim.SCENARIOS.update({k: v for k, v in eco002.SCENARIOS.items() if k != "sim_eco_001"})
sys.argv = ["verify_results.py", "--results", "results", *sys.argv[1:]]
runpy.run_path(str(eco002.COMMON / "verify_results.py"), run_name="__main__")
