"""Tabelas e verificações. Uso com diretórios da instrumentação e da correção."""

import gzip
import sys
from pathlib import Path

import pandas as pd

import model as m
from engineering import DATA


def table(df):
    print("| " + " | ".join(map(str, df.columns)) + " |")
    print("|" + "---|" * len(df.columns))
    for row in df.itertuples(index=False, name=None):
        print("| " + " | ".join(map(str, row)) + " |")
    print()


def describe(folder, label):
    out = Path("diag") / label
    out.mkdir(exist_ok=True)

    def load(name):
        paths = sorted(Path(folder).glob(name + "-*.csv"))
        assert len(paths) == 2
        df = pd.concat([pd.read_csv(path) for path in paths], ignore_index=True)
        with (out / (name + ".csv.gz")).open("wb") as f:
            f.write(
                gzip.compress(df.to_csv(index=False).encode(), compresslevel=4, mtime=0)
            )
        return df

    a = load("contas").fillna(0)
    f = load("faltas")
    keys = ["seed", "year", "id"]
    assert len(a) == 8400 and not a.duplicated(keys).any()
    assert not f.duplicated(keys + ["gp", "seat"]).any()
    grouped = f.groupby(keys)
    idx = a.set_index(keys).index
    assert (
        a.starts.values + grouped.size().reindex(idx, fill_value=0).values == 48
    ).all()
    assert (
        a.gps.values
        + f.groupby(keys + ["gp"])
        .size()
        .eq(2)
        .groupby(level=[0, 1, 2])
        .sum()
        .reindex(idx, fill_value=0)
        .values
        == 24
    ).all()
    f = f[f.category == "B"].copy()
    f["periodo"] = pd.cut(f.year, [0, 5, 20, 100], labels=["1–5", "6–20", "21–100"])
    causes = [
        "caixa_logistica",
        "caixa",
        "caixa_pneu",
        "sessao",
        "sem_piloto",
        "teto_logistica",
        "teto_pneu",
        "entrega7",
        "entrega4",
        "fabrica",
        "fase",
        "sem_projeto",
        "regulamento",
    ]
    assert not set(f.cause) - set(causes)
    counts = (
        f.groupby(["periodo", "profile", "cause"], observed=True)
        .size()
        .unstack(fill_value=0)
        .reindex(columns=causes, fill_value=0)
    )
    counts.to_csv(out / "motivos.csv")
    print("### " + label.capitalize() + "\n")
    print("Ausências por perfil e faixa de anos.\n")
    table(counts.loc[:, counts.sum() > 0].reset_index())
    print("Total por causa.\n")
    table(f.cause.value_counts().reset_index())
    b = a[a.category == "B"].copy()
    b["perda"] = (
        grouped.slot.sum().reindex(b.set_index(keys).index, fill_value=0).values
    )
    for col, key in [
        ("trocas", "troca_"),
        ("kit", "kit_"),
        ("reparos", "reparo_"),
        ("vidas", "vida_"),
    ]:
        b[col] = b.filter(regex="^" + key).sum(axis=1)
    b["grupo"] = b.gps.ge(22).map({True: "≥22", False: "<22"})
    b["folha"] = b[["D_" + k for k in m.ROLES]].sum(axis=1)
    b["pecas"] = b.D_fabricacao + b.D_materiais + b.D_externa + b.D_reparos
    b["receita"] = b.income - b.loans - b.R_liquidacao
    b["custo"] = b.expenses - b.atraso_inicial + b.arrears - b.D_principal
    b["saldo"] = b.receita - b.custo
    b["fluxo"] = b.income - b.expenses
    cols = sorted(b.filter(regex="^[RD]_").columns, reverse=True) + [
        "perda",
        "folha",
        "pecas",
        "receita",
        "custo",
        "saldo",
        "fluxo",
        "pneu_incompleto",
        "pneu_sessao",
    ]
    real = b.reindex(columns=cols, fill_value=0).div(1e8 * 1.03 ** (b.year - 1), axis=0)
    means = real.groupby(b.grupo).mean().T
    means.to_csv(out / "medias.csv")
    print(means.round(4))
    print(b.groupby("seed").gps.median())
    print(
        b.groupby("grupo")[
            [
                "gps",
                "starts",
                "km",
                "trocas",
                "kit",
                "vidas",
                "reparos",
                "failure",
                "crisis",
            ]
        ]
        .mean()
        .T
    )
    print(
        "quantidades",
        b.grupo.value_counts(),
        b.failure.sum(),
        b.crisis.sum(),
        (b.saldo < 0).sum(),
    )
    print(
        "zero, atraso, ausencias sem treino cobradas",
        sum((f.cause == "caixa_logistica") & (f.cash == 0)),
        sum((f.cause == "caixa_logistica") & (f.phase != "normal")),
        sum((f.paid == 1) & (f.cause != "sessao")),
    )
    print(
        "perda por motivo",
        f.assign(lost=f.slot / 1e8 / 1.03 ** (f.year - 1)).groupby("cause").lost.sum()
        / 3200,
    )
    print("pecas", f.components.str.split("|").explode().value_counts().head(10))
    print(
        "primeira falta de logistica",
        f[f.cause == "caixa_logistica"].groupby(keys).gp.min().describe(),
    )
    print(
        "trocas/14k",
        b.trocas.sum() / b.km.sum() * 14000,
        b.vidas.sum() / b.km.sum() * 14000,
    )
    rows = []
    for c in DATA:
        if c in ("turbo", "ers"):
            continue
        rows.append(
            [
                c,
                DATA[c][6],
                14000 / (1.074 * DATA[c][6]),
                b["vida_" + c].sum() * 14000 / b.km.sum(),
                b["troca_" + c].sum() * 14000 / b.km.sum(),
                b["troca_" + c].mean(),
                b["kit_" + c].mean(),
            ]
        )
    table(
        pd.DataFrame(
            rows,
            columns=[
                "Peça",
                "Base km",
                "Ref. 14k",
                "Vidas/14k",
                "Trocas/14k",
                "Trocas/ano",
                "Kit/ano",
            ],
        ).round(2)
    )
    years = [1, 2, 3, 5, 10, 50]
    qs = {}
    for y in years:
        for grp in ["<22", "≥22"]:
            sample = real[(b.year == y) & (b.grupo == grp)]
            qs[f"{y} {grp} (n={len(sample)})"] = sample.quantile(
                [0.5, 0.25, 0.75]
            ).T.apply(
                lambda x: " / ".join(f"{v:.3f}" for v in x) if x.notna().any() else "—",
                axis=1,
            )
    annual = pd.DataFrame(qs).rename_axis("Rubrica")
    annual.to_csv(out / "orcamento.csv")
    for j in [0, 4, 8]:
        table(annual.iloc[:, j : j + 4].reset_index())
    gold = a[(a.category == "G") & (a.year > 50)].copy()
    gold["engenharia"] = (
        (gold.D_projetos + gold.D_testes) / 1e8 / 1.03 ** (gold.year - 1)
    )
    gold["titulos"] = gold["rank"].eq(1)
    gold["taxa"] = gold.titulos * 100

    def compare(g):
        return [
            len(g),
            g.titulos.sum(),
            g.taxa.mean(),
            g.engenharia.mean(),
            g.projects.mean(),
            g.ganho.sum() / g.projects.sum() if g.projects.sum() else None,
            g.gps.mean(),
            g.starts.mean(),
            g.points.mean(),
        ]

    grades = []
    for seed, x in [("ambas", gold), *gold.groupby("seed")]:
        for name, g in [*x.groupby("profile"), ("demais", x[x.profile != "inovadora"])]:
            grades.append([seed, name] + compare(g))
    stats = pd.DataFrame(
        grades,
        columns=[
            "Mundo",
            "Perfil",
            "N",
            "Títulos",
            "Taxa %",
            "Eng.",
            "Proj.",
            "Ganho",
            "GPs",
            "Larg.",
            "Pontos",
        ],
    ).round(3)
    stats.to_csv(out / "gold.csv", index=False)
    table(stats[stats.Mundo == "ambas"])
    print(stats[stats.Perfil == "inovadora"].to_string(index=False))
    print(
        "Gold por id",
        gold[gold.titulos & (gold.profile == "inovadora")]
        .groupby(["seed", "id"])
        .size(),
    )
    print(
        "periodos de regulamento",
        b.groupby(b.year.gt(1) & b.year.mod(5).eq(1)).gps.mean(),
    )
    print("nunca saiu", f.groupby(keys + ["gp"]).size().eq(2).sum())
    print(
        "eventos duplos",
        f[f.cause == "caixa_logistica"].groupby(keys + ["gp"]).size().eq(2).sum(),
    )
    print("motivos por reset", pd.crosstab(f.cause, f.reset).to_string())


if __name__ == "__main__":
    for folder, label in zip(sys.argv[1:], ["antes", "depois"], strict=True):
        describe(folder, label)
