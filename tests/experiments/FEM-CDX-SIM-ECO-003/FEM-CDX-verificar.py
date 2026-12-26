"""Independent validation of published CSV envelopes, money and competition invariants."""
import argparse
import hashlib
from pathlib import Path

import numpy as np
import pandas as pd

from fem_cdx import INCOME, IN_CAP, OUT_CAP, SCENARIOS

parser=argparse.ArgumentParser()
parser.add_argument("--results",type=Path,default=Path("results"))
parser.add_argument("--scenario")
args=parser.parse_args()
BASE=args.results
checks=0
records=0

def verify(condition,message):
    global checks
    checks+=1
    if not np.all(condition):
        raise AssertionError(message)

for line in ["FEM-CDX-S%d 128 100"%i for i in range(5)]:
    scenario,n,h=line.split()
    if args.scenario and scenario!=args.scenario:
        continue
    n,h=int(n),int(h)
    path=BASE/"raw"/f"{scenario}.csv.gz" if scenario[-1]!="0" else BASE/"c.gz"
    verify(path.exists(),path)
    prior=None
    raw_count=0
    for data in pd.read_csv(path,chunksize=n*42,low_memory=False):
        data=data.reset_index(drop=True)
        raw_count+=len(data)
        ids=data[["seed","team"]].to_numpy()
        verify(len(ids)==n*42 and not data.duplicated(["seed","team"]).any(),f"{scenario}: identidade")
        verify(data.season.nunique()==1,f"{scenario}: temporada")
        verify(data.seed.nunique()==n and data.seed.min()==530001 and data.seed.max()==530000+n,f"{scenario}: sementes")
        verify(data.groupby(["seed","tier"]).size().unstack().to_numpy()==[16,14,12],f"{scenario}: grids")
        verify(data.groupby(["seed","tier"]).position.nunique().to_numpy()==np.tile([16,14,12],n),
               f"{scenario}: classificações")
        verify(data.groupby(["seed","tier"]).wins.sum()<=24,f"{scenario}: vitórias")
        verify((data.running_cars<=48)&(data.blocked_gps<=24),f"{scenario}: corridas e inscrições")
        tv_ref=data.tier.map({1:200_000_000,2:600_000_000,3:1_600_000_000})
        if scenario[-1] in "234":
            tv_ref=data.tier.map({1:350000000,2:810000000,3:1600000000})
        verify(data.season.eq(raw_count//(n*42)), "ano")
        verify(data.team.between(0,41),"equipe")
        verify(data.groupby("seed").sport_hiring.sum()>=data.groupby("seed").staff_transfer_in.sum(),"transferência")
        tv_expected=np.floor(tv_ref*data.cpi+.5)
        verify(data.tv==tv_expected,f"{scenario}: TV paga uma vez")
        verify(data.groupby("seed").promoted.sum()==data.groupby("seed").demoted.sum(),f"{scenario}: transições")
        verify(data.groupby(["seed","tier"]).promoted.sum()<=1,f"{scenario}: vagas")
        for field,account in [("income",INCOME),("expense_in",IN_CAP),("expense_out",OUT_CAP)]:
            verify(data[list(account)].sum(axis=1)==data[field],f"{scenario}: {field}")
        verify(data.cash==data.open_cash+data.income+data.loan_in-data.paid,f"{scenario}: caixa")
        verify(data.profit==data.income-data.expense_in-data.expense_out,f"{scenario}: resultado")
        verify(data.wealth==data.cash+data.assets-data.debt-data.nonprincipal_arrears,f"{scenario}: patrimônio")
        verify((data.expense_in<=data.cap)&(data.cash>=0)&(data.debt>=0),f"{scenario}: teto, caixa e dívida")
        verify(data[[*INCOME,*IN_CAP,*OUT_CAP,"loan_in","principal_paid"]].min()>=0,f"{scenario}: fluxos")
        verify(data.tyres_used<=data.tyres_bought+(0 if prior is None else prior.tyre_stock),f"{scenario}: pneus usados")
        if scenario!="pneus_sem_reuso":
            expected=(0 if prior is None else prior.tyre_stock)+data.tyres_bought-data.tyres_used
            expected=np.where(data.tier==data.next_tier,expected,0)
            verify(data.tyre_stock==expected,f"{scenario}: estoque pneus")
        verify(data.core_min_level>=data.next_tier.map({1:1,2:3,3:5}),f"{scenario}: instalações obrigatórias")
        verify(data.emergencies<=24,f"{scenario}: emergência 1/GP")
        verify(data.legacy_gp.eq(0) ,
               f"{scenario}: operação antiga")
        verify(data.groupby("seed").used_bought.sum()==data.groupby("seed").used_sold.sum(),f"{scenario}: usados")
        verify(data.groupby("seed").academy_transfer_out.sum()==data.groupby("seed").academy_transfer_in.sum(),
               f"{scenario}: academia")
        verify(data.recovered.le(data.insolvencies+(0 if prior is None else (prior.arrears>0).astype(int))),
               f"{scenario}: episódios de recuperação")
        verify(abs(data.cash/data.cpi-data.real_cash)<=.50001,f"{scenario}: deflação")
        if prior is None:
            previous_debt=0
            verify(data.open_cash.eq(data.cap*(20+5*data["size"])//100 if scenario[-1] in "34" else 0),f"{scenario}: saldo inicial")
        else:
            verify(data[["seed","team"]].to_numpy()==prior[["seed","team"]].to_numpy(),f"{scenario}: coorte")
            verify(data.open_cash==prior.cash,f"{scenario}: transporte de saldo")
            verify(data.tier==prior.next_tier,f"{scenario}: transporte de categoria")
            previous_debt=prior.debt
        verify(data.debt==previous_debt+data.loan_in-data.principal_paid,f"{scenario}: dívida")
        old_arrears=0 if prior is None else prior.nonprincipal_arrears
        verify(data.paid_expenses==old_arrears+data.expense_in+data.expense_out-data.nonprincipal_arrears,
               f"{scenario}: despesas e obrigações")
        prior=data
    verify(raw_count==n*h*42,f"{scenario}: cobertura")
    records+=raw_count
    with path.open("rb") as stream:
        sha=hashlib.file_digest(stream,"sha256").hexdigest()
    print(f"OK {scenario:27} {raw_count:>8} registros  sha256 {sha}",flush=True)
print(f"{checks:,} verificações por bloco, {records:,} registros.")
