"""Run the original SIM-ECO-001 engine with a process-local strategy F."""
import hashlib
import importlib.util
import os
from pathlib import Path
import sys

import numpy as np

ORIGINAL = Path(os.environ.get("SIM_ECO_ORIGINAL", Path(__file__).resolve().parent.parent / "sim_eco_001"))
MARK = np.array([[500, 750, 1000, 1250, 1500],
                 [750, 1125, 1500, 1875, 2250],
                 [1000, 1500, 2000, 2500, 3000]])
LOGISTICS = np.array([[3000, 3750, 4500, 5250, 6000],
                      [4000, 4875, 5750, 6625, 7500],
                      [4500, 5500, 6500, 7500, 8500]])
FUEL = np.array([[10000, 15000, 20000, 25000, 30000],
                 [12500, 19375, 26250, 33125, 40000],
                 [15000, 22500, 30000, 40000, 50000]])
TV = np.array([350_000_000, 810_000_000, 1_600_000_000])
SIGN = np.array([45, 35, 25])
PERFORMANCE = np.array([40, 50, 60])

# The original computes operating expenses before reserving cash and uses
# opening sponsorship in both the cash ledger and its budget forecast.
REPLACEMENTS = (
    ("bankround(self.book.cap*LOGISTICS[self.log]/24000)",
     "ratio(self.book.cap,F_LOGISTICS[self.tier,self.log],2_400_000)"),
    ("bankround(self.book.cap*FUEL[self.fuel]/24000)",
     "ratio(self.book.cap,F_FUEL[self.tier,self.fuel],24_000_000)"),
    ("bankround(self.book.cap*MARK[self.mark]/2400)",
     "ratio(self.book.cap,F_MARK[self.tier,self.mark],240_000)"),
    ("split = ratio(self.sp_value,25)", "split = ratio(self.sp_value,F_SIGN[self.tier,None])"),
    ("(ratio(self.sp_value,25) if self.cfg.sponsor", "(ratio(self.sp_value,F_SIGN[self.tier,None]) if self.cfg.sponsor"),
    ("self.sponsor_target_payout+=SP_GP[gap]*6",
     "self.sponsor_target_payout+=SP_GP[gap]*F_PERFORMANCE[self.tier,None]"),
    ("# 0.60 divided by 24 gives weight 1/40 before performance factors.",
     "# Cumulative GP tranche, weighted by the original performance factors."),
    ("gp_due=ratio(self.sp_value,self.sponsor_target_payout,24_000)",
     "gp_due=ratio(self.sp_value,self.sponsor_target_payout,240_000)"),
    ("slice_paid=ratio(self.sp_value,25)", "slice_paid=ratio(self.sp_value,F_SIGN[self.tier,None])"),
)


def engine(strategy=False):
    path = ORIGINAL / "simulate.py"
    source = path.read_bytes()
    expected = Path(__file__).with_name("original.sha256").read_text().strip()
    if hashlib.sha256(source).hexdigest() != expected:
        raise ValueError("SHA-256 inesperado para simulate.py")
    name = "eco002f_engine" if strategy else "eco002f_control"
    module = importlib.util.module_from_spec(importlib.util.spec_from_file_location(name, path))
    sys.modules[name] = module
    code = source.decode("utf-8")
    if strategy:
        for original, replacement in REPLACEMENTS:
            if code.count(original) != 1:
                raise ValueError(f"Trecho original ausente ou ambíguo: {original}")
            code = code.replace(original, replacement)
        module.__dict__.update(F_MARK=MARK, F_LOGISTICS=LOGISTICS, F_FUEL=FUEL,
                               F_SIGN=SIGN, F_PERFORMANCE=PERFORMANCE)
    exec(compile(code, str(path), "exec"), module.__dict__)
    if strategy:
        module.ECON["tv"] = TV.copy()
    module.SCENARIOS["controle_indexado"] = module.SCENARIOS["receita_indexada"]
    module.SCENARIOS["estrategia_f"] = module.SCENARIOS["receita_indexada"]
    return module


if __name__ == "__main__":
    arm = sys.argv[1]
    if arm not in ("controle_indexado", "estrategia_f"):
        raise SystemExit("Use controle_indexado ou estrategia_f")
    engine(arm == "estrategia_f").main()
