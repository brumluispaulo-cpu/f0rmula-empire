"""Auditoria das contratações e comparação entre versões da SIM-ECO-004."""

import sys
from pathlib import Path

import pandas as pd

import compare6
import model as m
from verify import FILES

OUT = Path("fase7")
DATA = OUT / "dados"


def audit(name):
    log = pd.read_csv(DATA / ("logistica-" + name)).fillna({"empresa": "sem viagem"})
    accounts = pd.read_csv(DATA / ("contas-" + name)).fillna(0)
    assert len(log) == 100 * 42 * 24
    assert not log.duplicated(["year", "id", "gp"]).any()
    assert log.gp.between(1, 24).all()
    assert (log.extras == log.terra + log.levadas).all() and log.extras.between(
        0, 30
    ).all()
    assert log.terra.ge(0).all()
    assert log.arm.eq(int(name[1])).all() and log.seed.eq(int(name[3:9])).all()
    for (cat, company, year), g in log.groupby(["category", "empresa", "year"]):
        if company == "sem viagem":
            assert g.centavos.eq(0).all() and g.levadas.eq(0).all()
            continue
        cap = (25, 75, 200)["BSG".index(cat)] * m.M
        assert g.centavos.eq(m.logistics_cost(cat, company, cap, int(year))).all()
        n = m.logistics_capacity(company, cat)["extras"]
        assert g.levadas.eq(g.extras.clip(upper=n)).all()
        if company != "E1":
            assert g.extras.gt(n - 5).all() and g.terra.eq(0).all()
    keys = ["year", "id", "category"]
    actual = log.groupby(keys).centavos.sum()
    expected = accounts.set_index(keys).D_logistica.sort_index()
    assert len(actual) == 4200 and actual.eq(expected).all()
    log["real"] = log.centavos / (100 * 1.03 ** (log.year - 1))
    log["limitado"] = log.terra.gt(0)
    log["arm"] = "A" + str(name[1])
    return (
        log.groupby(["arm", "seed", "category", "empresa"])
        .agg(
            eventos=("gp", "size"),
            custo_real=("real", "sum"),
            extras=("extras", "sum"),
            levadas=("levadas", "sum"),
            terra=("terra", "sum"),
            com_sobra=("limitado", "sum"),
        )
        .reset_index()
    )


if __name__ == "__main__":
    compare6.out = OUT
    compare6.data = DATA
    if len(sys.argv) > 1:
        compare6.pack(Path(sys.argv[1]), 33)
    else:
        compare6.extract("6880044")
        pd.concat([audit(k) for k in FILES]).to_csv(
            OUT / "transportadoras.csv", index=False
        )
