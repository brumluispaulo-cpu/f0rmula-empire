"""Conciliação de todos os pedidos e cortes de MED-01, sem nova simulação."""

from pathlib import Path

import pandas as pd

ROOT = Path("fase12")
INDEX = ["braco", "divisao"]
NAMES = ["normal", "expresso", "emergencia"]
EXCLUDED = ["motor", "cambio", "ers"]


def load(arm):
    rows = []
    for seed in (530001, 530002):
        f = pd.read_csv(
            ROOT / arm / f"med01-{seed}.csv.gz",
            dtype={
                c: "category"
                for c in ["divisao", "tipo", "etapa", "origem", "motivo", "detalhe"]
            },
        )
        assert f.seed.eq(seed).all() and f.dias_ate_gp.ge(0).all()
        assert f.origem.isin(NAMES).eq(f.motivo.isin(list("abcdefg"))).all()
        assert not f.duplicated(
            ["ano", "equipe", "gp", "carro", "tipo", "etapa", "dia"]
        ).any()
        accounts = (
            pd.read_csv(
                ROOT / arm / "dados" / f"contas-A0-{seed}.csv.gz", low_memory=False
            )
            .fillna(0)
            .set_index(["year", "id"])
            .sort_index()
        )
        for own, col in [(True, "D_fabricacao"), (False, "D_externa")]:
            money = (
                f[f.origem.eq("fabrica") == own]
                .groupby(["ano", "equipe"])
                .custo_centavos.sum()
            )
            money.index.names = accounts.index.names
            assert money.reindex(accounts.index, fill_value=0).eq(accounts[col]).all()
        eligible = f[~f.tipo.isin(EXCLUDED)]
        for kind in ["fabrica", "normal", "expresso", "emergencia", "usada"]:
            sub = eligible[eligible.origem == kind]
            assert (
                len(sub)
                == accounts.get(kind + "_unidades", pd.Series(dtype=float)).sum()
            )
            assert (
                sub.custo_centavos.sum()
                == accounts.get(kind + "_gasto", pd.Series(dtype=float)).sum()
            )
        print(
            arm,
            seed,
            len(f),
            "pedidos. Gasto por equipe/ano e origens elegíveis conferidos.",
        )
        rows.append(f)
    x = pd.concat(rows, ignore_index=True)
    x["braco"] = arm
    x["janela"] = pd.cut(x.ano, [0, 5, 20, 100], labels=["01–05", "06–20", "21–100"])
    x["usd_ano1"] = x.custo_centavos / (100 * 1.03 ** (x.ano - 1))
    x["grupo"] = x.origem.eq("fabrica").map({True: "fabricadas", False: "compradas"})
    return x


def shares(x, keys, name):
    group = x.groupby(keys + ["grupo", "origem"], observed=True)
    y = group.agg(
        unidades=("ano", "size"),
        centavos=("custo_centavos", "sum"),
        usd_ano1=("usd_ano1", "sum"),
    ).reset_index()
    z = (
        y.groupby(keys + ["grupo"], observed=True)[["unidades", "centavos", "usd_ano1"]]
        .sum()
        .reset_index()
    )
    z["origem"] = "total_grupo"
    for table in (y, z):
        for k in ("unidades", "centavos", "usd_ano1"):
            table["pct_" + k] = (
                100 * table[k] / table.groupby(keys, observed=True)[k].transform("sum")
            )
    return pd.concat([z, y], ignore_index=True).assign(escopo=name)


def report(x):
    x = x.copy()
    new = x[x.origem.isin(NAMES)].copy()
    purchases = x[x.grupo == "compradas"].copy()
    purchases["cabia"] = purchases.prazo_fabrica.le(purchases.dias_ate_gp)
    purchases["com_projeto_e_livre"] = purchases.projeto.eq(1) & purchases.livres.gt(0)
    purchases["so_prazo"] = purchases.com_projeto_e_livre & ~purchases.cabia
    counts = new.groupby(["braco", "origem", "motivo"], observed=True).size()
    counts.reindex(
        pd.MultiIndex.from_product(
            [["C1", "C2"], NAMES, list("abcdefg")], names=counts.index.names
        ),
        fill_value=0,
    ).rename("unidades").to_csv(ROOT / "med01_codigos.csv")
    cash = new.groupby(["braco", "origem", "motivo", "detalhe"], observed=True).agg(
        unidades=("ano", "size"), gasto=("usd_ano1", "sum")
    )
    cash.to_csv(ROOT / "med01_detalhes.csv", float_format="%.6f")
    for label, extra in [("anual", ["ano"]), ("janelas", ["janela"]), ("divisoes", [])]:
        keys = INDEX + extra
        a = shares(x, keys, "todos")
        elig = ~x.tipo.isin(EXCLUDED)
        b = shares(x[elig], keys, "elegiveis")
        c = shares(x[elig & x.etapa.ne("kit")], keys, "reposicoes_elegiveis")
        pd.concat([a, b, c]).to_csv(
            ROOT / f"med01_fatias_{label}.csv", index=False, float_format="%.6f"
        )
        q = (
            new.groupby(keys + ["origem", "motivo", "detalhe"], observed=True)
            .agg(unidades=("ano", "size"), usd_ano1=("usd_ano1", "sum"))
            .reset_index()
        )
        q["pct_novas"] = (
            q.unidades * 100 / q.groupby(keys, observed=True).unidades.transform("sum")
        )
        q.to_csv(ROOT / f"med01_motivos_{label}.csv", index=False, float_format="%.6f")
        k = keys + ["etapa", "origem"]
        grouped = purchases.groupby(k, observed=True)
        d = grouped.agg(
            unidades=("ano", "size"),
            media=("dias_ate_gp", "mean"),
            minimo=("dias_ate_gp", "min"),
            maximo=("dias_ate_gp", "max"),
            cabia=("cabia", "sum"),
            com_projeto_e_livre=("com_projeto_e_livre", "sum"),
            so_prazo=("so_prazo", "sum"),
        )
        d = d.join(
            grouped.dias_ate_gp.quantile([0.10, 0.25, 0.5, 0.75, 0.90])
            .unstack()
            .set_axis(["P10", "P25", "P50", "P75", "P90"], axis=1)
        )
        d.to_csv(ROOT / f"med01_prazos_{label}.csv", float_format="%.6f")
    purchases.groupby(
        INDEX + ["ano", "janela", "etapa", "origem", "dias_ate_gp"], observed=True
    ).size().rename("unidades").to_csv(ROOT / "med01_dias.csv")
    p = purchases[purchases.etapa == "prevencao"].copy()
    p["cabia_ate_zero"] = p.dias_ate_zero.ge(p.prazo_fabrica)
    p["janela_a_mais"] = p.so_prazo & p.cabia_ate_zero
    p.groupby(["braco", "dias_ate_gp"], observed=True).agg(
        unidades=("ano", "size"),
        sem_projeto=("projeto", lambda s: s.eq(0).sum()),
        com_projeto_e_livre=("com_projeto_e_livre", "sum"),
        prazo_curto=("so_prazo", "sum"),
        cabia_ate_zero=("janela_a_mais", "sum"),
    ).to_csv(ROOT / "med01_prevencao.csv")
    p.groupby(INDEX + ["janela", "origem"], observed=True).agg(
        unidades=("ano", "size"),
        zero_observavel=("dias_ate_zero", "count"),
        prazo_curto=("so_prazo", "sum"),
        cabia_ate_zero=("janela_a_mais", "sum"),
    ).to_csv(ROOT / "med01_folga.csv")
    print(
        new.groupby(["braco", "origem", "motivo", "detalhe"], observed=True)
        .size()
        .to_string()
    )
    print(
        p.groupby("braco")
        .agg(
            n=("ano", "size"),
            media=("dias_ate_gp", "mean"),
            curto=("so_prazo", "sum"),
            cabia=("janela_a_mais", "sum"),
        )
        .to_string()
    )


if __name__ == "__main__":
    report(pd.concat([load("C1"), load("C2")], ignore_index=True))
