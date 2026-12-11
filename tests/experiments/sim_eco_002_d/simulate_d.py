"""SIM-ECO-002-D: progressão econômica por categoria, sobre o simulador SIM-ECO-001.

O arquivo ../sim_eco_001/simulate.py (commit 1a751dfc) nunca é editado. No simulador comum, o corte
dos investidores (60% da base, linha `ratio(capital,60)`) e as tabelas de logística, combustível e
marketing são únicos para as três categorias. Para torná-los dependentes da categoria sem tocar no
arquivo, este módulo lê o código-fonte inalterado, confere o SHA-256, aplica em memória as
substituições de D_EDITS (cada uma deve ocorrer exatamente uma vez: o índice passa a ser
[categoria, nível]) e executa o resultado como um módulo separado, `simulate_d_core`, cujas tabelas
são trocadas por matrizes 3 × 5. O controle usa o módulo original, sem nenhuma substituição.

Parâmetros exclusivos (unidades do simulador comum: logística e combustível em décimos de %
do teto por temporada; marketing em % do teto; investidores em % da base mantida):
- Bronze: investidores −20% (US$ 8/12/16/20/24 mi), marketing 5/11,25/17,5/23,75/30%,
  logística 3–7%, combustível 1–3%;
- Silver: investidores −30% (US$ 21/31,5/42/52,5/63 mi), marketing 7,5–30%, logística 4–8%,
  combustível 1,25–4%;
- Gold: investidores −40% (US$ 48/72/96/120/144 mi), marketing 10–30%, logística 4,5–8,5%,
  combustível 1,5–5%.
Mantidos: redutor por caixa livre, patrocínio 25/60/15, TV, prêmios, metas, pneus, crédito,
instalações, engenharia, promoções, condições iniciais, políticas; TV e prêmios indexados a 3%.
Marketing fora do teto; logística e combustível dentro do teto (como no simulador comum).
Experimento sem efeito normativo.
"""
from dataclasses import replace
from pathlib import Path
import argparse
import gzip
import hashlib
import sys
import types

import numpy as np

HERE = Path(__file__).resolve().parent
COMMON_DIR = HERE.parent / "sim_eco_001"
COMMON_FILE = COMMON_DIR / "simulate.py"
COMMON_SHA256 = "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5"
if str(COMMON_DIR) not in sys.path:
    sys.path.insert(0, str(COMMON_DIR))
import simulate as common  # noqa: E402  (módulo original, usado pelo controle)

# (texto original, texto substituído)
D_EDITS = [
    ("capital = ratio(capital,60)", "capital = ratio(capital,INVESTOR_KEEP[self.tier])"),
    ("LOGISTICS[self.log]/24000", "LOGISTICS[self.tier,self.log]/24000"),
    ("FUEL[self.fuel]/24000", "FUEL[self.tier,self.fuel]/24000"),
    ("MARK[self.mark]/2400", "MARK[self.tier,self.mark]/2400"),
]

# Tabelas da tarefa, em unidades humanas (linhas: Bronze, Silver, Gold).
REDUCTION_PCT = np.array([20, 30, 40])
INVESTORS_MUSD = np.array([[8, 12, 16, 20, 24], [21, 31.5, 42, 52.5, 63], [48, 72, 96, 120, 144]])
MARKETING_PCT = np.array([[5, 11.25, 17.5, 23.75, 30], [7.5, 13.125, 18.75, 24.375, 30], [10, 15, 20, 25, 30]])
LOGISTICS_PCT = np.array([[3, 4, 5, 6, 7], [4, 5, 6, 7, 8], [4.5, 5.5, 6.5, 7.5, 8.5]])
FUEL_PCT = np.array([[1, 1.5, 2, 2.5, 3], [1.25, 1.9375, 2.625, 3.3125, 4], [1.5, 2.375, 3.25, 4.125, 5]])

INVESTOR_KEEP = 100 - REDUCTION_PCT                 # % da base mantida
LOGISTICS_D = LOGISTICS_PCT * 10                    # unidade do simulador: cap*x/24000 por GP × 24 = x/10 %
FUEL_D = FUEL_PCT * 10
MARK_D = MARKETING_PCT.copy()                       # cap*x/2400 por GP × 24 = x %

# As tabelas de investidores da tarefa são exatamente a base comum × (100 − redução)/100.
assert np.array_equal((INVESTORS_MUSD * 100_000_000).round().astype(np.int64).T,
                      common.BASE * INVESTOR_KEEP[None, :] // 100)
assert np.array_equal(common.BASE * INVESTOR_KEEP[None, :] % 100, np.zeros_like(common.BASE))


def common_source():
    source = COMMON_FILE.read_text()
    digest = hashlib.sha256(source.encode()).hexdigest()
    assert digest == COMMON_SHA256, f"simulador comum alterado: {digest}"
    return source


def transformed_source(edits):
    source = common_source()
    for old, new in edits:
        assert source.count(old) == 1, old
        source = source.replace(old, new)
    return source


def load_core(edits=D_EDITS, name="simulate_d_core", tables=True):
    module = types.ModuleType(name)
    module.__file__ = str(COMMON_FILE)  # lab_data.json é lido relativo ao simulador comum
    exec(compile(transformed_source(edits), f"{COMMON_FILE}<{name}>", "exec"), module.__dict__)
    if tables:
        module.INVESTOR_KEEP = INVESTOR_KEEP.copy()
        module.LOGISTICS = LOGISTICS_D.copy()
        module.FUEL = FUEL_D.copy()
        module.MARK = MARK_D.copy()
    return module


def identity_tables(module):
    """Tabelas 3 × 5 que reproduzem o simulador comum (mesma linha nas três categorias)."""
    module.INVESTOR_KEEP = np.array([60, 60, 60])
    module.LOGISTICS = np.tile(common.LOGISTICS, (3, 1))
    module.FUEL = np.tile(common.FUEL, (3, 1))
    module.MARK = np.tile(common.MARK, (3, 1))
    return module


core = load_core()

CONTROL = replace(common.MAIN, indexed_public=True)
assert CONTROL == common.SCENARIOS["receita_indexada"]
assert CONTROL.cut and CONTROL.reducer and CONTROL.sponsor and CONTROL.inflation == .03
TREATED = core.Config(**{f: getattr(CONTROL, f) for f in CONTROL.__dataclass_fields__})

ARMS = {"controle_indexado": (common, CONTROL), "progressao_categoria": (core, TREATED)}
for _name in ARMS:
    common.SCENARIOS.setdefault(_name, CONTROL)  # o verificador comum lê cut/indexed_public/legacy daqui


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("arm", choices=ARMS)
    parser.add_argument("--years", type=int, default=100)
    parser.add_argument("--runs", type=int, default=128)
    parser.add_argument("--first-seed", type=int, default=530001)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    module, cfg = ARMS[args.arm]
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temp = args.output.with_suffix(".partial.gz")
    world = module.World(list(range(args.first_seed, args.first_seed + args.runs)), cfg)
    with temp.open("wb") as f, gzip.GzipFile(filename="", fileobj=f, mode="wb", mtime=0, compresslevel=3) as zipped:
        for year, data in enumerate(world.simulate(args.years), 1):
            data.to_csv(zipped, index=False, header=year == 1)
            if year % 10 == 0:
                print(f"{args.arm}: {year} temporadas, {args.runs} sementes", flush=True)
    temp.replace(args.output)


if __name__ == "__main__":
    main()
