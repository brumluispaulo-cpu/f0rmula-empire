"""SIM-ECO-002-A: recuperação de receitas.

Envoltório do simulador comum de SIM-ECO-001 (PR #87, commit 1a751df). O simulador
comum não é editado: as variantes deste experimento substituem, no processo,
apenas as tabelas citadas abaixo e reaproveitam todo o restante.

Cenários
- sim_eco_001: referência original, idêntica a `simulate.py principal`.
- protocolo: protocolo comum SIM-ECO-002 sem a estratégia (controle). TV e prêmios
  indexados a 3% ao ano e cinco níveis de combustível distribuídos linearmente
  entre 1,5% e 5% do teto. Investidores mantêm 60% do catálogo.
- eco_002_a: protocolo comum + investidores a 80% do catálogo (redução de 20%):
  Bronze 8/12/16/20/24 mi, Silver x3, Gold x8. Marketing 10-30% e logística
  4,5-8,5% já são lineares no simulador comum e ficam inalterados.
"""
from dataclasses import replace
from pathlib import Path
import argparse
import gzip
import sys

import numpy as np

COMMON = Path(__file__).resolve().parent.parent / "sim_eco_001"
sys.path.insert(0, str(COMMON))
import simulate as sim  # noqa: E402

ORIGINAL_BASE = sim.BASE.copy()
ORIGINAL_FUEL = sim.FUEL.copy()
ORIGINAL_MARK = sim.MARK.copy()
ORIGINAL_LOGISTICS = sim.LOGISTICS.copy()

def linear(low, high):
    """Five levels, linearly spaced, in tenths of a percent of the annual cap (x10)."""
    return np.linspace(low * 10, high * 10, 5)

FUEL_LINEAR = linear(1.5, 5.0)          # 15, 23.75, 32.5, 41.25, 50
MARK_LINEAR = linear(10, 30) / 10       # 10, 15, 20, 25, 30 (unidade original: %)
LOGISTICS_LINEAR = linear(4.5, 8.5)     # 45, 55, 65, 75, 85
INVESTOR_PCT = 80

PROTOCOL = replace(sim.MAIN, indexed_public=True)
# Com cut=False o simulador usa BASE integral; BASE é trocada por 80% do catálogo.
STRATEGY = replace(PROTOCOL, cut=False)
SCENARIOS = {"sim_eco_001": sim.MAIN, "protocolo": PROTOCOL, "eco_002_a": STRATEGY}

def apply(scenario):
    """Install the tables of a scenario in the common simulator module."""
    sim.BASE = ORIGINAL_BASE.copy()
    sim.FUEL = ORIGINAL_FUEL.copy()
    sim.MARK = ORIGINAL_MARK.copy()
    sim.LOGISTICS = ORIGINAL_LOGISTICS.copy()
    if scenario in ("protocolo", "eco_002_a"):
        sim.FUEL = FUEL_LINEAR.copy()
        sim.MARK = MARK_LINEAR.astype(ORIGINAL_MARK.dtype)
        sim.LOGISTICS = LOGISTICS_LINEAR.astype(ORIGINAL_LOGISTICS.dtype)
    if scenario == "eco_002_a":
        sim.BASE = ORIGINAL_BASE * INVESTOR_PCT // 100
    return SCENARIOS[scenario]

def world(scenario, seeds):
    return sim.World(list(seeds), apply(scenario))

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("scenario", choices=SCENARIOS)
    parser.add_argument("--years", type=int, default=100)
    parser.add_argument("--runs", type=int, default=128)
    parser.add_argument("--first-seed", type=int, default=530001)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temp = args.output.with_suffix(".partial.gz")
    w = world(args.scenario, range(args.first_seed, args.first_seed + args.runs))
    with temp.open("wb") as f, gzip.GzipFile(filename="", fileobj=f, mode="wb", mtime=0, compresslevel=3) as z:
        for year, data in enumerate(w.simulate(args.years), 1):
            data.to_csv(z, index=False, header=year == 1)
            if year % 10 == 0:
                print(f"{args.scenario}: {year} temporadas, {args.runs} sementes", flush=True)
    temp.replace(args.output)

if __name__ == "__main__":
    main()
