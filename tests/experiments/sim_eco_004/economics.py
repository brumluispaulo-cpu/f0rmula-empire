"""Diagnóstico estático. Usa apenas a tarifa do modelo, sem simular."""

import model as m

from pathlib import Path
import pandas as pd
import numpy as np

OUT = Path("fase9")
RAW = Path("fase8/dados")
K = ["seed", "year", "id"]
GP = K + ["gp"]
CAR = GP + ["seat"]
CAP = 25_000_000
GROUPS = {
    "Patrocínio": "R_assinatura R_gp R_final",
    "TV": "R_tv",
    "Prêmios": "R_premios",
    "Investidor": "R_investidor R_bonus_investidor",
    "Outras": "R_transferencias",
    "Salários": "D_engenheiro_projeto D_engenheiro_corrida D_tecnico D_mecanico D_comercial D_administrativo D_desenvolvimento D_piloto",
    "Instalações": "D_obras D_abertura",
    "Manutenção": "D_manutencao",
    "Logística": "D_logistica",
    "Combustível": "D_combustivel",
    "Pneus": "D_pneus",
    "Reposição": "D_externa D_fabricacao D_reparos D_materiais",
    "Projetos": "D_projetos D_testes",
    "Marketing": "D_marketing",
    "Contratações": "D_contratacoes",
    "Academia": "D_academia",
    "Parcelas": "D_principal",
    "Multas": "D_multas",
    "Juros": "D_juros",
}
REV = list(GROUPS)[:5]
COST = list(GROUPS)[5:]


def load(folder, pattern):
    return pd.concat(
        [
            pd.read_csv(folder / pattern.format(seed), low_memory=False)
            for seed in [530001, 530002]
        ],
        ignore_index=True,
    )


def budget(a):
    b = a.query('category=="B"').copy().set_index(K)
    assert len(b) == 3200 and b.index.is_unique
    x = pd.DataFrame({k: b[v.split()].sum(axis=1) for k, v in GROUPS.items()})
    x["Receitas"] = x[REV].sum(axis=1)
    x["Despesas"] = x[COST].sum(axis=1)
    assert (x.Receitas + b.R_credito + b.R_liquidacao == b.income).all()
    assert (x.Despesas + b.atraso_inicial - b.arrears == b.expenses).all()
    x["Operacional"] = x.Receitas - x.Despesas + x.Parcelas + x.Juros
    x["Após dívida"] = x.Receitas - x.Despesas
    x["Crédito"] = b.R_credito
    x["Liquidações"] = b.R_liquidacao
    x["Variação do caixa"] = b.cash - b.opening
    real = x.div(100 * 1.03 ** (x.index.get_level_values("year") - 1), axis=0)
    periods = pd.cut(
        x.index.get_level_values("year"),
        [0, 5, 30, 100],
        labels=["01–05", "06–30", "31–100"],
    )
    for label, key in [("anual", "year"), ("faixas", periods)]:
        q = (
            real.groupby(key, observed=True)
            .quantile([0.25, 0.5, 0.75])
            .stack()
            .unstack(1)
        )
        q.index.names = [label, "rubrica"]
        q.columns = ["P25", "mediana", "P75"]
        q = q.join((q * 100 / CAP).add_suffix("_pct"))
        q.to_csv(OUT / (label + ".csv"), float_format="%.6f")
        if label == "faixas":
            print(q.mediana.unstack(0).round().to_string())
    print("medianas por grupo")
    print(
        real[
            [
                "Receitas",
                "Despesas",
                "Operacional",
                "Após dívida",
                "Variação do caixa",
                "Reposição",
                "Multas",
                "Parcelas",
            ]
        ]
        .groupby([b.gps.ge(22), b.crisis])
        .median()
        .round()
        .to_string()
    )
    return b, x


def absence():
    f = load(RAW, "faltas-A0-{}.csv.gz").query('category=="B"')
    z = load(OUT, "extra-{}.csv.gz")
    d = f.merge(z, on=CAR, validate="1:1")
    assert len(f) == len(z) == len(d) == 48513
    assert (
        d.components.fillna("")
        .map(lambda text: "|".join(k.split("=")[0] for k in text.split("|")))
        .eq(d.tipos.fillna(""))
        .all()
    )
    d["peca"] = d.n.gt(0)
    d["alguma"] = d.estoque.gt(0)
    d["conjunto"] = d.peca & d.estoque.eq(d.n)
    d["dinheiro"] = d.peca & d.saldo.ge(d.preco)
    d["teto_ok"] = d.peca & d.margem.ge(d.preco)
    d["ambos"] = d.conjunto & d.dinheiro
    d["nenhum"] = d.peca & ~d.conjunto & ~d.dinheiro
    d["sem_unidade_sem_caixa"] = d.peca & ~d.alguma & ~d.dinheiro
    d["transportada"] = d.carga.gt(0)
    d["multipla"] = d.n.gt(1)
    d["estoque_generico"] = d.estoque_total.gt(0)
    assert d.preco.gt(0).eq(d.peca).all()
    d["total"] = 1
    cols = "total peca estoque_generico alguma conjunto transportada dinheiro ambos nenhum sem_unidade_sem_caixa teto_ok multipla".split()
    q = d.groupby(["seed", "cause"])[cols].sum()
    q.to_csv(OUT / "ausencias.csv")
    print(q.groupby("cause").sum().to_string())
    print(d[cols].sum())
    print("caixa viagem sem peça", d.query('cause=="caixa_logistica"').cash.eq(0).sum())
    print(
        "sessao unica",
        len(d.query('cause=="sessao" and n==1')),
        d.query('cause=="sessao" and n==1').groupby(GP).ngroups,
    )
    print("faltas duplas", d.groupby(GP).size().eq(2).sum())
    pairs = d.groupby(GP).cause.agg(
        lambda s: "+".join(sorted(s)) if len(s) == 2 else ""
    )
    print(pairs[pairs != ""].value_counts().to_string())
    print(
        "uma com margem",
        d.query('cause=="sessao" and n==1 and margem>=preco').groupby(GP).ngroups,
    )
    return d


def estimate(a, b, x, d):
    crisis = load(OUT, "crise-{}.csv").set_index(K)
    assert set(crisis.index) == set(a.query("crisis==1").set_index(K).index)
    c = crisis.reindex(b.index).devido.fillna(0)
    grid = (
        a.query("year>=5").groupby(["seed", "year", "category"]).crisis.sum().unstack()
    )
    grid["total"] = grid.sum(axis=1)
    grid["fora_B"] = grid.S + grid.G
    grid["excesso"] = (grid.total - 4).clip(lower=0)
    grid.to_csv(OUT / "crises.csv")
    print(grid.query("excesso>0").to_string())
    print(
        "crises",
        b.groupby("seed").crisis.sum(),
        b.groupby(["seed", "year"]).crisis.sum().gt(0).groupby("seed").sum(),
    )
    print(
        "exigível na crise",
        (
            c[c > 0] / (100 * 1.03 ** (c[c > 0].index.get_level_values("year") - 1))
        ).describe(),
    )
    double = d[d.duplicated(GP, keep=False)].copy()
    assert len(double) == 2 * (24 - b.gps).sum()
    direct = double[double.cause.isin(["caixa_logistica", "caixa_pneu"])].copy()
    direct = direct[
        direct.index.isin(double[double.groupby(GP).paid.transform("sum") == 0].index)
    ].copy()
    direct["E1"] = [
        m.logistics_cost("B", "E1", 2500000000, int(y)) for y in direct.year
    ]
    direct["need"] = (direct.E1 + direct.pneus - direct.saldo).clip(lower=1)
    # Cenário condicional de antecipação com reposição comprada antes da viagem.
    pre = double.query('cause=="sessao" and n==1 and margem>=preco').copy()
    pre["need"] = pre.preco
    rows = []
    for seed in [530001, 530002]:
        g = b.loc[seed].gps
        need = (c.loc[seed]).copy()
        print(seed, "gps", g.value_counts().sort_index().tail(6))

        def threshold(events):
            e = (
                events[events.seed == seed]
                .groupby(["year", "id", "gp"])
                .need.min()
                .reset_index()
                .sort_values("need")
            )
            e["ordem"] = e.groupby(["year", "id"]).cumcount() + 1
            e["custo"] = e.groupby(["year", "id"]).need.cumsum()
            e = e.join(g, on=["year", "id"])
            return (
                e[e.ordem + e.gps == 22]
                .set_index(["year", "id"])
                .custo.reindex(g.index, fill_value=np.inf)
            )

        costs = [threshold(direct), threshold(pd.concat([direct, pre]))]
        print("máximo ≥22", [(g >= 22).sum() + np.isfinite(v).sum() for v in costs])
        for k in list(GROUPS) + ["US$ uniforme"]:
            funds = (
                x.loc[seed, k]
                if k in GROUPS
                else pd.Series(
                    100 * 1.03 ** (g.index.get_level_values("year") - 1), index=g.index
                )
            )

            def gp_target(v):
                # 801 de 1600 com >=22 garante mediana >=22 por maioria estrita.
                ratios = v.div(funds.where(funds > 0)).fillna(np.inf)
                target = 801 - int((g >= 22).sum())
                return ratios.sort_values().iloc[target - 1]

            ratios = (
                need[need > 0].div(funds[need > 0].replace(0, np.nan)).fillna(np.inf)
            )
            excess = grid.loc[seed].excesso
            limits = [
                ratios.loc[y].sort_values().iloc[int(n) - 1]
                for y, n in excess.items()
                if n and grid.loc[(seed, y), "fora_B"] <= 4
            ]
            result = [gp_target(v) for v in costs] + [ratios.max(), max(limits)]
            rows.append([seed, k, *[v * (100 if k in GROUPS else 1) for v in result]])
    r = pd.DataFrame(
        rows,
        columns=[
            "seed",
            "rubrica",
            "GP_direto",
            "GP_condicional",
            "zero_B",
            "D26_corrigiveis",
        ],
    )
    print(r.round(2).to_string(index=False))
    r.to_csv(OUT / "limiares.csv", index=False)


if __name__ == "__main__":
    a = load(RAW, "contas-A0-{}.csv.gz").fillna(0)
    b, x = budget(a)
    estimate(a, b, x, absence())
