"""SIM-ECO-002-E: patrocínio reestruturado e receitas públicas ampliadas, sobre o simulador SIM-ECO-001.

O arquivo ../sim_eco_001/simulate.py (commit 1a751dfc) nunca é editado. As porcentagens do contrato
de patrocínio estão escritas dentro dos métodos do simulador comum (25% na assinatura, 60% nos GPs
pelo divisor 24.000, 15% no encerramento). Para mudá-las sem tocar no arquivo, este módulo lê o
código-fonte inalterado, confere o SHA-256, aplica em memória as substituições de SPONSOR_EDITS
(cada uma deve ocorrer exatamente uma vez) e executa o resultado como um módulo separado,
`simulate_e_core`. O controle usa o módulo original, sem nenhuma substituição.

Parâmetros exclusivos da tarefa (o restante é o protocolo comum SIM-ECO-002):
- patrocínio: 40% na assinatura, 45% por desempenho nos GPs, 15% no encerramento; valores
  totais dos contratos mantidos (mesma base, mesma reputação, mesmos fatores de desempenho);
- TV +50%; premiação de construtores +25% (campeão e último); premiações de corrida mantidas;
- marketing 5 / 10 / 15 / 20 / 25% do teto; logística e combustível originais;
- corte de 40% dos investidores e redutor por caixa livre mantidos; TV e prêmios indexados a 3%.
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

# Partes do contrato, em % do valor anual do patrocínio, antes dos fatores de desempenho.
ORIGINAL_SPLIT = {"sign": 25, "gp": 60, "end": 15}
E_SPLIT = {"sign": 40, "gp": 45, "end": 15}
GPS = 24
GP_WEIGHT = 100 * 6  # SP_GP[0] × 6: acréscimo de sponsor_target_payout por GP com desempenho pleno


def gp_divisor(gp_pct):
    """Divisor de ratio(valor, payout, d) que paga gp_pct% do contrato em 24 GPs com desempenho pleno."""
    d = GPS * GP_WEIGHT * 100 // gp_pct
    assert d * gp_pct == GPS * GP_WEIGHT * 100, gp_pct
    return d


assert gp_divisor(ORIGINAL_SPLIT["gp"]) == 24_000  # a constante do simulador comum
# (texto original, texto substituído). A parte de encerramento (15%) não muda.
SPONSOR_EDITS = [
    ("split = ratio(self.sp_value,25) if cfg.sponsor else self.sp_value",
     f"split = ratio(self.sp_value,{E_SPLIT['sign']}) if cfg.sponsor else self.sp_value"),
    ("guaranteed = self.investor_value + (ratio(self.sp_value,25) if self.cfg.sponsor else self.sp_value).sum(axis=1)",
     f"guaranteed = self.investor_value + (ratio(self.sp_value,{E_SPLIT['sign']}) if self.cfg.sponsor else self.sp_value).sum(axis=1)"),
    ("gp_due=ratio(self.sp_value,self.sponsor_target_payout,24_000)",
     f"gp_due=ratio(self.sp_value,self.sponsor_target_payout,{gp_divisor(E_SPLIT['gp'])})"),
    ("slice_paid=ratio(self.sp_value,25)",
     f"slice_paid=ratio(self.sp_value,{E_SPLIT['sign']})"),
]
END_LINE = "final=ratio(self.sp_value,SP_END[np.clip(effective_position[:,None]-self.sp_target,-5,6)+5]*15,10_000)"

TV_FACTOR = (3, 2)            # +50%
CONSTRUCTOR_FACTOR = (5, 4)   # +25%
MARK_E = np.array([5, 10, 15, 20, 25])  # % do teto (unidade do simulador comum)


def common_source():
    source = COMMON_FILE.read_text()
    digest = hashlib.sha256(source.encode()).hexdigest()
    assert digest == COMMON_SHA256, f"simulador comum alterado: {digest}"
    return source


def transformed_source(edits):
    source = common_source()
    assert source.count(END_LINE) == 1
    for old, new in edits:
        assert source.count(old) == 1, old
        source = source.replace(old, new)
    return source


def load_core(edits=SPONSOR_EDITS, name="simulate_e_core"):
    """Executa o simulador comum com as substituições indicadas num módulo novo e independente."""
    module = types.ModuleType(name)
    module.__file__ = str(COMMON_FILE)  # lab_data.json é lido relativo ao simulador comum
    exec(compile(transformed_source(edits), f"{COMMON_FILE}<{name}>", "exec"), module.__dict__)
    return module


def scale(values, factor):
    out = values * factor[0] // factor[1]
    assert np.array_equal(out * factor[1], values * factor[0]), "fator não exato em centavos"
    return out


core = load_core()
REFERENCE = {"tv": common.ECON["tv"].copy(), "champion": common.ECON["champion"].copy(),
             "last": common.ECON["last"].copy(), "race": common.ECON["race"].copy(), "MARK": common.MARK.copy()}
core.ECON["tv"] = scale(core.ECON["tv"], TV_FACTOR)
core.ECON["champion"] = scale(core.ECON["champion"], CONSTRUCTOR_FACTOR)
core.ECON["last"] = scale(core.ECON["last"], CONSTRUCTOR_FACTOR)
core.MARK = MARK_E.copy()

# Protocolo comum SIM-ECO-002: o controle indexado das estratégias B e C (cenário receita_indexada).
CONTROL = replace(common.MAIN, indexed_public=True)
assert CONTROL == common.SCENARIOS["receita_indexada"]
assert CONTROL.cut and CONTROL.reducer and CONTROL.sponsor and CONTROL.inflation == .03
TREATED = core.Config(**{f: getattr(CONTROL, f) for f in CONTROL.__dataclass_fields__})

ARMS = {"controle_indexado": (common, CONTROL), "patrocinio_publico": (core, TREATED)}
for _name, (_module, _cfg) in ARMS.items():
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
