"""Auditoria e diferenças pareadas V2 menos V1, apenas nas duas sementes A0."""

import gzip
import hashlib
import sys
from pathlib import Path

import pandas as pd

import compare_d42

OUT = Path("fase11")
KEY = ["seed", "category"]


def audit(variant, source):
    if variant not in ("V1", "V2"):
        raise ValueError(variant)
    folder = OUT / variant
    folder.mkdir(exist_ok=True)
    compare_d42.OUT = folder
    compare_d42.check(source)
    table = pd.read_csv(folder / "comparacao.csv")
    table["base"] = table.base.replace({"D41+D42": variant})
    table.to_csv(folder / "comparacao.csv", index=False)
    dest = folder / "dados"
    dest.mkdir(exist_ok=True)
    files = sorted(source.glob("*.csv"))
    assert len(files) == 13
    with (folder / "brutos.sha256").open("w") as log:
        for file in files:
            data = file.read_bytes()
            print(hashlib.sha256(data).hexdigest(), file.name, sep="  ", file=log)
            path = dest / (file.name + ".gz")
            path.write_bytes(gzip.compress(data, compresslevel=6, mtime=0))
            assert gzip.decompress(path.read_bytes()) == data


def metrics(folder, base):
    df = pd.read_csv(folder / "comparacao.csv")
    df = df[df.base == base].copy()
    if base == "0432e1e=f28f0dd":
        df["base"] = "0432e1e"
        df["prevencoes"] = df["emergenciais"] = df["expresso_preventivo"] = 0
        return df
    if base == "D41+D42":
        df["base"] = "978d237"
    orders = pd.read_csv(folder / "pedidos.csv").query("status=='ok'")
    by = orders.pivot_table(
        index=KEY, columns="kind", values="n", aggfunc="sum", fill_value=0
    )
    by = by.rename(columns={"fabrica": "fabrica_pedidos"})
    df = df.join(by, on=KEY)
    df["prevencoes"] = df.normal + df.fabrica_pedidos + df.expresso
    df["emergenciais"] = df.emergencia
    df["expresso_preventivo"] = df.expresso
    df["expressos"] = df.expresso + df.get("expresso_obrigatorio", 0)
    df["direto_usd"] = df.set_index(KEY).index.map(
        orders.groupby(KEY).usd_cotados.sum()
    )
    return df.drop(columns=list(by.columns))


def report():
    frames = [
        metrics(phase, base)
        for phase, base in [
            (Path("fase10"), "0432e1e=f28f0dd"),
            (Path("fase10"), "D41+D42"),
            (OUT / "V1", "V1"),
            (OUT / "V2", "V2"),
        ]
    ]
    df = pd.concat(frames, ignore_index=True)
    for cause in [
        "entrega7",
        "entrega4",
        "fabrica",
        "sem_pedido",
        "teto",
        "teto_pneu",
        "teto_logistica",
        "caixa",
        "caixa_pneu",
        "caixa_logistica",
        "sem_piloto",
        "sessao",
    ]:
        if cause not in df:
            df[cause] = 0
        df[cause] = df[cause].fillna(0)
    for i, r in df.iterrows():
        folder = {"0432e1e": Path("fase8"), "978d237": Path("fase10")}.get(
            r.base, OUT / r.base
        )
        teams = pd.read_csv(
            folder / "dados" / f"contas-A0-{r.seed}.csv.gz", low_memory=False
        ).fillna(0)
        group = teams[teams.category == r.category]
        df.loc[i, "gps_total"] = group.gps.sum()
        df.loc[i, "temporadas24"] = group.gps.eq(24).sum()
        if r.base in ("V1", "V2"):
            df.loc[i, "alertas"] = group.get("alerta_D43", pd.Series(dtype=float)).sum()
        assert group.starts.sum() == r.largadas
        assert len(group) * 48 == r.ausencias + r.largadas
        assert teams.groupby("year").crisis.mean().loc[5:].gt(0.1).sum() == r.acima10
    df.to_csv(OUT / "comparacao.csv", index=False)

    def select(v):
        return df[df.base == v].set_index(KEY).drop(columns="base")

    delta = select("V2") - select("V1")
    delta.to_csv(OUT / "delta_V2_menos_V1.csv")
    print(df.query('category=="B"').T.to_string())
    print(delta.reset_index().query('category=="B"').T.to_string())


if __name__ == "__main__":
    if len(sys.argv) == 3:
        audit(sys.argv[1], Path(sys.argv[2]))
    else:
        report()
