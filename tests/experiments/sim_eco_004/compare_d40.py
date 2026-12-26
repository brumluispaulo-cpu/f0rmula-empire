"""Reconciliação A0 e comparação com os arquivos que permaneceram iguais em 6672a71."""

import sys
from pathlib import Path

import pandas as pd

import analyze
import compare6
import compare7
from verify import validate

OUT = Path("fase8")
DATA = OUT / "dados"
GP = ["seed", "year", "category", "id", "gp"]
CAR = GP + ["seat"]


def read(prefix):
    return pd.concat(
        [pd.read_csv(DATA / f"{prefix}A0-{seed}.csv") for seed in (530001, 530002)],
        ignore_index=True,
    )


def run():
    names = ["A0-530001.csv", "A0-530002.csv"]
    compare7.DATA = DATA
    pd.concat([compare7.audit(k) for k in names]).to_csv(
        OUT / "transportadoras.csv", index=False
    )
    a = read("")
    f = read("faltas-")
    t = read("trocas-")
    l = read("logistica-")
    assert not f.duplicated(CAR).any()
    assert (
        t.anterior.eq(0).all() and t.condicao.between(0, 100, inclusive="right").all()
    )
    assert (t.origem.eq("estoque") == t.sessao.eq("TL1")).all()
    assert not t.duplicated(CAR + ["sessao", "componente"]).any()
    per = t.groupby(CAR).agg(largou=("largou", "max"), evitada=("evitada", "sum"))
    assert per.largou.eq(per.evitada).all()
    assert per.index.intersection(f.set_index(CAR).index).equals(
        per[per.largou == 0].index
    )
    n = t[t.origem == "transportada"].groupby(GP).size()
    assert n.le(l.set_index(GP).levadas.reindex(n.index)).all()
    for seed, x in a.groupby("seed"):
        validate(x)
        miss = f[f.seed == seed]
        assert len(miss) == 48 * len(x) - x.starts.sum()
        assert (miss.groupby(GP).size() == 2).sum() == 24 * len(x) - x.gps.sum()
    t.groupby(["seed", "category", "sessao", "origem", "componente"]).agg(
        trocas=("gp", "size"), evitadas=("evitada", "sum")
    ).to_csv(OUT / "componentes.csv")
    t.groupby(["seed", "category", "sessao", "origem"]).agg(
        trocas=("gp", "size"), evitadas=("evitada", "sum")
    ).to_csv(OUT / "trocas.csv")
    analyze.OUT = OUT
    analyze.health(a, analyze.championships(a))
    history = []
    for seed, x in a.groupby("seed"):
        old = pd.read_csv(f"fase7/dados/A0-{seed}.csv.gz")
        missed = pd.read_csv(f"fase7/dados/faltas-A0-{seed}.csv.gz")
        prior = pd.read_csv(f"sessoes/eventos-{seed}.csv.gz")
        assert set(map(tuple, missed[missed.cause == "sessao"][CAR].values)) == set(
            map(tuple, prior[CAR].values)
        )
        for rev, rows, fail in [
            ("e588371=6672a71", old, missed),
            ("992f89b", x, f[f.seed == seed]),
        ]:
            for c, g in rows.groupby("category"):
                y = fail[fail.category == c]
                history.append(
                    dict(
                        base=rev,
                        seed=seed,
                        category=c,
                        gps=g.gps.median(),
                        largadas=g.starts.sum(),
                        ausencias=len(y),
                        **y.cause.value_counts().to_dict(),
                    )
                )
    changes = pd.DataFrame(history).fillna(0)
    changes.to_csv(OUT / "comparacao.csv", index=False)
    print(changes[changes.category == "B"].to_string(index=False))
    for c in "BSG":
        q = t[t.category == c]
        print(
            c,
            len(q),
            len(q.drop_duplicates(CAR)),
            q.evitada.sum(),
            q.groupby("sessao").evitada.sum().to_dict(),
        )
    print("total", len(t), t.evitada.sum())


if __name__ == "__main__":
    if len(sys.argv) > 1:
        compare6.out = OUT
        compare6.data = DATA
        compare6.pack(Path(sys.argv[1]), 11)
    else:
        run()
