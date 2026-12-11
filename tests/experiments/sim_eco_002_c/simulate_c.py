"""SIM-ECO-002-C: equilíbrio misto, sobre o simulador SIM-ECO-001 sem alterações.

O simulador comum (../sim_eco_001/simulate.py, commit 1a751dfc) é importado e nunca editado.
No processo do braço tratado, só quatro tabelas do módulo comum são trocadas: o capital-base
dos investidores (BASE), MARK, FUEL e, para registro, LOGISTICS (mantida nos valores originais).
Os demais parâmetros, políticas, condições iniciais e fluxos aleatórios são os comuns.
Experimento sem efeito normativo.
"""
from dataclasses import replace, fields
from pathlib import Path
import argparse
import gzip
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
COMMON_DIR = HERE.parent / "sim_eco_001"
if str(COMMON_DIR) not in sys.path:
    sys.path.insert(0, str(COMMON_DIR))
import simulate as common  # noqa: E402  (o módulo SIM-ECO-001, inalterado)

COMMON_SHA256 = "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5"

# Unidades do simulador comum: MARK em % do teto (cobrança por GP = teto × nível / 2400);
# LOGISTICS e FUEL em ‰ do teto (divisor 24000). BASE em centavos por perfil × categoria.
REFERENCE = {
    "BASE": common.BASE.copy(),            # Bronze 10/15/20/25/30 mi, Silver ×3, Gold ×8
    "MARK": common.MARK.copy(),            # 10, 15, 20, 25, 30 %
    "LOGISTICS": common.LOGISTICS.copy(),  # 4,5, 5,5, 6,5, 7,5, 8,5 %
    "FUEL": common.FUEL.copy(),            # 1,5, 2,25, 3, 4, 5 %
}

# Parâmetros exclusivos da tarefa SIM-ECO-002-C.
INVESTOR_PCT = 70                                  # redução de 30% sobre o catálogo
C_PERCENT = {
    "MARK": list(np.linspace(7.5, 25, 5)),         # 7,5 / 11,875 / 16,25 / 20,625 / 25 %
    "LOGISTICS": [4.5, 5.5, 6.5, 7.5, 8.5],        # níveis originais
    "FUEL": list(np.linspace(1.5, 5, 5)),          # 1,5 / 2,375 / 3,25 / 4,125 / 5 %
}
UNIT = {"MARK": 1, "LOGISTICS": 10, "FUEL": 10}
C_TABLES = {k: np.array(v, dtype=float) * UNIT[k] for k, v in C_PERCENT.items()}
C_TABLES["BASE"] = REFERENCE["BASE"] * INVESTOR_PCT // 100
assert np.array_equal(C_TABLES["BASE"] * 100, REFERENCE["BASE"] * INVESTOR_PCT)  # sem arredondamento

# Protocolo comum SIM-ECO-002 (controle indexado da estratégia B): TV e prêmios indexados a 3%,
# corte de 40% dos investidores (60% da base) e redutor por caixa livre. É o cenário
# "receita_indexada" da SIM-ECO-001.
CONTROL = replace(common.MAIN, indexed_public=True)
assert CONTROL == common.SCENARIOS["receita_indexada"]
assert CONTROL.cut and CONTROL.reducer and CONTROL.inflation == .03

# Tratamento: o corte fixo de 40% sai (cut=False) e a BASE passa a 70% do catálogo, como na
# estratégia A. O redutor por caixa livre e a indexação continuam.
TREATED = replace(CONTROL, cut=False)
assert [f.name for f in fields(CONTROL) if getattr(CONTROL, f.name) != getattr(TREATED, f.name)] == ["cut"]

ARMS = {
    "controle_indexado": (CONTROL, REFERENCE),
    "equilibrio_misto": (TREATED, C_TABLES),
}
for _name, (_cfg, _) in ARMS.items():
    common.SCENARIOS.setdefault(_name, _cfg)  # o verificador comum lê a configuração de cada braço


def use_tables(tables):
    """Instala as tabelas de um braço no módulo comum e devolve as anteriores."""
    previous = {k: getattr(common, k) for k in tables}
    for key, value in tables.items():
        setattr(common, key, np.asarray(value))
    return previous


def annual_percent(tables):
    return {k: np.asarray(tables[k], dtype=float) / UNIT[k] for k in UNIT}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("arm", choices=ARMS)
    parser.add_argument("--years", type=int, default=100)
    parser.add_argument("--runs", type=int, default=128)
    parser.add_argument("--first-seed", type=int, default=530001)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    cfg, tables = ARMS[args.arm]
    use_tables(tables)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temp = args.output.with_suffix(".partial.gz")
    world = common.World(list(range(args.first_seed, args.first_seed + args.runs)), cfg)
    with temp.open("wb") as f, gzip.GzipFile(filename="", fileobj=f, mode="wb", mtime=0, compresslevel=3) as zipped:
        for year, data in enumerate(world.simulate(args.years), 1):
            data.to_csv(zipped, index=False, header=year == 1)
            if year % 10 == 0:
                print(f"{args.arm}: {year} temporadas, {args.runs} sementes", flush=True)
    temp.replace(args.output)


if __name__ == "__main__":
    main()
