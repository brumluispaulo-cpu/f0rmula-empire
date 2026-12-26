"""Consolida os arquivos gerados por session_a0.py."""

import pandas as pd

from session_a0 import OUT, SEEDS


def load(name, ext):
    df = pd.concat(
        [pd.read_csv(OUT / f"{name}-{seed}.{ext}") for seed in SEEDS], ignore_index=True
    )
    df["periodo"] = pd.cut(
        df.year, [0, 5, 30, 100], labels=["01–05", "06–30", "31–100"]
    )
    return df


def summarize():
    f = load("eventos", "csv.gz")
    s = load("risco", "csv")
    g = f.groupby(["category", "seed", "periodo", "sessao", "causa"], observed=True)
    g.agg(
        n=("id", "size"),
        caixa=("caixa_repor", "sum"),
        com_teto=("disponivel_repor", "sum"),
    ).to_csv(OUT / "distribuicao.csv")
    f.groupby(
        ["category", "periodo", "causa", "componente"], observed=True
    ).size().to_csv(OUT / "componentes.csv")
    f = f.query("category=='B'").copy()
    s = s.query("category=='B'").copy()
    assert len(f) == 39034 and len(f) == s.ausencias.sum()
    assert f.groupby("seed").size().tolist() == [19421, 19613]
    print(pd.crosstab([f.periodo, f.sessao], f.causa, margins=True))
    print(f.groupby("causa")[["caixa_repor", "disponivel_repor"]].sum())
    print(pd.crosstab(f.componente, f.causa))
    print(pd.crosstab(f.seed, f.causa))
    print(pd.crosstab(f.periodo, f.causa))
    print(
        "Extras",
        sum(f.extras_mesmo_tipo > 0),
        "multiplas",
        sum(f.zeradas.str.contains("[|]")),
    )
    for col in ["sessao", "periodo", "abaixo30"]:
        a = s if col == "sessao" else s.query("sessao!='GP'")
        print(
            a.groupby(col, observed=True)[
                [
                    "n",
                    "exposicao",
                    "base",
                    "esperado",
                    "variancia",
                    "quebra",
                    "ausencias",
                ]
            ]
            .sum()
            .round(2)
            .to_string()
        )
    print(f.groupby("causa").minima.describe())
    print(pd.crosstab(f.minima < 30, f.causa))
    print(f.groupby(["periodo", "causa"], observed=True).caixa_repor.sum())


if __name__ == "__main__":
    summarize()
