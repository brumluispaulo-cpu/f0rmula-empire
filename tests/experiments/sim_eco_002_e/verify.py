"""Executa o verificador independente de SIM-ECO-001 sobre os CSVs de SIM-ECO-002-E.

O verificador comum (`../sim_eco_001/verify_results.py`) é lido sem edição no disco.
Ele confere a TV contra os valores literais do catálogo (2/6/16 mi). Na estratégia E a
TV sobe 50%, então a única mudança, feita em memória e exigida uma vez, é a
referência de TV do braço `eco_002_e` (3/9/24 mi). Os braços de controle usam a
referência original. Todas as demais verificações ficam idênticas.
"""
from pathlib import Path
import os
import sys

import eco002e

HERE = Path(__file__).resolve().parent
os.chdir(HERE)  # o verificador comum lê plan.tsv relativo ao diretório corrente
eco002e.sim.SCENARIOS.update(eco002e.SCENARIOS)

OLD = "tv_ref=data.tier.map({1:200_000_000,2:600_000_000,3:1_600_000_000})"
NEW = ("tv_ref=data.tier.map(TV_REF.get(scenario,{1:200_000_000,2:600_000_000,3:1_600_000_000}))")
source = (eco002e.COMMON / "verify_results.py").read_text()
assert source.count(OLD) == 1, "referência de TV do verificador comum mudou"
source = source.replace(OLD, NEW)
TV_REF = {"eco_002_e": {1: 300_000_000, 2: 900_000_000, 3: 2_400_000_000}}
sys.argv = ["verify_results.py", "--results", "results", *sys.argv[1:]]
exec(compile(source, str(eco002e.COMMON / "verify_results.py"), "exec"),
     {"__name__": "__main__", "TV_REF": TV_REF})
