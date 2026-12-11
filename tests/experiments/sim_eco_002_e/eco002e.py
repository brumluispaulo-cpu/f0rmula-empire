"""SIM-ECO-002-E: reestruturação das receitas comerciais.

Envoltório do simulador comum de SIM-ECO-001 (PR #87, commit 1a751df). O arquivo
`../sim_eco_001/simulate.py` não é editado (SHA-256 fixado em teste).

- Tabelas (TV, prêmios de construtores, marketing, combustível) são trocadas no
  módulo em execução, como em SIM-ECO-002-A e -B.
- A divisão do patrocínio (25/60/15 no simulador comum) é fixa no código. Para
  alterá-la sem editar o arquivo comum, este módulo carrega uma cópia em memória
  do código-fonte (`simulate_e`) com cinco substituições textuais exatas, cada uma
  exigida uma única vez. Elas apenas trocam constantes por parâmetros:
      abertura  ratio(sp_value, 25)                  -> ratio(sp_value, SP_OPEN)       (3 locais)
      por GP    SP_GP[gap]*6 ... / 24_000             -> SP_GP[gap]*SP_GP_WEIGHT ... / SP_GP_DIV
  Com SP_OPEN=25, SP_GP_WEIGHT=6 e SP_GP_DIV=24_000 a cópia reproduz o simulador
  comum bit a bit (teste `test_derived_module_is_pure_parameterisation`).
  Encerramento: SP_END*15/10_000 = 15%, inalterado.

Braços (mesmas sementes 530001-530128):
- protocolo:          protocolo comum SIM-ECO-002 (controle de SIM-ECO-002-A): TV e
                      prêmios indexados a 3%, combustível linear 1,5-5%, investidores 60%.
- controle_indexado:  controle de SIM-ECO-002-B (`receita_indexada`), só para comparar A/B/E.
- eco_002_e:          protocolo + patrocínio 40/45/15, TV +50%, construtores +25%,
                      marketing 5/10/15/20/25%. Investidores 60% e redutor mantidos;
                      prêmios individuais, logística e pneus mantidos.
"""
from dataclasses import replace
from pathlib import Path
import argparse
import gzip
import importlib.util
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
COMMON = HERE.parent / "sim_eco_001"
if str(COMMON) not in sys.path:
    sys.path.insert(0, str(COMMON))
import simulate as sim  # noqa: E402  (módulo comum, inalterado)

COMMON_SHA256 = "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5"

# (trecho original, trecho parametrizado, ocorrências exigidas)
SUBSTITUTIONS = [
    ("split = ratio(self.sp_value,25) if cfg.sponsor",
     "split = ratio(self.sp_value,SP_OPEN) if cfg.sponsor", 1),
    ("guaranteed = self.investor_value + (ratio(self.sp_value,25) if self.cfg.sponsor",
     "guaranteed = self.investor_value + (ratio(self.sp_value,SP_OPEN) if self.cfg.sponsor", 1),
    ("slice_paid=ratio(self.sp_value,25)", "slice_paid=ratio(self.sp_value,SP_OPEN)", 1),
    ("self.sponsor_target_payout+=SP_GP[gap]*6", "self.sponsor_target_payout+=SP_GP[gap]*SP_GP_WEIGHT", 1),
    ("gp_due=ratio(self.sp_value,self.sponsor_target_payout,24_000)",
     "gp_due=ratio(self.sp_value,self.sponsor_target_payout,SP_GP_DIV)", 1),
]

def load_derived(name="simulate_e"):
    """Cópia parametrizada do simulador comum, carregada em memória."""
    source = (COMMON / "simulate.py").read_text()
    for old, new, count in SUBSTITUTIONS:
        found = source.count(old)
        if found != count:
            raise RuntimeError(f"substituição {old!r}: {found} ocorrências, esperado {count}")
        source = source.replace(old, new)
    spec = importlib.util.spec_from_loader(name, loader=None, origin=str(COMMON / "simulate.py"))
    module = importlib.util.module_from_spec(spec)
    module.__file__ = str(COMMON / "simulate.py")  # ROOT/lab_data.json resolvidos como no comum
    module.SP_OPEN, module.SP_GP_WEIGHT, module.SP_GP_DIV = 25, 6, 24_000
    sys.modules[name] = module
    exec(compile(source, f"<{name}>", "exec"), module.__dict__)
    return module

simE = load_derived()

def linear(low, high):
    """Cinco níveis lineares em décimos de ponto percentual do teto anual (unidade do comum)."""
    return np.linspace(low * 10, high * 10, 5)

FUEL_LINEAR = linear(1.5, 5.0)                         # 15 / 23,75 / 32,5 / 41,25 / 50
MARK_E = np.array([5, 10, 15, 20, 25])                 # % do teto anual (unidade do comum)
SPONSOR_E = dict(SP_OPEN=40, SP_GP_WEIGHT=9, SP_GP_DIV=48_000)  # 40% / 45% / 15%
TV_FACTOR = (3, 2)            # +50%
CONSTRUCTOR_FACTOR = (5, 4)   # +25% (campeão e último; a escala linear entre eles acompanha)

ORIGINAL = {k: getattr(sim, k).copy() for k in ("FUEL", "MARK", "LOGISTICS", "TYRE", "BASE")}
ORIGINAL_ECON = {k: v.copy() for k, v in sim.ECON.items()}

PROTOCOL = replace(sim.MAIN, indexed_public=True)
assert PROTOCOL == sim.SCENARIOS["receita_indexada"]
STRATEGY_CFG = replace(sim.MAIN, indexed_public=True)  # cut=True (60%) e reducer=True mantidos
ARMS = {"protocolo": sim, "controle_indexado": sim, "eco_002_e": simE}
SCENARIOS = {"protocolo": PROTOCOL, "controle_indexado": PROTOCOL, "eco_002_e": STRATEGY_CFG}

def _reset(module):
    for k, v in ORIGINAL.items():
        setattr(module, k, v.copy())
    for k, v in ORIGINAL_ECON.items():
        module.ECON[k] = v.copy()
    module.SP_OPEN, module.SP_GP_WEIGHT, module.SP_GP_DIV = 25, 6, 24_000

def apply(arm):
    """Instala as tabelas do braço e devolve (módulo, configuração)."""
    _reset(sim)
    _reset(simE)
    module = ARMS[arm]
    if arm in ("protocolo", "eco_002_e"):
        module.FUEL = FUEL_LINEAR.copy()
    if arm == "eco_002_e":
        module.MARK = MARK_E.astype(ORIGINAL["MARK"].dtype)
        for k, v in SPONSOR_E.items():
            setattr(module, k, v)
        module.ECON["tv"] = ORIGINAL_ECON["tv"] * TV_FACTOR[0] // TV_FACTOR[1]
        for k in ("champion", "last"):
            module.ECON[k] = ORIGINAL_ECON[k] * CONSTRUCTOR_FACTOR[0] // CONSTRUCTOR_FACTOR[1]
    return module, SCENARIOS[arm]

def world(arm, seeds):
    module, cfg = apply(arm)
    return module.World(list(seeds), cfg)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("arm", choices=ARMS)
    parser.add_argument("--years", type=int, default=100)
    parser.add_argument("--runs", type=int, default=128)
    parser.add_argument("--first-seed", type=int, default=530001)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temp = args.output.with_suffix(".partial.gz")
    w = world(args.arm, range(args.first_seed, args.first_seed + args.runs))
    with temp.open("wb") as f, gzip.GzipFile(filename="", fileobj=f, mode="wb", mtime=0, compresslevel=3) as z:
        for year, data in enumerate(w.simulate(args.years), 1):
            data.to_csv(z, index=False, header=year == 1)
            if year % 10 == 0:
                print(f"{args.arm}: {year} temporadas, {args.runs} sementes", flush=True)
    temp.replace(args.output)

if __name__ == "__main__":
    main()
