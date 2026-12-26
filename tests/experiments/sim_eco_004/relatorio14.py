"""§20. Consolidação por mundo. Não importa ou executa mundos novos."""

import sys
from pathlib import Path
import numpy as np
import pandas as pd
import analyze as a
import model as m
from fase13_run import BASE, ROOT, manifest, validate

OUT = ROOT / "integral"
keys = ["seed", "category", "year"]
sources = "fabrica normal expresso usada emergencia".split()
pay = ["D_" + k for k in m.ROLES]
money = set(
    "cash opening arrears expenses income loans cap spent debt assets salarios patrocinio operacional apos_divida servico vendas".split()
)


def division(n, d):
    return n / d.replace(0, np.nan)


def save(df, name):
    df.to_csv(OUT / (name + ".csv"), index=False, float_format="%.10g")


def read(seed):
    folder = BASE / str(seed)
    assert manifest(folder) == (folder / "SHA256SUMS").read_text()
    df = pd.read_csv(folder / "anual.csv.zst", low_memory=False).fillna(0)
    validate(df)
    assert df.seed.eq(seed).all() and df.arm.eq("A0").all()

    def cols(prefix):
        return [k for k in df if k.startswith(prefix)]

    assert (df[cols("R_")].sum(axis=1) == df.income).all()
    assert (
        df[cols("D_")].sum(axis=1) + df.atraso_inicial - df.arrears == df.expenses
    ).all()
    assert (df[cols("falta_")].sum(axis=1) == 48 - df.starts).all()
    ev = pd.read_csv(
        folder / "eventos.csv.zst",
        usecols=["ano", "id", "origem", "centavos", "adaptada", "etapa", "gp"],
    )
    assert ev.adaptada.sum() == df.adaptadas_fabricadas.sum()
    assert ev.loc[ev.etapa == "teste", "centavos"].sum() == df.D_testes.sum()
    orders = ev[ev.etapa != "teste"]
    spent = (
        orders.groupby(["ano", "id", "origem"])
        .centavos.agg(["sum", "size"])
        .unstack(fill_value=0)
    )
    spent.columns = [("total_" if k == "sum" else "pecas_") + s for k, s in spent]
    spent.index.names = ["year", "id"]
    df = df.join(spent, on=["year", "id"]).fillna(0)
    assert (df.total_fabrica == df.D_fabricacao).all()
    assert (df[["total_" + s for s in sources[1:]]].sum(axis=1) == df.D_externa).all()
    pos = df.category.map(dict(B=1, S=2, G=3))
    change = pos.groupby(df.id).diff()
    data = dict(
        salarios=df[pay].sum(axis=1),
        patrocinio=df.R_assinatura + df.R_gp + df.R_final,
        vendas=df.R_transferencias + df.R_liquidacao,
        servico=df.D_juros + df.D_principal,
        apos_divida=df.income - df.loans - df.expenses,
        uso_teto=df.spent / df.cap,
        subiu=change.gt(0),
        desceu=change.lt(0),
        mudou_perfil=df.groupby("id").profile.shift().ne(df.profile) & df.year.gt(1),
        adaptada_ano=df.carro_gp_adaptado.gt(0),
        ausencias=48 - df.starts,
        crise_acumulada=df.groupby("id").crisis.cumsum(),
        insolvencia_acumulada=df.groupby("id").failure.cumsum(),
        quadro=df[cols("quadro_")].sum(axis=1),
        potencial_total=df[cols("potencial_")].sum(axis=1),
        aposentadorias=df[cols("aposentadoria_")].sum(axis=1),
        base_b=df.cohort.eq("B"),
    )
    data["operacional"] = (
        df.income - df.loans - df[cols("D_")].sum(axis=1) + data["servico"]
    )
    for st in ["normal", "alerta", "restricao", "insolvencia"]:
        data["final_" + st] = df.status.eq(st)
    for profile in m.PROFILES:
        data["perfil_" + profile] = df.profile.eq(profile)
    df = pd.concat([df, pd.DataFrame(data)], axis=1)
    g = df.groupby(keys)
    means = g.mean(numeric_only=True)
    means["mediana_gp"] = g.gps.median()
    means["equipes_crise"] = g.crisis.sum()
    means["n_equipes"] = g.size()
    for k in [
        "pista_carro_proprio",
        "custo_pista_carro_proprio",
        "modo_rapido",
        "modo_prolongado",
    ]:
        if k not in means:
            means[k] = 0
    extra = {}
    for key, den in [
        ("ganho", "projects"),
        ("ganho_revisao", "revisoes"),
        ("dias_recuperacao", "recuperados"),
        ("antes_adaptar", "adaptacoes"),
        ("apos_adaptar", "adaptacoes"),
        ("vagas_fracao", "vagas_amostras"),
        ("potencial_total", "quadro"),
    ]:
        extra["media_" + key] = division(means[key], means[den])
    extra["rotatividade"] = division(means.staff + means.drivers, means.quadro)
    extra["custo_por_funcionario"] = division(means.salarios, means.quadro)
    for c in cols("ocupacao_n"):
        extra["media_" + c] = division(
            means[c], means[c.replace("ocupacao", "amostras")]
        )
    for k in sources:
        for suffix in ["condicao", "conf", "prazo", "gasto"]:
            den = "instalacoes" if suffix in ["condicao", "conf"] else "unidades"
            extra[k + "_media_" + suffix] = division(
                means[k + "_" + suffix], means[k + "_" + den]
            )
        for suffix in ["gasto", "unidades"]:
            extra[k + "_fracao_" + suffix] = division(
                means[k + "_" + suffix],
                means[[s + "_" + suffix for s in sources]].sum(axis=1),
            )
    extra["dominancia"] = extra["usada_fracao_unidades"] > 0.8
    for k in ["sc_projeto", "sc_carro", "tunel_carro"]:
        for owner in ("proprio", "externo"):
            label = k + "_" + owner
            extra["preco_" + label] = division(means["custo_" + label], means[label])
    means = pd.concat([means, pd.DataFrame(extra)], axis=1)
    means = means.drop(
        columns=[
            c
            for c in means
            if c.startswith(("vida_", "mix_", "troca_", "kit_", "reparo_"))
            or c in ["real", "id", "rank"]
        ]
    )
    finance = [
        k
        for k in means
        if k in money
        or k.startswith(("D_", "R_", "custo_", "total_", "vencido_", "preco_"))
        or k.endswith(("_gasto", "_kit_custo"))
        and "fracao" not in k
    ]
    money.update(finance)
    means[finance] = means[finance] / 100
    real = (
        means[finance]
        .div(1.03 ** (means.index.get_level_values("year") - 1), axis=0)
        .add_suffix("_real")
    )
    means = pd.concat([means, real], axis=1).reset_index()
    profiles = (
        df.groupby(keys + ["profile"])
        .agg(
            equipes=("id", "size"),
            pontos=("points", "mean"),
            gps=("gps", "mean"),
            crises=("crisis", "sum"),
            titulos=("rank", lambda v: (v == 1).sum()),
            mudancas=("mudou_perfil", "sum"),
        )
        .reset_index()
    )
    cohort = (
        df.groupby(["seed", "year", "cohort", "category"])
        .agg(
            equipes=("id", "size"),
            gold=("gold", "sum"),
            crises=("crisis", "sum"),
            insolvencias=("failure", "sum"),
        )
        .reset_index()
    )
    return (
        means,
        profiles,
        cohort,
        df[
            "arm seed year category id age0 cohort points rank profile crisis early ever_crisis gps gold new_people high staff drivers".split()
        ],
    )


def summary(df, by):
    g = df.astype({"dominancia": int}).drop(columns=["seed"]).groupby(by)
    return pd.concat(
        [
            f.rename_axis(columns="indicador").stack(future_stack=True).rename(name)
            for name, f in [
                ("media", g.mean()),
                ("mediana", g.median()),
                ("p05", g.quantile(0.05)),
                ("p95", g.quantile(0.95)),
                ("min", g.min()),
                ("max", g.max()),
                ("n", g.count()),
            ]
        ],
        axis=1,
    ).reset_index()


def main(n):
    global OUT
    if n == 96:
        OUT = ROOT / "parcial96"
    elif n != 128:
        OUT = Path("/tmp/amostra14")
    OUT.mkdir(exist_ok=True)
    a.OUT = OUT
    records = []
    for seed in range(530001, 530001 + n):
        records.append(read(seed))
        print(seed, flush=True)
    worlds, profiles, cohort, df = [
        pd.concat(items, ignore_index=True) for items in zip(*records)
    ]
    del records
    for c in worlds:
        if not ("media_" in c or c.startswith("preco_")):
            worlds[c] = worlds[c].fillna(0)
    worlds.to_csv(OUT / "mundos.csv.zst", index=False, float_format="%.10g")
    save(profiles, "perfis_anuais")
    save(cohort, "trajetorias")
    annual = summary(worlds, ["category", "year"])
    save(annual, "curvas")
    save(annual[annual.year.isin(a.YEARS)], "marcos")
    (OUT / "moeda.txt").write_text("\n".join(sorted(money)) + "\n")
    a.health(df, a.championships(df))
    checks = pd.read_csv(OUT / "metas.csv").drop(columns=["arm", "seed"])
    v = pd.read_csv(OUT / "saude.csv").drop(columns=["arm", "seed"])
    save(
        pd.DataFrame(
            dict(aprovados=checks.sum(), mundos=n, percentual=checks.mean() * 100)
        )
        .rename_axis("meta")
        .reset_index(),
        "aceite",
    )
    save(
        v.astype(float)
        .describe(percentiles=[0.05, 0.5, 0.95])
        .T.rename_axis("indicador")
        .reset_index(),
        "saude_resumo",
    )
    titles = df[df["rank"] == 1]
    save(
        pd.concat(
            [
                titles[titles.year.between(l, h)]
                .groupby(["seed", "category", "id"])
                .size()
                .rename("titulos")
                .reset_index()
                .assign(inicio=l, fim=h)
                for l, h in a.WINDOWS
            ]
        ),
        "campeas",
    )
    windows = []
    for l, h in [(1, 5), (6, 20), (21, 100), (1, 100)]:
        w = worlds[worlds.year.between(l, h)]
        for (seed, cat), g in w.groupby(["seed", "category"]):
            for k in sources:
                u = g[k + "_unidades"].sum()
                row = dict(
                    seed=seed,
                    category=cat,
                    inicio=l,
                    fim=h,
                    origem=k,
                    unidades=round(u * g.n_equipes.iloc[0]),
                    gasto=(g[k + "_gasto"] * g.n_equipes).sum(),
                    real=(g[k + "_gasto_real"] * g.n_equipes).sum(),
                    fracao=u / sum(g[s + "_unidades"].sum() for s in sources),
                    fracao_gasto=g[k + "_gasto"].sum()
                    / sum(g[s + "_gasto"].sum() for s in sources),
                )
                windows.append(row)
    save(pd.DataFrame(windows), "origens")
    save(worlds[worlds.dominancia][keys + ["usada_fracao_unidades"]], "dominancia")
    save(
        worlds.groupby(["category", ((worlds.year - 1) % 5 + 1).rename("ano_ciclo")])[
            [
                "adaptadas_fabricadas",
                "carro_gp_adaptado",
                "D_externa_real",
                "D_fabricacao_real",
                "crisis",
                "gps",
            ]
        ]
        .mean()
        .reset_index(),
        "ciclo",
    )
    print("OK", len(df))


if __name__ == "__main__":
    main(int(sys.argv[1]) if len(sys.argv) > 1 else 128)
